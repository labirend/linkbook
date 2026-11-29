import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/settings_provider.dart';
import '../../providers/list_provider.dart';
import '../../providers/link_provider.dart';
import '../../data/models/settings_model.dart';
import '../../utils/share_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Listen to auth state changes to rebuild UI
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(settings.tr('settings')),
      ),
      body: ListView(
        children: [
          // Appearance Section
          _buildSectionHeader(context, settings.tr('appearance')),
          

          
          // Theme
          ListTile(
            leading: const Icon(Icons.palette),
            title: Text(settings.tr('theme')),
            subtitle: Text(_getThemeName(settings)),
            onTap: () => _showThemeDialog(context, settings),
          ),
          
          // Language
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(settings.tr('language')),
            subtitle: Text(
              settings.settings.language == AppLanguage.tr
                  ? settings.tr('turkish')
                  : settings.tr('english'),
            ),
            onTap: () => _showLanguageDialog(context, settings),
          ),
          
          // Browser
          ListTile(
            leading: const Icon(Icons.open_in_browser),
            title: Text(settings.tr('browser')),
            subtitle: Text(
              settings.settings.browserMode == BrowserMode.inApp
                  ? settings.tr('inAppBrowser')
                  : settings.tr('externalBrowser'),
            ),
            onTap: () => _showBrowserDialog(context, settings),
          ),

          const Divider(),

          // Security Section
          _buildSectionHeader(context, settings.tr('security')),
          
          SwitchListTile(
            secondary: const Icon(Icons.lock),
            title: Text(settings.tr('pinLock')),
            value: settings.settings.pinEnabled,
            onChanged: (value) {
              if (value) {
                _showSetPinDialog(context, settings);
              } else {
                _showConfirmPinDialog(context, settings);
              }
            },
          ),
          
          if (settings.settings.pinEnabled)
            ListTile(
              leading: const Icon(Icons.edit),
              title: Text(settings.tr('changePin')),
              onTap: () => _showChangePinDialog(context, settings),
            ),

          const Divider(),

          // Backup Section
          _buildSectionHeader(context, settings.tr('backup')),
          
          if (ShareHelper.isSignedIn) ...[
            ListTile(
              leading: CircleAvatar(
                backgroundImage: ShareHelper.currentPhotoUrl != null
                    ? NetworkImage(ShareHelper.currentPhotoUrl!)
                    : null,
                child: ShareHelper.currentPhotoUrl == null
                    ? const Icon(Icons.person)
                    : null,
              ),
              title: Text(settings.tr('signedInAs')),
              subtitle: Text(ShareHelper.currentEmail ?? ''),
              trailing: TextButton(
                onPressed: () async {
                  await ShareHelper.signOut();
                  if (mounted) {
                    setState(() {});
                    context.read<ListProvider>().clearAll();
                    context.read<LinkProvider>().clearAll();
                    context.read<ListProvider>().switchToLocal();
                    context.read<LinkProvider>().setUseLocalDatabase(true);
                    context.read<LinkProvider>().loadUncategorizedLinks();
                  }
                },
                child: Text(settings.tr('signOut')),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.delete_sweep, color: Colors.red),
              title: Text(
                settings.tr('deleteData'),
                style: const TextStyle(color: Colors.red),
              ),
              subtitle: const Text('Tüm verileri kalıcı olarak siler'),
              onTap: () => _confirmDeleteData(context, settings),
            ),
          ] else ...[
            ListTile(
              leading: const Icon(Icons.cloud),
              title: Text(settings.tr('googleDrive')),
              subtitle: const Text('Verilerinizi bulutta yedekleyin'),
              onTap: () async {
                final success = await ShareHelper.signInWithGoogle(
                  context,
                  onSuccess: () {
                    if (mounted) {
                      setState(() {});
                      context.read<ListProvider>().clearAll();
                      context.read<LinkProvider>().clearAll();
                      context.read<ListProvider>().switchToFirestore();
                      context.read<LinkProvider>().setUseLocalDatabase(false);
                      context.read<LinkProvider>().loadUncategorizedLinks();
                    }
                  },
                );
                if (success && mounted) {
                  setState(() {});
                  context.read<ListProvider>().clearAll();
                  context.read<LinkProvider>().clearAll();
                  context.read<ListProvider>().switchToFirestore();
                  context.read<LinkProvider>().setUseLocalDatabase(false);
                  context.read<LinkProvider>().loadUncategorizedLinks();
                }
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.delete_sweep, color: Colors.red),
              title: Text(
                settings.tr('deleteData'),
                style: const TextStyle(color: Colors.red),
              ),
              subtitle: const Text('Cihazınızdaki tüm verileri kalıcı olarak siler'),
              onTap: () => _confirmDeleteData(context, settings),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _getThemeName(SettingsProvider settings) {
    switch (settings.settings.theme) {
      case AppTheme.black:
        return settings.tr('themeBlack');
      case AppTheme.blue:
        return settings.tr('themeBlue');
      case AppTheme.purple:
        return settings.tr('themePurple');
      case AppTheme.red:
        return settings.tr('themeRed');
      case AppTheme.white:
        return settings.tr('themeWhite');
    }
  }



  void _showThemeDialog(BuildContext context, SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('theme')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildThemeOption(context, settings, AppTheme.blue, Colors.blue, settings.tr('themeBlue')),
            _buildThemeOption(context, settings, AppTheme.purple, Colors.purple, settings.tr('themePurple')),
            _buildThemeOption(context, settings, AppTheme.red, Colors.red, settings.tr('themeRed')),
            _buildThemeOption(context, settings, AppTheme.black, Colors.black, settings.tr('themeBlack')),
            _buildThemeOption(context, settings, AppTheme.white, Colors.white, settings.tr('themeWhite')),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    SettingsProvider settings,
    AppTheme theme,
    Color color,
    String name,
  ) {
    final isSelected = settings.settings.theme == theme;
    
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: Colors.grey,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: isSelected
            ? Icon(
                Icons.check,
                color: color == Colors.white ? Colors.black : Colors.white,
                size: 20,
              )
            : null,
      ),
      title: Text(name),
      onTap: () {
        settings.setTheme(theme);
        Navigator.pop(context);
      },
    );
  }

  void _showLanguageDialog(BuildContext context, SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('language')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<AppLanguage>(
              title: Text(settings.tr('turkish')),
              value: AppLanguage.tr,
              groupValue: settings.settings.language,
              onChanged: (value) {
                settings.setLanguage(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<AppLanguage>(
              title: Text(settings.tr('english')),
              value: AppLanguage.en,
              groupValue: settings.settings.language,
              onChanged: (value) {
                settings.setLanguage(value!);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showBrowserDialog(BuildContext context, SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('browser')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<BrowserMode>(
              title: Text(settings.tr('inAppBrowser')),
              value: BrowserMode.inApp,
              groupValue: settings.settings.browserMode,
              onChanged: (value) {
                settings.setBrowserMode(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<BrowserMode>(
              title: Text(settings.tr('externalBrowser')),
              value: BrowserMode.external,
              groupValue: settings.settings.browserMode,
              onChanged: (value) {
                settings.setBrowserMode(value!);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSetPinDialog(BuildContext context, SettingsProvider settings) {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('setPin')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(
                labelText: settings.tr('enterPin'),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(
                labelText: settings.tr('confirmPin'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              if (pinController.text.length == 4 &&
                  pinController.text == confirmController.text) {
                settings.setPin(pinController.text);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('pinSet'))),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('pinMismatch'))),
                );
              }
            },
            child: Text(settings.tr('save')),
          ),
        ],
      ),
    );
  }

  void _showConfirmPinDialog(BuildContext context, SettingsProvider settings) {
    final pinController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('enterPin')),
        content: TextField(
          controller: pinController,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: InputDecoration(
            labelText: settings.tr('enterPin'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              if (settings.verifyPin(pinController.text)) {
                settings.removePin();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('pinRemoved'))),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('wrongPin'))),
                );
              }
            },
            child: Text(settings.tr('confirm')),
          ),
        ],
      ),
    );
  }

  void _showChangePinDialog(BuildContext context, SettingsProvider settings) {
    final currentPinController = TextEditingController();
    final newPinController = TextEditingController();
    final confirmController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('changePin')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentPinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(
                labelText: settings.tr('enterPin'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: newPinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Yeni PIN',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: InputDecoration(
                labelText: settings.tr('confirmPin'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              if (!settings.verifyPin(currentPinController.text)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('wrongPin'))),
                );
                return;
              }
              if (newPinController.text.length == 4 &&
                  newPinController.text == confirmController.text) {
                settings.setPin(newPinController.text);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('pinSet'))),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(settings.tr('pinMismatch'))),
                );
              }
            },
            child: Text(settings.tr('save')),
          ),
        ],
      ),
    );
  }

  Future<void> _performBackup(BuildContext context, SettingsProvider settings) async {
    // TODO: Implement backup to Google Drive
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(settings.tr('backupSuccess'))),
    );
  }

  void _confirmRestore(BuildContext context, SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(settings.tr('restoreBackup')),
        content: Text(settings.tr('restoreConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement restore from Google Drive
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(settings.tr('restoreSuccess'))),
              );
            },
            child: Text(settings.tr('confirm')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteData(BuildContext context, SettingsProvider settings) {
    final isSignedIn = ShareHelper.isSignedIn;
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          settings.tr('deleteData'),
          style: const TextStyle(color: Colors.red),
        ),
        content: Text(isSignedIn 
            ? settings.tr('deleteDataConfirmWithCloud')
            : settings.tr('deleteDataConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(settings.tr('cancel')),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext); // pops the dialog safely
              final success = await ShareHelper.deleteAccount();
              if (mounted) {
                if (success) {
                  // Now 'context' refers to the original SettingsScreen context!
                  context.read<ListProvider>().clearAll();
                  context.read<LinkProvider>().clearAll();
                  context.read<ListProvider>().switchToLocal();
                  context.read<LinkProvider>().setUseLocalDatabase(true);
                  context.read<LinkProvider>().loadUncategorizedLinks();
                  await settings.init();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(settings.tr('deleteDataSuccess'))),
                  );
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(settings.tr('deleteDataFailed'))),
                  );
                }
              }
            },
            child: Text(settings.tr('delete')),
          ),
        ],
      ),
    );
  }
}
