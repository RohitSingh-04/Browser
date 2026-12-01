import 'package:flutter/material.dart';
import '../models/browser_tab.dart';
import '../models/tab_group.dart';

class TabSwitcherSheet extends StatefulWidget {
  final List<BrowserTab> tabs;
  final List<TabGroup> groups;
  final int activeIndex;
  final Function(int) onSelectTab;
  final Function(int) onCloseTab;
  final VoidCallback onNewTab;
  final Function(String? groupId) onNewTabInGroup;
  final Function(String name, int color) onCreateGroup;
  final Function(String groupId, String newName, int newColor) onEditGroup;
  final Function(String groupId) onDeleteGroup;
  final Function(int tabIndex, String? targetGroupId) onMoveTabToGroup;
  final VoidCallback onCloseAll;
  final bool isSecretProfile;

  const TabSwitcherSheet({
    super.key,
    required this.tabs,
    required this.groups,
    required this.activeIndex,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onNewTab,
    required this.onNewTabInGroup,
    required this.onCreateGroup,
    required this.onEditGroup,
    required this.onDeleteGroup,
    required this.onMoveTabToGroup,
    required this.onCloseAll,
    required this.isSecretProfile,
  });

  @override
  State<TabSwitcherSheet> createState() => _TabSwitcherSheetState();
}

