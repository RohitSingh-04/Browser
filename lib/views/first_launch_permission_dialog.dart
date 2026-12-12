import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/stealth_storage_service.dart';

class FirstLaunchPermissionDialog extends StatefulWidget {
  final StealthStorageService storage;
  final bool isSecretProfile;
  final bool initialNetworkActive;
  final bool initialFilesGranted;
  final bool initialNotificationsGranted;
  final bool initialInstallGranted;

  const FirstLaunchPermissionDialog({
    super.key,
    required this.storage,
    this.isSecretProfile = false,
    this.initialNetworkActive = true,
    this.initialFilesGranted = false,
    this.initialNotificationsGranted = true,
    this.initialInstallGranted = false,
  });

  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');

  static Future<void> showIfRequired(
    BuildContext context, {
    required StealthStorageService storage,
    bool isSecretProfile = false,
  }) async {
    try {
      final dynamic raw = await _platformChannel.invokeMethod('checkPermissionStatus');
      final status = raw is Map ? raw : null;
      final networkActive = status?['networkActive'] as bool? ?? true;
      final filesGranted = status?['filesGranted'] as bool? ?? false;
      final notificationsGranted = status?['notificationsGranted'] as bool? ?? true;
      final installGranted = status?['installPackagesGranted'] as bool? ?? true;
      final alreadyCompleted = storage.hasCompletedFirstLaunchSetup();

      // Prompt on first launch or if network access / files / notifications are missing
      if (!alreadyCompleted || !networkActive || !filesGranted || !notificationsGranted) {
        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: alreadyCompleted,
            builder: (_) => FirstLaunchPermissionDialog(
              storage: storage,
              isSecretProfile: isSecretProfile,
              initialNetworkActive: networkActive,
              initialFilesGranted: filesGranted,
              initialNotificationsGranted: notificationsGranted,
              initialInstallGranted: installGranted,
            ),
          );
        }
      }
    } catch (_) {}
  }

  @override
  State<FirstLaunchPermissionDialog> createState() =>
      _FirstLaunchPermissionDialogState();
}

