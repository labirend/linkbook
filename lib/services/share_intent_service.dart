import 'dart:async';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

class ShareIntentService {
  static StreamSubscription? _subscription;
  static Function(String)? _onSharedText;

  static void init({required Function(String) onSharedText}) {
    _onSharedText = onSharedText;

    // Handle shared text when app is opened
    ReceiveSharingIntent.instance.getInitialMedia().then((value) {
      if (value.isNotEmpty) {
        final sharedText = value.first.path;
        if (sharedText.isNotEmpty) {
          _onSharedText?.call(sharedText);
        }
      }
    }).catchError((Object e) {
      // Platform kanalı kullanılamıyorsa (ör. test) sessizce geç.
    });

    // Handle shared text while app is running
    _subscription = ReceiveSharingIntent.instance.getMediaStream().listen((
      value,
    ) {
      if (value.isNotEmpty) {
        final sharedText = value.first.path;
        if (sharedText.isNotEmpty) {
          _onSharedText?.call(sharedText);
        }
      }
    }, onError: (Object e) {
      // Platform kanalı kullanılamıyorsa (ör. test) sessizce geç.
    });
  }

  static void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _onSharedText = null;
  }

  // Extract URL from shared text
  static String? extractUrl(String text) {
    // Regular expression to match URLs
    final urlRegex = RegExp(
      r'https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)',
      caseSensitive: false,
    );

    final match = urlRegex.firstMatch(text);
    return match?.group(0);
  }
}
