package com.labirend.linkbook

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hızlı bağlantı ekleme penceresi.
 *
 * Başka bir uygulamadan (ör. Instagram) "Paylaş → Linkbook" seçildiğinde bu
 * activity açılır. Arka planı şeffaftır, bu yüzden kaynak uygulama görünür
 * kalır ve süreç öldürülmez. Kullanıcı onaylarsa ya da iptal ederse
 * [close][METHOD_CLOSE] çağrılır, activity kapanır ve kullanıcı aynı
 * uygulamaya döner.
 *
 * Paylaşılan metin initial route üzerinden Dart'a aktarılır:
 * `share_dialog?url=<Uri.encode(payload)>`
 */
class ShareDialogActivity : FlutterActivity() {

    /**
     * Şeffaf arka plan. [FlutterActivity.onCreate] sırasında
     * `getRenderMode()`, `getTransparencyMode()` ve pencere arka planı bu
     * değere göre ayarlanır; ayrıca manifest'te `windowIsTranslucent` olan
     * bir tema kullanılmalıdır.
     */
    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent

    /** Paylaşılan metni Dart tarafına initial route olarak taşır. */
    override fun getInitialRoute(): String {
        val payload = sharedText()
        return if (payload.isNullOrEmpty()) {
            ROUTE_PREFIX
        } else {
            "$ROUTE_PREFIX?url=${Uri.encode(payload)}"
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    METHOD_CLOSE -> {
                        finish()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * `ACTION_SEND` intent'inden metni alır. Paylaşan uygulamaya göre değer
     * `String`, `CharSequence`, dizi veya liste olarak gelebilir.
     */
    private fun sharedText(): String? {
        @Suppress("DEPRECATION")
        val extra = intent?.extras?.get(Intent.EXTRA_TEXT) ?: return null
        return when (extra) {
            is String -> extra
            is CharSequence -> extra.toString()
            is Array<*> -> extra.filterIsInstance<CharSequence>().firstOrNull()?.toString()
            is Collection<*> -> extra.filterIsInstance<CharSequence>().firstOrNull()?.toString()
            else -> extra.toString()
        }
    }

    companion object {
        const val ROUTE_PREFIX = "share_dialog"
        const val METHOD_CHANNEL = "com.labirend.linkbook/share_dialog"
        const val METHOD_CLOSE = "close"
    }
}
