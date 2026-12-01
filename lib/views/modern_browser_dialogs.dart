import 'package:flutter/material.dart';

class ModernBrowserDialogs {
  static String _extractHost(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.host.isNotEmpty) return uri.host;
    } catch (_) {}
    return url.isEmpty ? 'Website' : url;
  }

  static RoundedRectangleBorder _dialogShape(bool isSecret) => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isSecret
              ? Colors.cyanAccent.withValues(alpha: 0.25)
              : Colors.black.withValues(alpha: 0.08),
        ),
      );

  static Future<void> showJsAlert(
    BuildContext context, {
    required String url,
    required String message,
    required bool isSecret,
  }) async {
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : const Color(0xFF0F172A);
    final subColor = isSecret ? Colors.white60 : const Color(0xFF64748B);
    final accent = isSecret ? Colors.cyanAccent : const Color(0xFF2563EB);
    final host = _extractHost(url);

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: _dialogShape(isSecret),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.notifications_none_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Page Alert',
                    style: TextStyle(color: subColor, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            message,
            style: TextStyle(
              color: isSecret ? Colors.white.withValues(alpha: 0.88) : const Color(0xFF334155),
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isSecret ? Colors.black : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  static Future<bool> showJsConfirm(
    BuildContext context, {
    required String url,
    required String message,
    required bool isSecret,
  }) async {
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : const Color(0xFF0F172A);
    final subColor = isSecret ? Colors.white60 : const Color(0xFF64748B);
    final accent = isSecret ? Colors.cyanAccent : const Color(0xFF2563EB);
    final host = _extractHost(url);

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: _dialogShape(isSecret),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.help_outline_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Confirmation Required',
                    style: TextStyle(color: subColor, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            message,
            style: TextStyle(
              color: isSecret ? Colors.white.withValues(alpha: 0.88) : const Color(0xFF334155),
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: TextStyle(color: subColor, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isSecret ? Colors.black : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<String> showJsPrompt(
    BuildContext context, {
    required String url,
    required String message,
    String? defaultText,
    required bool isSecret,
  }) async {
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : const Color(0xFF0F172A);
    final subColor = isSecret ? Colors.white60 : const Color(0xFF64748B);
    final accent = isSecret ? Colors.cyanAccent : const Color(0xFF2563EB);
    final host = _extractHost(url);
    final controller = TextEditingController(text: defaultText ?? '');

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: _dialogShape(isSecret),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.edit_note_rounded, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Input Requested',
                    style: TextStyle(color: subColor, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isNotEmpty) ...[
              Text(
                message,
                style: TextStyle(
                  color: isSecret ? Colors.white.withValues(alpha: 0.88) : const Color(0xFF334155),
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                filled: true,
                fillColor: isSecret
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFFF1F5F9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: Text('Cancel', style: TextStyle(color: subColor, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isSecret ? Colors.black : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text('Submit', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    controller.dispose();
    return result ?? '';
  }

  static Future<Map<String, String>?> showHttpAuthDialog(
    BuildContext context, {
    required String host,
    required String realm,
    required bool isSecret,
  }) async {
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : const Color(0xFF0F172A);
    final subColor = isSecret ? Colors.white60 : const Color(0xFF64748B);
    final accent = isSecret ? Colors.cyanAccent : const Color(0xFF2563EB);
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    final res = await showDialog<Map<String, String>?>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: _dialogShape(isSecret),
        title: Row(
          children: [
            Icon(Icons.lock_person_rounded, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sign in to $host',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (realm.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(realm, style: TextStyle(color: subColor, fontSize: 12)),
              ),
            TextField(
              controller: userCtrl,
              style: TextStyle(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Username',
                labelStyle: TextStyle(color: subColor),
                filled: true,
                fillColor: isSecret ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              obscureText: true,
              style: TextStyle(color: textColor, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Password',
                labelStyle: TextStyle(color: subColor),
                filled: true,
                fillColor: isSecret ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text('Cancel', style: TextStyle(color: subColor)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop({
              'user': userCtrl.text,
              'pass': passCtrl.text,
            }),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isSecret ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Sign In', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    userCtrl.dispose();
    passCtrl.dispose();
    return res;
  }

  static Future<bool> showWebPermissionDialog(
    BuildContext context, {
    required String permissionLabel,
    required bool isSecret,
  }) async {
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : const Color(0xFF0F172A);
    final subColor = isSecret ? Colors.white60 : const Color(0xFF64748B);
    final accent = isSecret ? Colors.cyanAccent : const Color(0xFF2563EB);

    final granted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: _dialogShape(isSecret),
        title: Row(
          children: [
            Icon(Icons.security_rounded, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Site Permission',
                style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Text(
          'This website is requesting access to: $permissionLabel.',
          style: TextStyle(color: subColor, fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Deny', style: TextStyle(color: subColor)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isSecret ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Allow', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return granted ?? false;
  }

  static Future<void> showNoticeDialog(
    BuildContext context, {
    required String title,
    required String message,
    bool isError = false,
    bool isSecret = false,
  }) async {
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : const Color(0xFF0F172A);
    final subColor = isSecret ? Colors.white70 : const Color(0xFF475569);
    final accent = isError ? Colors.redAccent : (isSecret ? Colors.cyanAccent : const Color(0xFF2563EB));

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: _dialogShape(isSecret),
        title: Row(
          children: [
            Icon(isError ? Icons.error_outline_rounded : Icons.info_outline_rounded, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Text(message, style: TextStyle(color: subColor, fontSize: 13.5, height: 1.4)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isError || !isSecret ? Colors.white : Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
