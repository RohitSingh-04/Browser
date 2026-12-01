import 'package:flutter/material.dart';
import '../services/history_service.dart';

class HistoryView extends StatefulWidget {
  final bool isSecretProfile;
  final Function(String url)? onNavigate;

  const HistoryView({
    super.key,
    this.isSecretProfile = false,
    this.onNavigate,
  });

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = {};
  bool _isSelectionMode = false;
  String _filterText = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _deleteSelected() {
    if (_selectedIds.isEmpty) return;
    HistoryService().deleteSelectedHistoryItems(_selectedIds);
    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
  }

  void _confirmClearAll() {
    final isDark = widget.isSecretProfile;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
            const SizedBox(width: 10),
            Text(
              'Clear All History?',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'This will permanently remove all visited sites and search suggestions from the public browser.',
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black87,
            fontSize: 14,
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
              HistoryService().clearAllHistory();
              setState(() {
                _selectedIds.clear();
                _isSelectionMode = false;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final difference = now.difference(dt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1 && now.day == dt.day) {
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } else if (difference.inDays < 2) {
      return 'Yesterday';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isSecretProfile;
    final bgColor = isDark ? const Color(0xFF0D1117) : const Color(0xFFF8F9FA);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subColor = isDark ? Colors.white54 : const Color(0xFF64748B);
    final accentColor = isDark ? Colors.cyanAccent : const Color(0xFF2563EB);

    return ListenableBuilder(
      listenable: HistoryService(),
      builder: (context, _) {
        final allItems = HistoryService().historyItems;
        final filteredItems = _filterText.isEmpty
            ? allItems
            : allItems
                .where((item) =>
                    item.title.toLowerCase().contains(_filterText.toLowerCase()) ||
                    item.url.toLowerCase().contains(_filterText.toLowerCase()))
                .toList();

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: isDark ? const Color(0xFF161B22) : Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            title: _isSelectionMode
                ? Text(
                    '${_selectedIds.length} Selected',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : Text(
                    'Browsing History',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            actions: [
              if (_isSelectionMode) ...[
                IconButton(
                  icon: const Icon(Icons.select_all_rounded),
                  tooltip: 'Select All',
                  onPressed: () {
                    setState(() {
                      if (_selectedIds.length == filteredItems.length) {
                        _selectedIds.clear();
                        _isSelectionMode = false;
                      } else {
                        _selectedIds.addAll(filteredItems.map((e) => e.id));
                      }
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_rounded, color: Colors.redAccent),
                  tooltip: 'Delete Selected',
                  onPressed: _deleteSelected,
                ),
              ] else ...[
                if (allItems.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                    tooltip: 'Clear All History',
                    onPressed: _confirmClearAll,
                  ),
              ],
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFEDF2F7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(color: textColor, fontSize: 14),
                    onChanged: (val) {
                      setState(() {
                        _filterText = val.trim();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search history...',
                      hintStyle: TextStyle(color: subColor, fontSize: 13),
                      prefixIcon: Icon(Icons.search_rounded, color: subColor, size: 20),
                      suffixIcon: _filterText.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              color: subColor,
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _filterText = '';
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
            ),
          ),
          body: filteredItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 64,
                        color: subColor.withOpacity(0.4),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _filterText.isEmpty ? 'No browsing history yet' : 'No matching results',
                        style: TextStyle(
                          color: subColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (widget.isSecretProfile) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Note: Private browsing never records history',
                          style: TextStyle(
                            color: Colors.cyanAccent.withOpacity(0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filteredItems.length,
                  separatorBuilder: (_, index) => Divider(
                    height: 1,
                    color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade200,
                  ),
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    final isSelected = _selectedIds.contains(item.id);

                    return InkWell(
                      onTap: () {
                        if (_isSelectionMode) {
                          _toggleSelection(item.id);
                        } else {
                          if (widget.onNavigate != null) {
                            Navigator.pop(context);
                            widget.onNavigate!(item.url);
                          } else {
                            Navigator.pop(context, item.url);
                          }
                        }
                      },
                      onLongPress: () {
                        setState(() {
                          _isSelectionMode = true;
                          _toggleSelection(item.id);
                        });
                      },
                      child: Container(
                        color: isSelected
                            ? accentColor.withOpacity(0.12)
                            : Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            if (_isSelectionMode)
                              Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: isSelected ? accentColor : subColor,
                                  size: 22,
                                ),
                              )
                            else
                              Container(
                                width: 38,
                                height: 38,
                                margin: const EdgeInsets.only(right: 12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withOpacity(0.06)
                                      : const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.language_rounded,
                                  size: 20,
                                  color: accentColor,
                                ),
                              ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.url,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: subColor,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _formatTimestamp(item.timestamp),
                                  style: TextStyle(
                                    color: subColor,
                                    fontSize: 11,
                                  ),
                                ),
                                if (!_isSelectionMode)
                                  InkWell(
                                    onTap: () {
                                      HistoryService().deleteHistoryItem(item.id);
                                    },
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: subColor,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
