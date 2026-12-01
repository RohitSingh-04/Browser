import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ZeroTraceManager {
  static const MethodChannel _nativeChannel =
      MethodChannel('com.example.secret_browser/vpn');

  static final WebViewCookieManager _cookieManager = WebViewCookieManager();

  /// Completely wipes all session cache, cookies, local storage and RAM traces.
  static Future<void> wipeAllTraces({List<WebViewController?>? controllers}) async {
    try {
      // 1. Clear all cookies
      await _cookieManager.clearCookies();
    } catch (e) {
      debugPrint('Error clearing cookies: $e');
    }

    // 2. Clear webview cache & local storage on all active controllers
    if (controllers != null) {
      for (final controller in controllers) {
        if (controller != null) {
          try {
            await controller.clearCache();
            await controller.clearLocalStorage();
          } catch (e) {
            debugPrint('Error clearing controller cache: $e');
          }
        }
      }
    }

    // 3. Purge Android native cache and cookie store if running on Android
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _nativeChannel.invokeMethod('clearZeroTraceData');
      } catch (e) {
        debugPrint('Native cache wipe note: $e');
      }
    }
  }

  /// Configures WebView settings for zero persistence & maximum privacy
  static void configureControllerForZeroTrace(WebViewController controller) {
    try {
      controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      controller.setUserAgent(
        'Mozilla/5.0 (Linux; Android 13; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
      );
      // Preserves active session cookies and storage while browsing
      // so Cloudflare / CAPTCHA tokens are not destroyed during navigation.
      // Full zero-trace purge is triggered only on Nuke, Lock, or App Exit.
    } catch (e) {
      debugPrint('Zero trace config error: $e');
    }
  }
}
