import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Google ile giriş: Supabase'in tarayıcı (OAuth + PKCE) akışı.
///
/// Android'de Google, uygulamayı paket adı + imza (SHA-1) ile tanır. Bu akış
/// tarayıcı üzerinden çalıştığı için Android OAuth istemcisi, SHA parmak izi
/// veya `google_sign_in` bağımlılığı gerekmez. Google onay ekranından dönüş,
/// aşağıdaki derin bağlantı adresiyle yapılır.
class GoogleOAuth {
  GoogleOAuth._();

  /// Supabase panelinde Authentication > URL Configuration > Redirect URLs
  /// listesinde birebir aynı olmalıdır.
  static const String redirectUrl = 'com.labirend.linkbook://login-callback';

  static SupabaseClient get _auth => Supabase.instance.client;

  /// Tarayıcıyı açar ve oturum kurulana kadar bekler.
  /// Kullanıcı vazgeçerse `null` döner.
  static Future<User?> signIn() async {
    final completer = Completer<User?>();
    StreamSubscription<AuthState>? subscription;
    AppLifecycleListener? lifecycle;
    Timer? cancelTimer;
    var browserOpened = false;

    void finish(User? user) {
      if (!completer.isCompleted) completer.complete(user);
    }

    subscription = _auth.auth.onAuthStateChange.listen((state) {
      final user = state.session?.user;
      if (user != null && state.event == AuthChangeEvent.signedIn) {
        finish(user);
      }
    });

    lifecycle = AppLifecycleListener(
      onPause: () => browserOpened = true,
      onResume: () {
        if (!browserOpened || completer.isCompleted) return;
        // Derin bağlantının işlenmesine fırsat ver; gelmezse vazgeçilmiş say.
        cancelTimer?.cancel();
        cancelTimer = Timer(const Duration(seconds: 10), () {
          if (completer.isCompleted) return;
          final current = _auth.auth.currentUser;
          finish(current != null && !current.isAnonymous ? current : null);
        });
      },
    );

    try {
      final launched = await _auth.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUrl,
      );
      if (!launched) return null;
      return await completer.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => null,
      );
    } finally {
      cancelTimer?.cancel();
      await subscription.cancel();
      lifecycle.dispose();
    }
  }
}