class _TabSwitcherSheetState extends State<TabSwitcherSheet> {
  void _showCreateGroupDialog() {
    final nameController = TextEditingController(text: 'Group ${widget.groups.length + 1}');
    int selectedColor = TabGroup.presetColors.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = widget.isSecretProfile;
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  Icons.folder_open_rounded,
                  color: Color(selectedColor),
                ),
                const SizedBox(width: 10),
                Text(
                  'New Tab Group',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Group Name',
                    labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                    filled: true,
                    fillColor: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Group Color',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: TabGroup.presetColors.map((colorVal) {
                    final isSel = selectedColor == colorVal;
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          selectedColor = colorVal;
                        });
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(colorVal),
                          shape: BoxShape.circle,
                          border: isSel
                              ? Border.all(color: isDark ? Colors.white : Colors.black, width: 3)
                              : null,
                        ),
                        child: isSel
                            ? const Icon(Icons.check, size: 16, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  if (name.isNotEmpty) {
                    widget.onCreateGroup(name, selectedColor);
                  }
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(selectedColor),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showMoveTabDialog(int tabIndex) {
    final tab = widget.tabs[tabIndex];
    final isDark = widget.isSecretProfile;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Move Tab to Group',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tab.groupId != null)
              ListTile(
                leading: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                title: Text('Remove from Group', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onMoveTabToGroup(tabIndex, null);
                },
              ),
            ...widget.groups.map((group) {
              final isCurrent = tab.groupId == group.id;
              return ListTile(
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
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                trailing: isCurrent ? const Icon(Icons.check, size: 18, color: Colors.green) : null,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onMoveTabToGroup(tabIndex, group.id);
                },
              );
            }),
            ListTile(
              leading: const Icon(Icons.add, color: Colors.blueAccent),
              title: const Text('Create New Group', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(ctx);
                _showCreateGroupDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteAll() {
    final isDark = widget.isSecretProfile;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            const SizedBox(width: 8),
            Text(
              'Delete All Tabs & Groups?',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ],
        ),
        content: Text(
          isDark
              ? 'This will immediately close all open tabs and groups in the Secret Vault and clear active session memory.'
              : 'This will close all open tabs and tab groups in the normal browser.',
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black87,
            fontSize: 13,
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
              widget.onCloseAll();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }

  Widget _buildTabCard({
    required BrowserTab tab,
    required int index,
    required bool isActive,
    required Color cardColor,
    required Color textColor,
    required Color accentColor,
  }) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        widget.onSelectTab(index);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? accentColor : Colors.grey.withOpacity(0.2),
            width: isActive ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  tab.isSecret ? Icons.vpn_lock_rounded : Icons.public_rounded,
                  size: 15,
                  color: tab.isSecret ? Colors.cyanAccent : Colors.blueAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tab.isHome
                        ? (tab.isSecret ? 'Vault Home' : 'Start Page')
                        : tab.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                // Tab Actions Menu
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    size: 16,
                    color: widget.isSecretProfile ? Colors.white54 : Colors.black45,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  onSelected: (val) {
                    if (val == 'close') {
                      widget.onCloseTab(index);
                    } else if (val == 'move') {
                      _showMoveTabDialog(index);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'move',
                      child: Row(
                        children: [
                          const Icon(Icons.folder_shared_rounded, size: 16),
                          const SizedBox(width: 8),
                          Text(tab.groupId != null ? 'Change Group' : 'Add to Group'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'close',
                      child: Row(
                        children: [
                          Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
                          SizedBox(width: 8),
                          Text('Close Tab', style: TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Text(
              tab.isHome ? 'home://' : tab.url,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: widget.isSecretProfile ? Colors.white38 : Colors.black45,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (tab.groupId != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Color(tab.groupColorValue ?? 0xFF2196F3).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      tab.groupName ?? 'Group',
                      style: TextStyle(
                        color: Color(tab.groupColorValue ?? 0xFF2196F3),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: (tab.isSecret ? Colors.cyanAccent : Colors.blue).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      tab.isSecret ? 'SECRET' : 'PUBLIC',
                      style: TextStyle(
                        color: tab.isSecret ? Colors.cyanAccent : Colors.blue,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                InkWell(
                  onTap: () => widget.onCloseTab(index),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.all(2.0),
                    child: Icon(
                      Icons.close,
                      size: 14,
                      color: widget.isSecretProfile ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isSecretProfile;
    final bgColor = isDark ? const Color(0xFF0F141C) : const Color(0xFFF1F3F5);
    final cardColor = isDark ? const Color(0xFF161B22) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final accentColor = isDark ? Colors.cyanAccent : Colors.blueAccent;

    // Partition tabs into groups and ungrouped
    final Map<String, List<int>> groupTabIndices = {};
    for (final g in widget.groups) {
      groupTabIndices[g.id] = [];
    }
    final List<int> ungroupedIndices = [];

    for (int i = 0; i < widget.tabs.length; i++) {
      final tab = widget.tabs[i];
      if (tab.groupId != null && groupTabIndices.containsKey(tab.groupId)) {
        groupTabIndices[tab.groupId]!.add(i);
      } else {
        ungroupedIndices.add(i);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isDark ? Icons.vpn_lock_rounded : Icons.public_rounded,
                    color: accentColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${isDark ? "Vault" : "Browser"} Tabs (${widget.tabs.length})',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  // New Group Button
                  IconButton(
                    icon: const Icon(Icons.create_new_folder_outlined, size: 20),
                    color: accentColor,
                    tooltip: 'New Group',
                    onPressed: _showCreateGroupDialog,
                  ),
                  // New Tab Button
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onNewTab();
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('New', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Close All / Delete All Button
                  IconButton(
                    icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent, size: 22),
                    tooltip: 'Delete All Tabs & Groups',
                    onPressed: _confirmDeleteAll,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Scrollable Groups and Tabs Content
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Groups
                  ...widget.groups.map((group) {
                    final indices = groupTabIndices[group.id] ?? [];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: group.color.withOpacity(isDark ? 0.08 : 0.04),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: group.color.withOpacity(0.3),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Group Header Bar
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: group.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${group.name} (${indices.length})',
                                    style: TextStyle(
                                      color: textColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  color: group.color,
                                  tooltip: 'Add tab to this group',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    widget.onNewTabInGroup(group.id);
                                  },
                                ),
                                PopupMenuButton<String>(
                                  icon: Icon(Icons.more_vert_rounded, size: 18, color: textColor.withOpacity(0.7)),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                  onSelected: (val) {
                                    if (val == 'delete') {
                                      widget.onDeleteGroup(group.id);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                                          SizedBox(width: 8),
                                          Text('Delete Group', style: TextStyle(color: Colors.redAccent)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Group Tabs Grid
                          if (indices.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                              child: GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: indices.length,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 1.15,
                                ),
                                itemBuilder: (context, i) {
                                  final tabIndex = indices[i];
                                  final tab = widget.tabs[tabIndex];
                                  final isActive = tabIndex == widget.activeIndex;
                                  return _buildTabCard(
                                    tab: tab,
                                    index: tabIndex,
                                    isActive: isActive,
                                    cardColor: cardColor,
                                    textColor: textColor,
                                    accentColor: group.color,
                                  );
                                },
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.only(left: 14, bottom: 10),
                              child: Text(
                                'No tabs in this group',
                                style: TextStyle(
                                  color: textColor.withOpacity(0.4),
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),

                  // Ungrouped Tabs Section
                  if (ungroupedIndices.isNotEmpty) ...[
                    if (widget.groups.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, top: 4),
                        child: Text(
                          'Ungrouped Tabs',
                          style: TextStyle(
                            color: textColor.withOpacity(0.7),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: ungroupedIndices.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.15,
                      ),
                      itemBuilder: (context, i) {
                        final tabIndex = ungroupedIndices[i];
                        final tab = widget.tabs[tabIndex];
                        final isActive = tabIndex == widget.activeIndex;
                        return _buildTabCard(
                          tab: tab,
                          index: tabIndex,
                          isActive: isActive,
                          cardColor: cardColor,
                          textColor: textColor,
                          accentColor: accentColor,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
