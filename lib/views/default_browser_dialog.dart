import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DefaultBrowserDialog extends StatefulWidget {
  final bool isSecretProfile;

  const DefaultBrowserDialog({
    super.key,
    this.isSecretProfile = false,
  });

  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');

  static Future<bool> isDefaultBrowser() async {
    try {
      final res = await _platformChannel.invokeMethod<bool>('isDefaultBrowser');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> setAsDefaultBrowser() async {
    try {
      final res = await _platformChannel.invokeMethod<String>('setAsDefaultBrowser');
      return res;
    } catch (e) {
      return null;
    }
  }

  static Future<void> openDefaultAppSettings() async {
    try {
      await _platformChannel.invokeMethod('openDefaultAppSettings');
    } catch (_) {}
  }

  @override
  State<DefaultBrowserDialog> createState() => _DefaultBrowserDialogState();
}

class _DefaultBrowserDialogState extends State<DefaultBrowserDialog> {
  bool _isLoading = true;
  bool _isDefault = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    setState(() => _isLoading = true);
    final isDef = await DefaultBrowserDialog.isDefaultBrowser();
    if (mounted) {
      setState(() {
        _isDefault = isDef;
        _isLoading = false;
      });
    }
  }

  Future<void> _requestSetDefault() async {
    await DefaultBrowserDialog.setAsDefaultBrowser();
    if (!mounted) return;

    await Future.delayed(const Duration(milliseconds: 500));
    await _checkStatus();
  }

  @override
  Widget build(BuildContext context) {
    final isSecret = widget.isSecretProfile;
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : Colors.black87;
    final subColor = isSecret ? Colors.white70 : Colors.black54;
    final accentColor = isSecret ? Colors.cyanAccent : Colors.blueAccent;

    return AlertDialog(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSecret
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.language_rounded,
              color: accentColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Default Browser',
              style: TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _isDefault
                  ? const Color(0xFF00E676).withValues(alpha: 0.12)
                  : (isSecret ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade100),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isDefault
                    ? const Color(0xFF00E676).withValues(alpha: 0.4)
                    : (isSecret ? Colors.white12 : Colors.grey.shade300),
              ),
            ),
            child: Row(
              children: [
                if (_isLoading)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accentColor,
                    ),
                  )
                else
                  Icon(
                    _isDefault ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                    color: _isDefault ? const Color(0xFF00E676) : Colors.amberAccent,
                    size: 20,
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isLoading
                        ? 'Checking system status...'
                        : (_isDefault
                            ? 'Currently set as your Default Browser'
                            : 'Not set as your Default Browser'),
                    style: TextStyle(
                      color: _isDefault
                          ? const Color(0xFF00E676)
                          : (_isLoading ? subColor : (isSecret ? Colors.white : Colors.black87)),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Text(
            'When configured as default, external links clicked in apps (like WhatsApp, Gmail, X, and messages) will open directly inside this browser.',
            style: TextStyle(color: subColor, fontSize: 13, height: 1.4),
          ),

          const SizedBox(height: 16),

          // Action 1: Set Default Browser
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _requestSetDefault,
              icon: Icon(
                _isDefault ? Icons.done_all_rounded : Icons.verified_user_rounded,
                size: 18,
              ),
              label: Text(_isDefault ? 'Default Browser Active' : 'Set as Default Browser'),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: isSecret ? Colors.black : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Action 2: Open by default settings
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                DefaultBrowserDialog.openDefaultAppSettings();
              },
              icon: const Icon(Icons.settings_applications_rounded, size: 18),
              label: const Text('Open by Default Settings'),
              style: OutlinedButton.styleFrom(
                foregroundColor: textColor,
                side: BorderSide(
                  color: isSecret
                      ? Colors.white.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.2),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Tip
          Text(
            'Tip: You can also change this anytime in Android Settings > Apps > Default apps > Browser app.',
            style: TextStyle(
              color: isSecret ? Colors.white38 : Colors.black38,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Close',
            style: TextStyle(color: subColor),
          ),
        ),
      ],
    );
  }
}
