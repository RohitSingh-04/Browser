import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/download_item.dart';
import '../services/download_service.dart';
import '../services/stealth_storage_service.dart';
import 'download_settings_dialog.dart';
import 'modern_browser_dialogs.dart';

class DownloadsView extends StatefulWidget {
  final StealthStorageService storage;
  final bool isSecretProfile;

  const DownloadsView({
    super.key,
    required this.storage,
    this.isSecretProfile = false,
  });

  @override
  State<DownloadsView> createState() => _DownloadsViewState();
}

class _DownloadsViewState extends State<DownloadsView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DownloadService _downloadService = DownloadService();
  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _downloadService.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    _downloadService.removeListener(_onServiceUpdate);
    _tabController.dispose();
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _openFile(DownloadItem item) async {
    final file = File(item.savePath);
    if (!file.existsSync()) {
      ModernBrowserDialogs.showNoticeDialog(
        context,
        title: 'File Not Found',
        message: '${item.fileName} is no longer at:\n${item.savePath}',
        isError: true,
        isSecret: widget.isSecretProfile,
      );
      return;
    }

    try {
      await _platformChannel.invokeMethod('openFile', {
        'path': item.savePath,
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      if (e.code == 'INSTALL_PERMISSION_REQUIRED') {
        final isDark = widget.isSecretProfile;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Install Permission Required',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'Android requires allowing "Install unknown apps" for this browser before installing APK packages.',
              style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 13.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await _platformChannel.invokeMethod('requestInstallPackagesPermission');
                  } catch (_) {}
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? Colors.cyanAccent : const Color(0xFF2563EB),
                  foregroundColor: isDark ? Colors.black : Colors.white,
                ),
                child: const Text('Allow in Settings', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      } else {
        ModernBrowserDialogs.showNoticeDialog(
          context,
          title: 'Saved File',
          message: 'Saved to: ${item.savePath}\n${e.message ?? "No default app found for this file type."}',
          isSecret: widget.isSecretProfile,
        );
      }
    }
  }

  void _showAddDownloadDialog() {
    final urlController = TextEditingController();
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        title: const Row(
          children: [
            Icon(Icons.add_link_rounded, color: Colors.cyanAccent, size: 22),
            SizedBox(width: 8),
            Text(
              'New Download',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('File URL:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                InkWell(
                  onTap: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null && data!.text!.trim().isNotEmpty) {
                      urlController.text = data.text!.trim();
                    }
                  },
                  child: const Row(
                    children: [
                      Icon(Icons.paste_rounded, color: Colors.cyanAccent, size: 13),
                      SizedBox(width: 3),
                      Text(
                        'Paste',
                        style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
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
              decoration: InputDecoration(
                hintText: 'https://example.com/file.zip',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Custom File Name (Optional):', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'my_file.zip',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              final url = urlController.text.trim();
              if (url.isNotEmpty) {
                final customName = nameController.text.trim().isNotEmpty
                    ? nameController.text.trim()
                    : null;
                _downloadService.startDownload(url, customFileName: customName);
                Navigator.of(ctx).pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.cyanAccent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Download', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openSettings() {
    showDialog(
      context: context,
      builder: (ctx) => DownloadSettingsDialog(
        storage: widget.storage,
        onSettingsChanged: () {
          setState(() {});
        },
      ),
    );
  }

  IconData _getFileIcon(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.apk')) return Icons.android_rounded;
    if (lower.endsWith('.mp4') || lower.endsWith('.mkv') || lower.endsWith('.avi') || lower.endsWith('.mov')) {
      return Icons.movie_rounded;
    }
    if (lower.endsWith('.mp3') || lower.endsWith('.wav') || lower.endsWith('.m4a') || lower.endsWith('.flac')) {
      return Icons.music_note_rounded;
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp') || lower.endsWith('.gif')) {
      return Icons.image_rounded;
    }
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf_rounded;
    if (lower.endsWith('.doc') || lower.endsWith('.docx') || lower.endsWith('.txt')) {
      return Icons.description_rounded;
    }
    if (lower.endsWith('.zip') || lower.endsWith('.rar') || lower.endsWith('.7z') || lower.endsWith('.tar') || lower.endsWith('.gz')) {
      return Icons.archive_rounded;
    }
    return Icons.insert_drive_file_rounded;
  }

  Color _getFileColor(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.apk')) return const Color(0xFF00E676);
    if (lower.endsWith('.mp4') || lower.endsWith('.mkv') || lower.endsWith('.mov')) {
      return Colors.purpleAccent;
    }
    if (lower.endsWith('.mp3') || lower.endsWith('.wav')) return Colors.amberAccent;
    if (lower.endsWith('.pdf')) return Colors.redAccent;
    if (lower.endsWith('.zip') || lower.endsWith('.rar')) return Colors.orangeAccent;
    return Colors.cyanAccent;
  }

  @override
  Widget build(BuildContext context) {
    final allItems = _downloadService.items;
    final downloadingItems = allItems.where((i) => i.isDownloading || i.isPaused).toList();
    final completedItems = allItems.where((i) => i.isDone).toList();

    final activeColor = widget.isSecretProfile ? Colors.cyanAccent : const Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Icon(Icons.download_rounded, color: activeColor, size: 22),
            const SizedBox(width: 8),
            const Text(
              'Downloads',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            if (_downloadService.activeDownloadsCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: activeColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '${_downloadService.activeDownloadsCount}',
                  style: TextStyle(color: activeColor, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: Colors.white70),
            tooltip: 'Download from URL',
            onPressed: _showAddDownloadDialog,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white70),
            tooltip: 'Download Settings',
            onPressed: _openSettings,
          ),
          if (completedItems.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
              color: const Color(0xFF161B22),
              onSelected: (val) {
                if (val == 'clear_completed') {
                  _downloadService.clearCompleted(deleteFiles: false);
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: 'clear_completed',
                  child: Row(
                    children: [
                      Icon(Icons.clear_all_rounded, color: Colors.white70, size: 18),
                      SizedBox(width: 8),
                      Text('Clear Completed List', style: TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: activeColor,
          labelColor: activeColor,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          tabs: [
            Tab(text: 'All (${allItems.length})'),
            Tab(text: 'Downloading (${downloadingItems.length})'),
            Tab(text: 'Completed (${completedItems.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDownloadsList(allItems),
          _buildDownloadsList(downloadingItems),
          _buildDownloadsList(completedItems),
        ],
      ),
    );
  }

  Widget _buildDownloadsList(List<DownloadItem> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_download_outlined, color: Colors.white24, size: 48),
            ),
            const SizedBox(height: 14),
            const Text(
              'No Downloads',
              style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Active and finished file downloads will appear here',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 12),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _showAddDownloadDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Download from URL'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: list.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = list[index];
        return _buildDownloadCard(item);
      },
    );
  }

  Widget _buildDownloadCard(DownloadItem item) {
    final fileColor = _getFileColor(item.fileName);
    final fileIcon = _getFileIcon(item.fileName);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isDownloading
              ? fileColor.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.08),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // File Type Emblem
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: fileColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: fileColor.withValues(alpha: 0.3)),
                ),
                child: Icon(fileIcon, color: fileColor, size: 22),
              ),
              const SizedBox(width: 12),

              // File Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (item.isDownloading) ...[
                          Expanded(
                            child: Text(
                              '${item.formattedReceivedSize} / ${item.formattedTotalSize}'
                              '${item.speed != null ? ' • ${item.speed}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ] else if (item.isPaused) ...[
                          Expanded(
                            child: Text(
                              'Paused • ${item.formattedReceivedSize} / ${item.formattedTotalSize}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ] else if (item.isDone) ...[
                          Expanded(
                            child: Text(
                              'Completed • ${item.formattedReceivedSize}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF00E676),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ] else if (item.hasFailed) ...[
                          Expanded(
                            child: Text(
                              'Failed: ${item.errorMessage ?? "Network error"}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Action Buttons
              if (item.isDownloading) ...[
                // PAUSE BUTTON
                IconButton(
                  icon: const Icon(Icons.pause_rounded, color: Colors.amberAccent, size: 22),
                  tooltip: 'Pause',
                  onPressed: () => _downloadService.pauseDownload(item.id),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 20),
                  tooltip: 'Cancel',
                  onPressed: () => _downloadService.cancelDownload(item.id),
                ),
              ] else if (item.isPaused) ...[
                // RESUME BUTTON
                IconButton(
                  icon: const Icon(Icons.play_arrow_rounded, color: Color(0xFF00E676), size: 24),
                  tooltip: 'Resume',
                  onPressed: () => _downloadService.resumeDownload(item.id),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20),
                  tooltip: 'Cancel',
                  onPressed: () => _downloadService.cancelDownload(item.id),
                ),
              ] else if (item.isDone) ...[
                IconButton(
                  icon: const Icon(Icons.open_in_new_rounded, color: Colors.cyanAccent, size: 20),
                  tooltip: 'Open File',
                  onPressed: () => _openFile(item),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20),
                  tooltip: 'Delete',
                  onPressed: () => _downloadService.deleteItem(item.id, deleteFile: true),
                ),
              ] else if (item.hasFailed || item.isCanceled) ...[
                IconButton(
                  icon: const Icon(Icons.replay_rounded, color: Colors.cyanAccent, size: 20),
                  tooltip: 'Retry',
                  onPressed: () => _downloadService.resumeDownload(item.id),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20),
                  tooltip: 'Remove',
                  onPressed: () => _downloadService.deleteItem(item.id, deleteFile: false),
                ),
              ],
            ],
          ),

          // Progress Bar for Active / Paused Downloads
          if (item.isDownloading || item.isPaused) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: item.totalBytes > 0 ? item.progress : null,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(
                  item.isPaused ? Colors.amberAccent : fileColor,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.totalBytes > 0
                      ? '${(item.progress * 100).toInt()}%'
                      : 'Downloading...',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    File(item.savePath).parent.path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 9.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
