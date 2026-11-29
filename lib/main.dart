import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:app_links/app_links.dart';
import 'providers/settings_provider.dart';
import 'providers/link_provider.dart';
import 'providers/list_provider.dart';
import 'screens/home/home_screen.dart';
import 'screens/pin/pin_screen.dart';
import 'screens/shared/shared_list_viewer.dart';
import 'services/share_intent_service.dart';
import 'widgets/add_link_dialog.dart';
import 'services/local_database_service.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'utils/share_helper.dart';

LocalDatabaseService localDb = LocalDatabaseService();

bool get isUserSignedIn => ShareHelper.isSignedIn;

/// Hızlı bağlantı ekleme penceresinin (`ShareDialogActivity`) initial route
/// öneki. Örnek: `share_dialog?url=<Uri.encode(payload)>`.
const String kShareDialogRoutePrefix = 'share_dialog';

/// Paylaşım penceresine ait initial route'tan payload'ı çıkarır.
///
/// Başka bir rotaysa `null`, payload'sız bir paylaşımsa boş string döner.
String? extractSharePayload(String routeName) {
  if (!routeName.startsWith(kShareDialogRoutePrefix)) return null;
  final qIndex = routeName.indexOf('?');
  if (qIndex < 0) return '';
  final query = routeName.substring(qIndex + 1);
  for (final pair in query.split('&')) {
    final eq = pair.indexOf('=');
    if (eq <= 0 || pair.substring(0, eq) != 'url') continue;
    final raw = pair.substring(eq + 1);
    try {
      return Uri.decodeQueryComponent(raw);
    } catch (_) {
      return raw;
    }
  }
  return '';
}

/// `ShareDialogActivity`'yi kapatmak için kullandığımız platform kanalı.
const String _shareDialogChannel = 'com.labirend.linkbook/share_dialog';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Ortam değişkenleri (.env) ──
  try {
    await dotenv.load();
  } catch (e) {
    debugPrint('dotenv load failed: $e');
  }

  // ── Supabase (kimlik) ──
  try {
    final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
    final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseKey,
      );
    }
  } catch (e) {
    debugPrint('Supabase init failed: $e');
  }

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const LinkbookApp());
}

class LinkbookApp extends StatefulWidget {
  const LinkbookApp({super.key});

  @override
  State<LinkbookApp> createState() => _LinkbookAppState();
}

class _LinkbookAppState extends State<LinkbookApp> {
  final _settingsProvider = SettingsProvider();
  final _linkProvider = LinkProvider();
  final _listProvider = ListProvider();

  bool _isInitialized = false;
  bool _isUnlocked = false;
  String? _sharedUrl;
  String? _pendingShareToken;