class _FirstLaunchPermissionDialogState
    extends State<FirstLaunchPermissionDialog> with WidgetsBindingObserver {
  late bool _networkActive;
  late bool _filesGranted;
  late bool _notificationsGranted;
  late bool _installGranted;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _networkActive = widget.initialNetworkActive;
    _filesGranted = widget.initialFilesGranted;
    _notificationsGranted = widget.initialNotificationsGranted;
    _installGranted = widget.initialInstallGranted;
    _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    setState(() => _isChecking = true);
    try {
      final dynamic raw =
          await FirstLaunchPermissionDialog._platformChannel.invokeMethod('checkPermissionStatus');
      final status = raw is Map ? raw : null;
      if (mounted) {
        setState(() {
          _networkActive = status?['networkActive'] as bool? ?? true;
          _filesGranted = status?['filesGranted'] as bool? ?? false;
          _notificationsGranted = status?['notificationsGranted'] as bool? ?? true;
          _installGranted = status?['installPackagesGranted'] as bool? ?? true;
          _isChecking = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _requestFiles() async {
    try {
      final dynamic res =
          await FirstLaunchPermissionDialog._platformChannel.invokeMethod('requestFilesPermission');
      final granted = res == true;
      if (mounted) {
        setState(() {
          _filesGranted = granted;
        });
      }
    } catch (_) {}
    await _refreshStatus();
  }

  Future<void> _requestNotifications() async {
    try {
      final dynamic res = await FirstLaunchPermissionDialog._platformChannel
          .invokeMethod('requestNotificationPermission');
      final granted = res == true;
      if (mounted) {
        setState(() {
          _notificationsGranted = granted;
        });
      }
    } catch (_) {}
    await _refreshStatus();
  }

  Future<void> _openNetworkSettings() async {
    try {
      await FirstLaunchPermissionDialog._platformChannel.invokeMethod('openNetworkSettings');
    } catch (_) {}
  }

  Future<void> _requestInstallPackages() async {
    try {
      await FirstLaunchPermissionDialog._platformChannel
          .invokeMethod('requestInstallPackagesPermission');
    } catch (_) {}
    await _refreshStatus();
  }

  void _onFinish() {
    widget.storage.setCompletedFirstLaunchSetup(true);
    Navigator.of(context).pop();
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
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isSecret
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.shield_rounded,
              color: accentColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Permissions Setup',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Internet & Downloads Access',
                  style: TextStyle(
                    color: subColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'To browse websites and save downloads, this browser requires network access and files permission.',
              style: TextStyle(color: subColor, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),

            // Card 1: Internet & Network Access
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _networkActive
                    ? const Color(0xFF00E676).withValues(alpha: 0.08)
                    : Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _networkActive
                      ? const Color(0xFF00E676).withValues(alpha: 0.3)
                      : Colors.amber.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _networkActive ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                        color: _networkActive ? const Color(0xFF00E676) : Colors.amberAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Internet / Network Access',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _networkActive
                              ? const Color(0xFF00E676).withValues(alpha: 0.2)
                              : Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _networkActive ? 'Allowed' : 'Disabled',
                          style: TextStyle(
                            color: _networkActive ? const Color(0xFF00E676) : Colors.amberAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!_networkActive) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Allow network access was turned off for this app on your device (ColorOS/OxygenOS network toggle). Tap below to enable Mobile Data & Wi-Fi.',
                      style: TextStyle(color: Colors.amberAccent, fontSize: 11, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _openNetworkSettings,
                        icon: const Icon(Icons.settings_rounded, size: 16),
                        label: const Text('Enable Network in Settings'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amberAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Card 2: Files & Storage Permission
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _filesGranted
                    ? const Color(0xFF00E676).withValues(alpha: 0.08)
                    : (isSecret ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _filesGranted
                      ? const Color(0xFF00E676).withValues(alpha: 0.3)
                      : (isSecret ? Colors.white12 : Colors.grey.shade300),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _filesGranted ? Icons.folder_rounded : Icons.folder_open_rounded,
                        color: _filesGranted ? const Color(0xFF00E676) : accentColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Files & Downloads Permission',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _filesGranted
                              ? const Color(0xFF00E676).withValues(alpha: 0.2)
                              : Colors.grey.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _filesGranted ? 'Granted' : 'Required',
                          style: TextStyle(
                            color: _filesGranted ? const Color(0xFF00E676) : subColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!_filesGranted) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Required to download files, photos, and save web content to your device.',
                      style: TextStyle(color: subColor, fontSize: 11, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _requestFiles,
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                        label: const Text('Allow Files Access'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: isSecret ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Card 3: Notifications Permission (Download progress & finished alerts)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _notificationsGranted
                    ? const Color(0xFF00E676).withValues(alpha: 0.08)
                    : (isSecret ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _notificationsGranted
                      ? const Color(0xFF00E676).withValues(alpha: 0.3)
                      : (isSecret ? Colors.white12 : Colors.grey.shade300),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _notificationsGranted
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        color: _notificationsGranted ? const Color(0xFF00E676) : accentColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Download Notifications',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _notificationsGranted
                              ? const Color(0xFF00E676).withValues(alpha: 0.2)
                              : Colors.grey.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _notificationsGranted ? 'Allowed' : 'Required',
                          style: TextStyle(
                            color: _notificationsGranted ? const Color(0xFF00E676) : subColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!_notificationsGranted) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Allows live download progress bars and file-complete notifications.',
                      style: TextStyle(color: subColor, fontSize: 11, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _requestNotifications,
                        icon: const Icon(Icons.notifications_active_outlined, size: 16),
                        label: const Text('Allow Notifications'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: isSecret ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Card 4: Install Unknown Apps (APK Install Permission)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _installGranted
                    ? const Color(0xFF00E676).withValues(alpha: 0.08)
                    : (isSecret ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _installGranted
                      ? const Color(0xFF00E676).withValues(alpha: 0.3)
                      : (isSecret ? Colors.white12 : Colors.grey.shade300),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.android_rounded,
                        color: _installGranted ? const Color(0xFF00E676) : accentColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Install APK Packages',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _installGranted
                              ? const Color(0xFF00E676).withValues(alpha: 0.2)
                              : Colors.grey.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _installGranted ? 'Allowed' : 'Optional',
                          style: TextStyle(
                            color: _installGranted ? const Color(0xFF00E676) : subColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!_installGranted) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Allows opening and installing downloaded .apk files directly from Downloads.',
                      style: TextStyle(color: subColor, fontSize: 11, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _requestInstallPackages,
                        icon: const Icon(Icons.install_mobile_rounded, size: 16),
                        label: const Text('Allow APK Installs'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: isSecret ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (_isChecking)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        TextButton(
          onPressed: _refreshStatus,
          child: Text('Check Again', style: TextStyle(color: subColor)),
        ),
        ElevatedButton(
          onPressed: _onFinish,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00E676),
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Start Browsing', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
