import 'package:flutter/material.dart';
import '../services/history_service.dart';

class OmniboxSuggestionsOverlay extends StatelessWidget {
  final String query;
  final bool isSecretProfile;
  final Function(String urlOrQuery, bool isDirectUrl) onSelectSuggestion;
  final Function(String text) onFillIn;

  const OmniboxSuggestionsOverlay({
    super.key,
    required this.query,
    required this.isSecretProfile,
    required this.onSelectSuggestion,
    required this.onFillIn,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: HistoryService(),
      builder: (context, _) {
        final suggestions = HistoryService().getSuggestions(query);
        if (suggestions.isEmpty) return const SizedBox.shrink();

        final isDark = isSecretProfile;
        final bg = isDark ? const Color(0xFF161B22) : Colors.white;
        final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
        final subColor = isDark ? Colors.white54 : const Color(0xFF64748B);
        final accentColor = isDark ? Colors.cyanAccent : const Color(0xFF2563EB);

        return Material(
          elevation: 8,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
          color: bg,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border.all(
                color: isDark ? Colors.cyanAccent.withOpacity(0.2) : Colors.grey.shade300,
              ),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: suggestions.length,
              separatorBuilder: (_, index) => Divider(
                height: 1,
                color: isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade200,
              ),
              itemBuilder: (context, index) {
                final item = suggestions[index];
                return InkWell(
                  onTap: () {
                    if (item.isSearchQuery) {
                      onSelectSuggestion(item.text, false);
                    } else {
                      onSelectSuggestion(item.url ?? item.text, true);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          item.isSearchQuery ? Icons.search_rounded : Icons.public_rounded,
                          size: 18,
                          color: item.isSearchQuery ? subColor : accentColor,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14,
                                  fontWeight: item.isSearchQuery ? FontWeight.normal : FontWeight.w600,
                                ),
                              ),
                              if (item.subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: subColor,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (item.isSearchQuery)
                          IconButton(
                            icon: Icon(
                              Icons.north_west_rounded,
                              size: 16,
                              color: subColor,
                            ),
                            tooltip: 'Insert into search',
                            onPressed: () => onFillIn(item.text),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