  // ── Hızlı bağlantı ekleme penceresi (şeffaf, PIN'siz) ──
  bool _isShareLaunch = false;
  String? _sharePayload;
  bool _shareDialogShown = false;
  int _shareDialogAttempts = 0;

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AppLinks _appLinks;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    _detectShareLaunch();
    _initApp();
  }

  /// `ShareDialogActivity` üzerinden mi açıldık?
  ///
  /// Öyleyse uygulama tam ekran açılmaz: şeffaf bir zemin üzerine yalnızca
  /// onay diyaloğu gelir, PIN sorulmaz ve diyalog kapanınca pencere
  /// kapatılarak kullanıcı kaynak uygulamaya döner.
  void _detectShareLaunch() {
    String routeName;
    try {
      routeName = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    } catch (e) {
      debugPrint('Share launch detection failed: $e');
      return;
    }
    final payload = extractSharePayload(routeName);
    if (payload == null) return;
    _isShareLaunch = true;
    _sharePayload = payload;
  }

  Future<void> _initApp() async {
    try {
      await _settingsProvider.init();
    } catch (e) {
      debugPrint('Settings init error: $e');
    }

    // Anonim oturum: veri yerel SQLite'ta tutulur; Google ile girişte
    // Supabase Auth oturumu açılır ve veri API'ye taşınır.
    try {
      final auth = Supabase.instance.client.auth;
      if (auth.currentSession == null && auth.currentUser == null) {
        await auth.signInAnonymously();
      }
    } catch (e) {
      debugPrint('Anonymous sign-in error: $e');
    }

    try {
      _listProvider.useLocalDatabase = !isUserSignedIn;
      await _listProvider.loadLists();
    } catch (e) {
      debugPrint('Initial list load error: $e');
    }

    // Paylaşım penceresinde bu akışlar gereksiz: payload zaten initial route
    // üzerinden geldi ve pencere tek kullanımlıktır.
    if (!_isShareLaunch) {
      try {
        ShareIntentService.init(
          onSharedText: (sharedText) {
            final url = ShareIntentService.extractUrl(sharedText) ?? sharedText;
            _handleSharedUrl(url);
          },
        );
      } catch (e) {
        debugPrint('Share intent init error: $e');
      }

      try {
        _initDeepLinks();
      } catch (e) {
        debugPrint('Deep link init error: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      _isInitialized = true;
      // Paylaşım penceresinde PIN sorulmaz: telefon zaten açık ve pencere
      // yalnızca tek bir bağlantıyı onaylamak için duruyor.
      _isUnlocked = _isShareLaunch || !_settingsProvider.settings.pinEnabled;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isShareLaunch) {
        _presentShareDialog();
        return;
      }
      if (_isUnlocked && _sharedUrl != null) {
        _handleSharedUrl(_sharedUrl!);
      }
      if (_isUnlocked && _pendingShareToken != null) {
        _navigateToSharedList(_pendingShareToken!);
        _pendingShareToken = null;
      }
    });
  }

  Future<void> _initDeepLinks() async {
    // Handle initial link (app was closed)
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (e) {
      debugPrint('Error getting initial link: $e');
    }

    // Handle links while app is running
    _appLinks.uriLinkStream.listen((Uri uri) {
      _handleDeepLink(uri);
    });
  }

  void _handleDeepLink(Uri uri) {
    // Format: linkbook://share/{token}
    if (uri.scheme == 'linkbook' && uri.host == 'share') {
      final token = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      if (token != null && token.isNotEmpty) {
        if (_isUnlocked && _navigatorKey.currentContext != null) {
          _navigateToSharedList(token);
        } else {
          _pendingShareToken = token;
        }
      }
    }
  }

  void _navigateToSharedList(String token) {
    _navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => SharedListViewer(shareToken: token)),
    );
  }

  void _handleSharedUrl(String url) {
    if (_navigatorKey.currentContext != null && _isUnlocked) {
      showDialog(
        context: _navigatorKey.currentContext!,
        builder: (context) => AddLinkDialog(initialUrl: url),
      ).then((_) {
        _listProvider.loadLists();
      });
      _sharedUrl = null;
    } else {
      _sharedUrl = url;
    }
  }

  /// Şeffaf pencerede onay diyaloğunu gösterir (yalnızca bir kez).
  void _presentShareDialog() {
    if (_shareDialogShown) return;
    final navContext = _navigatorKey.currentContext;
    if (navContext == null) {
      // Navigator henüz çizilmemiş olabilir; birkaç frame sonra tekrar dene.
      if (++_shareDialogAttempts < 5) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _presentShareDialog();
        });
      } else {
        debugPrint('Share dialog could not be presented');
      }
      return;
    }
    _shareDialogShown = true;
    _showShareDialog(navContext);
  }

  Future<void> _showShareDialog(BuildContext navContext) async {
    final payload = _sharePayload ?? '';
    final url = payload.isEmpty
        ? null
        : ShareIntentService.extractUrl(payload) ?? payload;

    await showDialog<void>(
      context: navContext,
      barrierDismissible: true,
      barrierColor: Colors.black26,
      builder: (context) => AddLinkDialog(initialUrl: url),
    );

    // Ekleme ya da iptal — pencere kapanır, kaynak uygulama geri gelir.
    await _closeShareDialog();
  }

  /// `ShareDialogActivity`'yi bitirir; kullanıcı Instagram'a döner.
  Future<void> _closeShareDialog() async {
    try {
      await const MethodChannel(
        _shareDialogChannel,
      ).invokeMethod<void>('close');
    } catch (e) {
      debugPrint('Share dialog close failed: $e');
      await SystemNavigator.pop();
    }
  }

  void _onUnlock() {
    setState(() {
      _isUnlocked = true;
    });

    if (_isUnlocked && _sharedUrl != null) {
      _handleSharedUrl(_sharedUrl!);
    }
    if (_isUnlocked && _pendingShareToken != null) {
      _navigateToSharedList(_pendingShareToken!);
      _pendingShareToken = null;
    }
  }

  @override
  void dispose() {
    ShareIntentService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: Scaffold(
          // Paylaşım penceresinde kaynak uygulama görünür kalmalı.
          backgroundColor: _isShareLaunch ? Colors.transparent : null,
          body: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settingsProvider),
        ChangeNotifierProvider.value(value: _linkProvider),
        ChangeNotifierProvider.value(value: _listProvider),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            debugShowCheckedModeBanner: false,
            title: 'Linkbook',
            // Paylaşım penceresinde initial route sabitlenir; aksi halde
            // MaterialApp `share_dialog?url=...` rotasını çözmeye çalışır.
            initialRoute: _isShareLaunch ? Navigator.defaultRouteName : null,
            theme: settings.currentTheme,
            home: _isShareLaunch
                // Şeffaf zemin: yalnızca onay diyaloğu görünür.
                ? const Scaffold(
                    backgroundColor: Colors.transparent,
                    body: SizedBox.expand(),
                  )
                : _isUnlocked
                ? const HomeScreen()
                : PinScreen(onSuccess: _onUnlock),
          );
        },
      ),
    );
  }
}
