import 'package:flutter/material.dart';
import '../models/browser_tab.dart';

class TabSwitcherSheet extends StatelessWidget {
  final List<BrowserTab> tabs;
  final int activeIndex;
  final Function(int) onSelectTab;
  final Function(int) onCloseTab;
  final VoidCallback onNewTab;
  final VoidCallback onCloseAll;
  final bool isSecretProfile;

  const TabSwitcherSheet({
    super.key,
    required this.tabs,
    required this.activeIndex,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onNewTab,
    required this.onCloseAll,
    required this.isSecretProfile,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isSecretProfile
        ? const Color(0xFF0F141C)
        : const Color(0xFFF1F3F5);
    final cardColor = isSecretProfile
        ? const Color(0xFF161B22)
        : Colors.white;
    final textColor = isSecretProfile ? Colors.white : Colors.black87;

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
          const SizedBox(height: 14),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Open Tabs (${tabs.length})',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onCloseAll();
                    },
                    icon: const Icon(Icons.clear_all_rounded,
                        color: Colors.redAccent, size: 18),
                    label: const Text(
                      'Close All',
                      style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onNewTab();
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New Tab',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSecretProfile
                          ? Colors.cyanAccent
                          : Colors.blueAccent,
                      foregroundColor:
                          isSecretProfile ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Grid of tabs
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: tabs.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
              ),
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final isActive = index == activeIndex;

                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(index);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isActive
                            ? (isSecretProfile
                                ? Colors.cyanAccent
                                : Colors.blueAccent)
                            : Colors.grey.withOpacity(0.2),
                        width: isActive ? 2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tab top row: icon & close
                        Row(
                          children: [
                            Icon(
                              tab.isSecret
                                  ? Icons.vpn_lock_rounded
                                  : Icons.public_rounded,
                              size: 16,
                              color: tab.isSecret
                                  ? Colors.cyanAccent
                                  : Colors.blueAccent,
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
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (tabs.length > 1)
                              InkWell(
                                onTap: () {
                                  onCloseTab(index);
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(Icons.close,
                                      size: 16,
                                      color: isSecretProfile
                                          ? Colors.white54
                                          : Colors.black45),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        // Tab URL snippet
                        Text(
                          tab.isHome ? 'home://' : tab.url,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSecretProfile
                                ? Colors.white38
                                : Colors.black45,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: tab.isSecret
                                ? Colors.cyanAccent.withOpacity(0.15)
                                : Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tab.isSecret ? 'SECRET' : 'DECOY',
                            style: TextStyle(
                              color: tab.isSecret
                                  ? Colors.cyanAccent
                                  : Colors.blue,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
