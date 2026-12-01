import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/wallpaper_item.dart';
import '../services/stealth_storage_service.dart';

class WallpaperSettingsDialog extends StatefulWidget {
  final StealthStorageService storage;
  final VoidCallback onWallpaperChanged;

  const WallpaperSettingsDialog({
    super.key,
    required this.storage,
    required this.onWallpaperChanged,
  });

  @override
  State<WallpaperSettingsDialog> createState() =>
      _WallpaperSettingsDialogState();
}

class _WallpaperSettingsDialogState extends State<WallpaperSettingsDialog>
    with WidgetsBindingObserver {
  late String _selectedPath;
  late double _overlayDarkness;
  late double _blurAmount;
  late double _uiOpacity;
  late double _zoomRadius;
  late double _zoomPercentage;
  late List<WallpaperItem> _wallpapers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedPath = widget.storage.getWallpaperPath();
    _overlayDarkness = widget.storage.getWallpaperOverlay();
    _blurAmount = widget.storage.getWallpaperBlur();
    _uiOpacity = widget.storage.getUiOpacity();
    _zoomRadius = widget.storage.getZoomRadius();
    _zoomPercentage = widget.storage.getZoomPercentage();
    _wallpapers = widget.storage.getWallpapers();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
      }
    }
  }

  void _save() async {
    await widget.storage.setWallpaperPath(_selectedPath);
    await widget.storage.setWallpaperOverlay(_overlayDarkness);
    await widget.storage.setWallpaperBlur(_blurAmount);
    await widget.storage.setUiOpacity(_uiOpacity);
    await widget.storage.setZoomRadius(_zoomRadius);
    await widget.storage.setZoomPercentage(_zoomPercentage);

    widget.onWallpaperChanged();

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _openAddWallpaperDialog() async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    String previewUrl = '';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF121721),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            title: const Row(
              children: [
                Icon(Icons.add_photo_alternate_rounded,
                    color: Colors.cyanAccent, size: 22),
                SizedBox(width: 8),
                Text(
                  'Add New Wallpaper',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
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
                  // Live preview thumbnail
                  Container(
                    height: 135,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0E14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: previewUrl.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.image_outlined,
                                    color: Colors.white24, size: 34),
                                SizedBox(height: 6),
                                Text(
                                  'Enter image URL or pick preset below',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 11),
                                ),
                              ],
                            ),
                          )
                        : _buildThumbnail(previewUrl),
                  ),
                  const SizedBox(height: 14),

                  // Title input
                  const Text(
                    'Wallpaper Name:',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: titleController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'e.g. Cyber Skyline',
                      hintStyle:
                          TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Image URL input
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Image URL or Path:',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      InkWell(
                        onTap: () async {
                          final data =
                              await Clipboard.getData(Clipboard.kTextPlain);
                          if (data?.text != null &&
                              data!.text!.trim().isNotEmpty) {
                            urlController.text = data.text!.trim();
                            setDialogState(() {
                              previewUrl = data.text!.trim();
                            });
                          }
                        },
                        child: const Row(
                          children: [
                            Icon(Icons.paste_rounded,
                                color: Colors.cyanAccent, size: 13),
                            SizedBox(width: 3),
                            Text(
                              'Paste Clipboard',
                              style: TextStyle(
                                color: Colors.cyanAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: urlController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    onChanged: (val) {
                      setDialogState(() {
                        previewUrl = val.trim();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'https://... or /storage/...',
                      hintStyle:
                          TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Curated Inspirations (1-tap fill)
                  const Text(
                    'Curated Presets (1-Tap):',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildCuratedChip(
                        label: '🌌 Nebula',
                        title: 'Cosmic Nebula',
                        url:
                            'https://images.unsplash.com/photo-1462331940025-496dfbfc7564?auto=format&fit=crop&w=1200&q=80',
                        titleCtrl: titleController,
                        urlCtrl: urlController,
                        onSelect: (t, u) =>
                            setDialogState(() => previewUrl = u),
                      ),
                      _buildCuratedChip(
                        label: '🪐 Saturn',
                        title: 'Saturn Orbit',
                        url:
                            'https://images.unsplash.com/photo-1614728894747-a83421e2b9c9?auto=format&fit=crop&w=1200&q=80',
                        titleCtrl: titleController,
                        urlCtrl: urlController,
                        onSelect: (t, u) =>
                            setDialogState(() => previewUrl = u),
                      ),
                      _buildCuratedChip(
                        label: '🌃 Tokyo Cyber',
                        title: 'Tokyo Cyberpunk',
                        url:
                            'https://images.unsplash.com/photo-1508739773434-c26b3d09e071?auto=format&fit=crop&w=1200&q=80',
                        titleCtrl: titleController,
                        urlCtrl: urlController,
                        onSelect: (t, u) =>
                            setDialogState(() => previewUrl = u),
                      ),
                      _buildCuratedChip(
                        label: '⛰️ Dark Alps',
                        title: 'Minimal Alps',
                        url:
                            'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=1200&q=80',
                        titleCtrl: titleController,
                        urlCtrl: urlController,
                        onSelect: (t, u) =>
                            setDialogState(() => previewUrl = u),
                      ),
                      _buildCuratedChip(
                        label: '🌊 Deep Ocean',
                        title: 'Abyssal Ocean',
                        url:
                            'https://images.unsplash.com/photo-1518837695005-2083093ee35b?auto=format&fit=crop&w=1200&q=80',
                        titleCtrl: titleController,
                        urlCtrl: urlController,
                        onSelect: (t, u) =>
                            setDialogState(() => previewUrl = u),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  final path = urlController.text.trim();
                  if (title.isEmpty || path.isEmpty) {
                    return;
                  }
                  final newWp = WallpaperItem(
                    id: 'wp_${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    subtitle: path.startsWith('http')
                        ? 'Online HD Theme'
                        : 'Custom Wallpaper',
                    path: path,
                    isDefault: false,
                  );
                  await widget.storage.addWallpaper(newWp);
                  if (!mounted) return;
                  setState(() {
                    _wallpapers = widget.storage.getWallpapers();
                    _selectedPath = path;
                  });
                  widget.onWallpaperChanged();
                  if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Save & Add',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteWallpaper(WallpaperItem wp) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded,
                color: Colors.redAccent, size: 22),
            SizedBox(width: 8),
            Text(
              'Remove Wallpaper?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently remove "${wp.title}" from your wallpaper menu?',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove Permanently'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await widget.storage.removeWallpaper(wp.id);
      final remaining = widget.storage.getWallpapers();
      setState(() {
        _wallpapers = remaining;
        _selectedPath = widget.storage.getWallpaperPath();
      });
      widget.onWallpaperChanged();
    }
  }

  void _confirmResetWallpapers() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        title: const Row(
          children: [
            Icon(Icons.restore_rounded, color: Colors.cyanAccent, size: 22),
            SizedBox(width: 8),
            Text(
              'Restore Defaults?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: const Text(
          'This will reset your wallpaper collection back to the original default presets.',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.cyanAccent,
              foregroundColor: Colors.black,
            ),
            child: const Text('Restore Defaults'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await widget.storage.resetWallpapersToDefault();
      setState(() {
        _wallpapers = widget.storage.getWallpapers();
        _selectedPath = widget.storage.getWallpaperPath();
      });
      widget.onWallpaperChanged();
    }
  }

  Widget _buildCuratedChip({
    required String label,
    required String title,
    required String url,
    required TextEditingController titleCtrl,
    required TextEditingController urlCtrl,
    required void Function(String title, String url) onSelect,
  }) {
    return InkWell(
      onTap: () {
        titleCtrl.text = title;
        urlCtrl.text = url;
        onSelect(title, url);
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10.5),
        ),
      ),
    );
  }

  Widget _buildThumbnail(String path) {
    if (path == 'cyber_grid') {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Center(
          child:
              Icon(Icons.grid_4x4_rounded, color: Colors.cyanAccent, size: 28),
        ),
      );
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  color: Colors.cyanAccent, strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFF1E2530),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_rounded,
                    color: Colors.redAccent, size: 24),
                SizedBox(height: 4),
                Text('Image failed to load',
                    style: TextStyle(color: Colors.white54, fontSize: 9)),
              ],
            ),
          ),
        ),
      );
    } else if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFF161B22),
          child: const Center(
            child:
                Icon(Icons.image_not_supported_rounded, color: Colors.white38),
          ),
        ),
      );
    } else {
      try {
        final file = File(path);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: const Color(0xFF161B22),
              child: const Center(
                child: Icon(Icons.image_not_supported_rounded,
                    color: Colors.white38),
              ),
            ),
          );
        }
      } catch (_) {}
      return Container(
        color: const Color(0xFF161B22),
        child: const Center(
          child: Icon(Icons.image_rounded, color: Colors.white38),
        ),
      );
    }
  }

  Widget _buildOpacityPill(String label, double value) {
    final isSelected = (_uiOpacity - value).abs() < 0.08;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _uiOpacity = value);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.cyanAccent.withValues(alpha: 0.25)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? Colors.cyanAccent : Colors.white12,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.cyanAccent : Colors.white70,
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildZoomPercentPill(String label, double percent) {
    final isSelected = (_zoomPercentage - percent).abs() < 5.0;
    return InkWell(
      onTap: () {
        setState(() => _zoomPercentage = percent);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.cyanAccent.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Colors.cyanAccent
                : Colors.white.withValues(alpha: 0.15),
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.cyanAccent : Colors.white70,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0F141C),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      title: const Row(
        children: [
          Icon(Icons.wallpaper_rounded, color: Colors.cyanAccent, size: 24),
          SizedBox(width: 10),
          Text(
            'Secret Profile Wallpaper',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Add and Reset controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Choose Wallpaper:',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  children: [
                    InkWell(
                      onTap: _openAddWallpaperDialog,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.cyanAccent.withValues(alpha: 0.4)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.add_rounded,
                                color: Colors.cyanAccent, size: 14),
                            SizedBox(width: 3),
                            Text(
                              'Add New',
                              style: TextStyle(
                                color: Colors.cyanAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _confirmResetWallpapers,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 4),
                        child: Row(
                          children: [
                            Icon(Icons.restore_rounded,
                                color: Colors.white.withValues(alpha: 0.5),
                                size: 13),
                            const SizedBox(width: 3),
                            Text(
                              'Reset',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Wallpapers Grid + Add Wallpaper Card
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _wallpapers.length + 1,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (context, index) {
                // Last item is "+ Add Wallpaper" card
                if (index == _wallpapers.length) {
                  return InkWell(
                    onTap: _openAddWallpaperDialog,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.cyanAccent.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.cyanAccent.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_photo_alternate_rounded,
                              color: Colors.cyanAccent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Add Wallpaper',
                            style: TextStyle(
                              color: Colors.cyanAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'URL or local file',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final wp = _wallpapers[index];
                final isSelected = _selectedPath == wp.path;

                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedPath = wp.path;
                    });
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? Colors.cyanAccent
                            : Colors.white.withValues(alpha: 0.1),
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color:
                                    Colors.cyanAccent.withValues(alpha: 0.35),
                                blurRadius: 8,
                              )
                            ]
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildThumbnail(wp.path),
                        Container(
                          color: Colors.black.withValues(alpha: 0.38),
                        ),
                        // Top-left: Delete permanently button
                        Positioned(
                          top: 4,
                          left: 4,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _confirmDeleteWallpaper(wp),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.redAccent
                                      .withValues(alpha: 0.85),
                                  width: 1.3,
                                ),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                        // Top-right: Selected checkmark badge
                        if (isSelected)
                          Positioned(
                            top: 5,
                            right: 5,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.cyanAccent,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.cyanAccent
                                        .withValues(alpha: 0.6),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.black,
                                size: 13,
                              ),
                            ),
                          ),
                        // Bottom Title & Subtitle
                        Positioned(
                          bottom: 7,
                          left: 8,
                          right: 8,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                wp.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),
                              if (wp.subtitle.isNotEmpty)
                                Text(
                                  wp.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    fontSize: 9,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // Darkness slider
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Darkness Overlay:',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  '${(_overlayDarkness * 100).toInt()}%',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            Slider(
              value: _overlayDarkness,
              min: 0.1,
              max: 0.9,
              divisions: 16,
              activeColor: Colors.cyanAccent,
              inactiveColor: Colors.white12,
              onChanged: (val) {
                setState(() => _overlayDarkness = val);
              },
            ),

            // Blur slider
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Glassmorphism Blur:',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  '${_blurAmount.toInt()} px',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            Slider(
              value: _blurAmount,
              min: 0.0,
              max: 16.0,
              divisions: 8,
              activeColor: Colors.cyanAccent,
              inactiveColor: Colors.white12,
              onChanged: (val) {
                setState(() => _blurAmount = val);
              },
            ),

            const SizedBox(height: 16),
            const Divider(color: Colors.white12),
            const SizedBox(height: 12),

            // Search Bar & Icons Background Opacity / Transparency
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.opacity_rounded,
                        color: Colors.cyanAccent, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Search Bar & Icons Opacity:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  _uiOpacity <= 0.05
                      ? '0% (Transparent)'
                      : '${(_uiOpacity * 100).toInt()}%',
                  style: TextStyle(
                    color: _uiOpacity <= 0.05
                        ? const Color(0xFF00E676)
                        : Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Quick preset pills
            Row(
              children: [
                _buildOpacityPill('Clear (0%)', 0.0),
                const SizedBox(width: 6),
                _buildOpacityPill('Glass (20%)', 0.20),
                const SizedBox(width: 6),
                _buildOpacityPill('Semi (50%)', 0.50),
                const SizedBox(width: 6),
                _buildOpacityPill('Solid (85%)', 0.85),
              ],
            ),
            const SizedBox(height: 6),

            Slider(
              value: _uiOpacity,
              min: 0.0,
              max: 1.0,
              divisions: 20,
              activeColor: _uiOpacity <= 0.05
                  ? const Color(0xFF00E676)
                  : Colors.cyanAccent,
              inactiveColor: Colors.white12,
              onChanged: (val) {
                setState(() => _uiOpacity = val);
              },
            ),

            const SizedBox(height: 16),
            const Divider(color: Colors.white12),
            const SizedBox(height: 12),

            // Zoom Lens Radius Setting (200px default)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lens_blur_rounded,
                        color: Colors.cyanAccent, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Zoom Lens Radius:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${_zoomRadius.toInt()} px',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Magnification radius for secret wallpaper touch / hover',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5), fontSize: 11),
            ),
            Slider(
              value: _zoomRadius,
              min: 100.0,
              max: 350.0,
              divisions: 25,
              activeColor: Colors.cyanAccent,
              inactiveColor: Colors.white12,
              onChanged: (val) {
                setState(() => _zoomRadius = val);
              },
            ),

            const SizedBox(height: 16),
            const Divider(color: Colors.white12),
            const SizedBox(height: 12),

            // Zoom Magnification Percentage Setting
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.zoom_in_rounded,
                        color: Colors.cyanAccent, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Zoom Magnification:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${_zoomPercentage.toInt()}% (${(_zoomPercentage / 100.0).toStringAsFixed(1)}x)',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Scale factor applied to image inside the circular lens',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5), fontSize: 11),
            ),
            const SizedBox(height: 8),

            // Quick preset pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildZoomPercentPill('150% (1.5x)', 150.0),
                  const SizedBox(width: 6),
                  _buildZoomPercentPill('185% (1.8x)', 185.0),
                  const SizedBox(width: 6),
                  _buildZoomPercentPill('250% (2.5x)', 250.0),
                  const SizedBox(width: 6),
                  _buildZoomPercentPill('300% (3.0x)', 300.0),
                  const SizedBox(width: 6),
                  _buildZoomPercentPill('400% (4.0x)', 400.0),
                ],
              ),
            ),
            const SizedBox(height: 6),

            Slider(
              value: _zoomPercentage,
              min: 120.0,
              max: 400.0,
              divisions: 28,
              activeColor: Colors.cyanAccent,
              inactiveColor: Colors.white12,
              onChanged: (val) {
                setState(() => _zoomPercentage = val);
              },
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Apply Wallpaper',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
