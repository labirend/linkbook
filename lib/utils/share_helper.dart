import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/models/list_model.dart';
import '../widgets/share_list_dialog.dart';
import '../services/local_database_service.dart';
import '../services/api_client.dart';
import 'google_oauth.dart';

/// Kimlik ve paylaşım akışı (Supabase Auth: anonim + Google).
///
/// Eski Firebase Auth deseni korunur: uygulama anonim açılır, paylaşım için
/// Google hesabı bağlanır. Veri API'de `owner_id` ile tutulur.
class ShareHelper {
  static final LocalDatabaseService _localDb = LocalDatabaseService();

  static SupabaseClient get _auth => Supabase.instance.client;

  /// Google ile giriş yapıldı mı? (anonim oturumda e-posta yoktur)
  static bool get isSignedIn {
    try {
      final user = _auth.auth.currentUser;
      if (user == null) return false;
      final email = user.email;
      return email != null && email.isNotEmpty;
    } catch (_) {
      // Supabase henüz başlatılmadı (ör. test) → giriş yapılmamış say.
      return false;
    }
  }

  static String? get currentEmail {
    try {
      final email = _auth.auth.currentUser?.email;
      if (email == null || email.isEmpty) return null;
      return email;
    } catch (_) {
      return null;
    }
  }

  static String? get currentPhotoUrl {
    try {
      return _auth.auth.currentUser?.userMetadata?['avatar_url'] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<void> handleShareList(BuildContext context, ListModel list) async {
    if (!isSignedIn) {
      _showSignInPrompt(context, list);
    } else {
      _showShareDialog(context, list);
    }
  }

  static void _showSignInPrompt(BuildContext context, ListModel list) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Google Hesabınızı Bağlayın'),
        content: const Text(
          'Listelerinizi arkadaşlarınızla paylaşabilmek için Google hesabınızı bağlamalısınız. Bu sayede verileriniz bulutta yedeklenir ve farklı cihazlarınızda senkronize edilir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final success = await signInWithGoogle(context);
              if (success && context.mounted) {
                _showShareDialog(context, list);
              }
            },
            icon: const Icon(Icons.cloud),
            label: const Text('Google ile Yedekle'),
          ),
        ],
      ),
    );
  }

  static Future<bool> signInWithGoogle(
    BuildContext context, {
    Function? onSuccess,
  }) async {
    final overlay = OverlayEntry(
      builder: (context) => Container(
        color: Colors.black38,
        child: const Center(child: CircularProgressIndicator()),
      ),
    );

    final overlayState = Overlay.of(context);
    overlayState.insert(overlay);

    try {
      // Mevcut anonim oturumun yerini Google oturumu alır; veri sıfırlanır
      // (reform kararı: kullanıcı verisi taşınmaz).
      final user = await GoogleOAuth.signIn();
      if (user == null) {
        overlay.remove();
        return false;
      }

      final newEmail = currentEmail;
      overlay.remove();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hoş geldin, $newEmail!')),
        );
      }

      if (onSuccess != null) {
        onSuccess();
      }

      return true;
    } catch (e) {
      overlay.remove();
      debugPrint('Google Sign-In error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Giriş başarısız oldu. Lütfen tekrar deneyin.\n$e'),
          ),
        );
      }
      return false;
    }
  }

  static Future<void> signOut() async {
    try {
      await _auth.auth.signOut();
      // Yeni anonim oturum: uygulama yerel modda çalışmaya devam eder.
      await _auth.auth.signInAnonymously();
    } catch (e) {
      debugPrint('Sign out error: $e');
    }
  }

  /// Hesabı kalıcı olarak siler: yerel veri → tercihler → Google → Supabase.
  static Future<bool> deleteAccount() async {
    try {
      // 1. Yerel veritabanını temizle
      await _localDb.clearAllData();

      // 2. SharedPreferences'ı temizle
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      // 3. Hesabı API üzerinden kalıcı olarak sil
      //    (`DELETE /v1/core/account` → auth.users + uygulama verileri)
      try {
        await apiClient.delete('/v1/core/account');
      } catch (e) {
        debugPrint('Account delete error: $e');
      }

      await _auth.auth.signOut();

      // 4. Yeni anonim oturum
      await _auth.auth.signInAnonymously();

      return true;
    } catch (e) {
      debugPrint('Account deletion error: $e');
      return false;
    }
  }

  static void _showShareDialog(BuildContext context, ListModel list) {
    showDialog(
      context: context,
      builder: (context) => ShareListDialog(list: list),
    );
  }
}
