import 'dart:io';
import 'package:flutter/material.dart';
import '../services/stealth_storage_service.dart';

class DownloadSettingsDialog extends StatefulWidget {
  final StealthStorageService storage;
  final VoidCallback? onSettingsChanged;

  const DownloadSettingsDialog({
    super.key,
    required this.storage,
    this.onSettingsChanged,
  });

  @override
  State<DownloadSettingsDialog> createState() => _DownloadSettingsDialogState();
}

class _DownloadSettingsDialogState extends State<DownloadSettingsDialog> {
  late TextEditingController _pathController;
  late String _selectedPreset;

  static const String presetPublic = '/storage/emulated/0/Download';
  static const String presetPrivate = 'stealth_vault';

  @override
  void initState() {
    super.initState();
    final currentPath = widget.storage.getDefaultDownloadPath();
    _pathController = TextEditingController(text: currentPath);

    if (currentPath == presetPublic) {
      _selectedPreset = 'public';
    } else if (currentPath.contains('app_flutter') || currentPath == presetPrivate) {
      _selectedPreset = 'private';
    } else {
      _selectedPreset = 'custom';
    }
  }

  @override
  void dispose() {
    _pathController.dispose();
    super.dispose();
  }

  void _save() async {
    final path = _pathController.text.trim();
    if (path.isEmpty) {
      return;
    }

    // Ensure directory exists or can be created
    try {
      final dir = Directory(path);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
    } catch (e) {
      debugPrint('Note: Directory creation warning: $e');
    }

    await widget.storage.setDefaultDownloadPath(path);
    widget.onSettingsChanged?.call();

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF161B22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      title: const Row(
        children: [
          Icon(Icons.folder_special_rounded, color: Colors.cyanAccent, size: 24),
          SizedBox(width: 10),
          Text(
            'Download Settings',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default Download Location:',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            // Option 1: Public Downloads Folder
            _buildPresetTile(
              presetKey: 'public',
              title: 'Standard Downloads Folder',
              subtitle: '/storage/emulated/0/Download (Visible in phone Files app)',
              icon: Icons.folder_rounded,
              onTap: () {
                setState(() {
                  _selectedPreset = 'public';
                  _pathController.text = presetPublic;
                });
              },
            ),
            const SizedBox(height: 8),

            // Option 2: Stealth Private Storage
            _buildPresetTile(
              presetKey: 'private',
              title: 'Stealth Private Vault',
              subtitle: 'Isolated app storage • Hidden from gallery and external apps',
              icon: Icons.security_rounded,
              onTap: () {
                setState(() {
                  _selectedPreset = 'private';
                  _pathController.text =
                      '${Directory.systemTemp.parent.path}${Platform.pathSeparator}app_flutter${Platform.pathSeparator}Downloads';
                });
              },
            ),
            const SizedBox(height: 8),

            // Option 3: Custom Path
            _buildPresetTile(
              presetKey: 'custom',
              title: 'Custom Folder Path',
              subtitle: 'Specify a custom directory path on your device storage',
              icon: Icons.edit_location_alt_rounded,
              onTap: () {
                setState(() {
                  _selectedPreset = 'custom';
                });
              },
            ),

            const SizedBox(height: 16),
            const Text(
              'Selected Path:',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _pathController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.cyanAccent),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyanAccent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Save Location', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildPresetTile({
    required String presetKey,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isSelected = _selectedPreset == presetKey;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.cyanAccent.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.cyanAccent : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.cyanAccent : Colors.white60,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? Colors.cyanAccent : Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.cyanAccent,
                size: 18,
              ),
          ],
        ),
      ),
    );
  }
}
