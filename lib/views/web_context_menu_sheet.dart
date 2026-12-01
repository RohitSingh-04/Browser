import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/tab_group.dart';

class WebContextMenuData {
  final String? linkUrl;
  final String? linkText;
  final String? imageUrl;
  final String? mediaUrl;
  final String? mediaType;

  WebContextMenuData({
    this.linkUrl,
    this.linkText,
    this.imageUrl,
    this.mediaUrl,
    this.mediaType,
  });

  bool get hasContent =>
      (linkUrl != null && linkUrl!.isNotEmpty) ||
      (imageUrl != null && imageUrl!.isNotEmpty) ||
      (mediaUrl != null && mediaUrl!.isNotEmpty);

  factory WebContextMenuData.fromJson(Map<String, dynamic> json) {
    return WebContextMenuData(
      linkUrl: json['linkUrl'] as String?,
      linkText: json['linkText'] as String?,
      imageUrl: json['imageUrl'] as String?,
      mediaUrl: json['mediaUrl'] as String?,
      mediaType: json['mediaType'] as String?,
    );
  }
}

class WebContextMenuSheet extends StatelessWidget {
  final WebContextMenuData data;
  final bool isSecretProfile;
  final List<TabGroup> groups;
  final Function(String url, {String? groupId}) onOpenInNewTab;
  final Function(String url) onDownload;
  final Function(String name, int color) onCreateGroup;

  const WebContextMenuSheet({
    super.key,
    required this.data,
    required this.isSecretProfile,
    required this.groups,
    required this.onOpenInNewTab,
    required this.onDownload,
    required this.onCreateGroup,
  });

  void _showGroupPicker(BuildContext context, String targetUrl) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = isSecretProfile;
        final bg = isDark ? const Color(0xFF161B22) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Open in Tab Group',
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (groups.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No groups yet. Create one below to organize your tabs.',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                ),
              ...groups.map((group) => ListTile(
                    leading: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: group.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(
                      group.name,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context);
                      onOpenInNewTab(targetUrl, groupId: group.id);
                    },
                  )),
              ListTile(
                leading: const Icon(Icons.add_circle_outline, color: Colors.blueAccent),
                title: const Text(
                  'Create New Group',
                  style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showNewGroupAndOpen(context, targetUrl);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNewGroupAndOpen(BuildContext context, String targetUrl) {
    final nameCtrl = TextEditingController(text: 'Group ${groups.length + 1}');
    int chosenColor = TabGroup.presetColors.first;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = isSecretProfile;
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              'New Tab Group',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Group Name',
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: TabGroup.presetColors.map((colorVal) {
                    final isSel = chosenColor == colorVal;
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          chosenColor = colorVal;
                        });
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(colorVal),
                          shape: BoxShape.circle,
                          border: isSel
                              ? Border.all(color: isDark ? Colors.white : Colors.black, width: 2.5)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  if (name.isNotEmpty) {
                    onCreateGroup(name, chosenColor);
                    Navigator.pop(dialogCtx);
                    Navigator.pop(context);
                    // Open in the newly created group
                    final newGroupId = 'group_${DateTime.now().millisecondsSinceEpoch}';
                    onOpenInNewTab(targetUrl, groupId: newGroupId);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Color(chosenColor)),
                child: const Text('Create & Open'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isSecretProfile;
    final bg = isDark ? const Color(0xFF161B22) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = isDark ? Colors.white54 : const Color(0xFF64748B);
    final accentColor = isDark ? Colors.cyanAccent : const Color(0xFF2563EB);

    final hasLink = data.linkUrl != null && data.linkUrl!.isNotEmpty;
    final hasImage = data.imageUrl != null && data.imageUrl!.isNotEmpty;
    final hasMedia = data.mediaUrl != null && data.mediaUrl!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Title / Header Preview
              if (hasImage) ...[
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        data.imageUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 48,
                          height: 48,
                          color: isDark ? Colors.white10 : Colors.grey.shade200,
                          child: Icon(Icons.image_outlined, color: subColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Image Options',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            data.imageUrl!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: subColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ] else if (hasMedia) ...[
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        data.mediaType == 'audio'
                            ? Icons.audiotrack_rounded
                            : Icons.video_file_rounded,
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
                            data.mediaType == 'audio' ? 'Audio Media' : 'Video Media',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            data.mediaUrl!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: subColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ] else if (hasLink) ...[
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.link_rounded, color: accentColor, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (data.linkText != null && data.linkText!.isNotEmpty)
                            Text(
                              data.linkText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          Text(
                            data.linkUrl!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: subColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              const Divider(),

              // Image options
              if (hasImage) ...[
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: Text('Open image in new tab', style: TextStyle(color: textColor)),
                  onTap: () {
                    Navigator.pop(context);
                    onOpenInNewTab(data.imageUrl!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.create_new_folder_outlined),
                  title: Text('Open image in new tab in group', style: TextStyle(color: textColor)),
                  onTap: () => _showGroupPicker(context, data.imageUrl!),
                ),
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: Text('Download image', style: TextStyle(color: textColor)),
                  onTap: () {
                    Navigator.pop(context);
                    onDownload(data.imageUrl!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text('Copy image URL', style: TextStyle(color: textColor)),
                  onTap: () => _copyToClipboard(context, data.imageUrl!),
                ),
                if (hasLink) const Divider(),
              ],

              // Media options
              if (hasMedia) ...[
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: Text('Open media in new tab', style: TextStyle(color: textColor)),
                  onTap: () {
                    Navigator.pop(context);
                    onOpenInNewTab(data.mediaUrl!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.create_new_folder_outlined),
                  title: Text('Open media in new tab in group', style: TextStyle(color: textColor)),
                  onTap: () => _showGroupPicker(context, data.mediaUrl!),
                ),
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: Text('Download media', style: TextStyle(color: textColor)),
                  onTap: () {
                    Navigator.pop(context);
                    onDownload(data.mediaUrl!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text('Copy media URL', style: TextStyle(color: textColor)),
                  onTap: () => _copyToClipboard(context, data.mediaUrl!),
                ),
                if (hasLink) const Divider(),
              ],

              // Link options
              if (hasLink) ...[
                ListTile(
                  leading: const Icon(Icons.tab_rounded),
                  title: Text('Open in new tab', style: TextStyle(color: textColor)),
                  onTap: () {
                    Navigator.pop(context);
                    onOpenInNewTab(data.linkUrl!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.snippet_folder_rounded),
                  title: Text('Open in new tab in group', style: TextStyle(color: textColor)),
                  onTap: () => _showGroupPicker(context, data.linkUrl!),
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text('Copy URL', style: TextStyle(color: textColor)),
                  onTap: () => _copyToClipboard(context, data.linkUrl!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
