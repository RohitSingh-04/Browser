import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/stealth_storage_service.dart';
import 'default_browser_dialog.dart';
import 'download_settings_dialog.dart';
import 'history_view.dart';

class SettingsView extends StatefulWidget {
  final StealthStorageService storage;
  final bool isSecretProfile;
  final Function(String url) onNavigate;
  final VoidCallback onWipeRamSession;
  final VoidCallback? onKeepTabsChanged;

  const SettingsView({
    super.key,
    required this.storage,
    required this.isSecretProfile,
    required this.onNavigate,
    required this.onWipeRamSession,
    this.onKeepTabsChanged,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> with WidgetsBindingObserver {
  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');

  late bool _keepSecretTabs;
  late String _searchEngine;
  bool _notificationsGranted = true;
  bool _filesGranted = true;
  bool _networkActive = true;
  bool _installPackagesGranted = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _keepSecretTabs = widget.storage.getKeepSecretTabs();
    _searchEngine = widget.storage.getSearchEngine();
    _refreshPermissionStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissionStatus();
    }
  }

  Future<void> _refreshPermissionStatus() async {
    try {
      final dynamic raw = await _platformChannel.invokeMethod('checkPermissionStatus');
      final status = raw is Map ? raw : null;
      if (mounted && status != null) {
        setState(() {
          _notificationsGranted = status['notificationsGranted'] as bool? ?? true;
          _filesGranted = status['filesGranted'] as bool? ?? true;
          _networkActive = status['networkActive'] as bool? ?? true;
          _installPackagesGranted = status['installPackagesGranted'] as bool? ?? true;
        });
      }
    } catch (_) {}
  }

  Future<void> _requestNotifications() async {
    try {
      await _platformChannel.invokeMethod('requestNotificationPermission');
    } catch (_) {}
    await _refreshPermissionStatus();
  }

  Future<void> _requestFiles() async {
    try {
      await _platformChannel.invokeMethod('requestFilesPermission');
    } catch (_) {}
    await _refreshPermissionStatus();
  }

  Future<void> _openNetworkSettings() async {
    try {
      await _platformChannel.invokeMethod('openNetworkSettings');
    } catch (_) {}
  }

  Future<void> _requestInstallPackages() async {
    try {
      await _platformChannel.invokeMethod('requestInstallPackagesPermission');
    } catch (_) {}
    await _refreshPermissionStatus();
  }

  void _confirmWipeRam() {
    final isDark = widget.isSecretProfile;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade200,
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            ),
            const SizedBox(width: 12),
            Text(
              'Wipe RAM Session?',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ],
        ),
        content: Text(
          'This will clear active cookies, WebView cache, session storage, and close all open tabs in this browser.',
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black54,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
              widget.onWipeRamSession();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Wipe Now', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color subColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: subColor,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildStatusPill(bool ok, String okLabel, String badLabel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ok
            ? const Color(0xFF00E676).withValues(alpha: 0.15)
            : Colors.amber.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        ok ? okLabel : badLabel,
        style: TextStyle(
          color: ok ? const Color(0xFF00C853) : Colors.amber.shade800,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isSecretProfile;
    final bgColor = isDark ? const Color(0xFF0D1117) : const Color(0xFFF8F9FA);
    final cardColor = isDark ? const Color(0xFF161B22) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = isDark ? Colors.white54 : const Color(0xFF64748B);
    final accentColor = isDark ? Colors.cyanAccent : const Color(0xFF2563EB);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        title: Text(
          isDark ? 'Vault Settings' : 'Browser Settings',
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Privacy & History / Tabs
          _buildSectionHeader(isDark ? 'Vault Privacy' : 'History & Privacy', subColor),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                if (!isDark) ...[
                  ListTile(
                    leading: Icon(Icons.history_rounded, color: accentColor),
                    title: Text(
                      'History',
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'View, search, or delete browsing history',
                      style: TextStyle(color: subColor, fontSize: 12),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: subColor),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HistoryView(
                            isSecretProfile: false,
                            onNavigate: (url) {
                              Navigator.pop(context); // Close settings
                              widget.onNavigate(url);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, color: borderColor),
                ] else ...[
                  SwitchListTile(
                    secondary: Icon(Icons.tab_rounded, color: accentColor),
                    activeThumbColor: accentColor,
                    title: Text(
                      'Keep Open Tabs',
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Restore last open tabs & groups when unlocking. History is never saved.',
                      style: TextStyle(color: subColor, fontSize: 11.5),
                    ),
                    value: _keepSecretTabs,
                    onChanged: (val) async {
                      await widget.storage.setKeepSecretTabs(val);
                      setState(() {
                        _keepSecretTabs = val;
                      });
                      widget.onKeepTabsChanged?.call();
                    },
                  ),
                  Divider(height: 1, color: borderColor),
                ],
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                  title: const Text(
                    'Wipe RAM Session',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Clear active cookies, WebView cache, and close open tabs',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  onTap: _confirmWipeRam,
                ),
              ],
            ),
          ),

          // General & Downloads
          _buildSectionHeader('Browser & Downloads', subColor),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.language_rounded, color: accentColor),
                  title: Text(
                    'Default Browser',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Set as default browser & Open by default links',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: subColor),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => DefaultBrowserDialog(
                        isSecretProfile: widget.isSecretProfile,
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: borderColor),
                ListTile(
                  leading: Icon(Icons.folder_rounded, color: accentColor),
                  title: Text(
                    'Default Download Location',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    widget.storage.getDefaultDownloadPath(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: subColor),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => DownloadSettingsDialog(
                        storage: widget.storage,
                        onSettingsChanged: () {
                          if (mounted) setState(() {});
                        },
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: borderColor),
                ListTile(
                  leading: Icon(Icons.search_rounded, color: accentColor),
                  title: Text(
                    'Search Engine',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _searchEngine,
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: DropdownButton<String>(
                    value: _searchEngine == 'Google' ? 'Google' : 'DuckDuckGo',
                    underline: const SizedBox.shrink(),
                    dropdownColor: cardColor,
                    style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600),
                    items: const [
                      DropdownMenuItem(value: 'DuckDuckGo', child: Text('DuckDuckGo')),
                      DropdownMenuItem(value: 'Google', child: Text('Google')),
                    ],
                    onChanged: (val) async {
                      if (val != null) {
                        await widget.storage.setSearchEngine(val);
                        setState(() => _searchEngine = val);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          // Permissions & Notifications
          _buildSectionHeader('Permissions & Notifications', subColor),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    _notificationsGranted
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_off_rounded,
                    color: _notificationsGranted ? const Color(0xFF00C853) : Colors.amber,
                  ),
                  title: Text(
                    'Download Notifications',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Show live download progress & completion alerts',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: _buildStatusPill(_notificationsGranted, 'Allowed', 'Enable'),
                  onTap: _requestNotifications,
                ),
                Divider(height: 1, color: borderColor),
                ListTile(
                  leading: Icon(
                    _filesGranted ? Icons.folder_copy_rounded : Icons.folder_open_rounded,
                    color: _filesGranted ? const Color(0xFF00C853) : Colors.amber,
                  ),
                  title: Text(
                    'Files & Storage Access',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Save downloaded files and images to device',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: _buildStatusPill(_filesGranted, 'Granted', 'Enable'),
                  onTap: _requestFiles,
                ),
                Divider(height: 1, color: borderColor),
                ListTile(
                  leading: Icon(
                    _networkActive ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    color: _networkActive ? const Color(0xFF00C853) : Colors.amber,
                  ),
                  title: Text(
                    'Internet / Network Access',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Wi-Fi and mobile data permission',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: _buildStatusPill(_networkActive, 'Active', 'Settings'),
                  onTap: _openNetworkSettings,
                ),
                Divider(height: 1, color: borderColor),
                ListTile(
                  leading: Icon(
                    Icons.android_rounded,
                    color: _installPackagesGranted ? const Color(0xFF00C853) : Colors.amber,
                  ),
                  title: Text(
                    'Install Unknown Apps (APK)',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Install downloaded APK files directly from Downloads',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: _buildStatusPill(_installPackagesGranted, 'Allowed', 'Enable'),
                  onTap: _requestInstallPackages,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
