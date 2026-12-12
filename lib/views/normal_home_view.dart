import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'omnibox_suggestions_overlay.dart';

class NormalHomeView extends StatefulWidget {
  final Function(String) onSearchOrNavigate;
  final VoidCallback? onOpenDefaultBrowser;

  const NormalHomeView({
    super.key,
    required this.onSearchOrNavigate,
    this.onOpenDefaultBrowser,
  });

  @override
  State<NormalHomeView> createState() => _NormalHomeViewState();
}

class _NormalHomeViewState extends State<NormalHomeView>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');
  bool _isNetworkActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(_onSearchChanged);
    _checkNetwork();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.removeListener(_onSearchChanged);
    _searchFocusNode.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkNetwork();
    }
  }

  Future<void> _checkNetwork() async {
    try {
      final dynamic raw =
          await _platformChannel.invokeMethod('checkPermissionStatus');
      final status = raw is Map ? raw : null;
      if (mounted) {
        setState(() {
          _isNetworkActive = status?['networkActive'] as bool? ?? true;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final standardTiles = [
      {'name': 'Wikipedia', 'url': 'https://wikipedia.org', 'icon': Icons.menu_book_rounded, 'color': Colors.blueGrey},
      {'name': 'Weather', 'url': 'https://weather.com', 'icon': Icons.wb_sunny_rounded, 'color': Colors.orange},
      {'name': 'News', 'url': 'https://news.google.com', 'icon': Icons.newspaper_rounded, 'color': Colors.indigo},
      {'name': 'Dictionary', 'url': 'https://merriam-webster.com', 'icon': Icons.spellcheck_rounded, 'color': Colors.teal},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!_isNetworkActive) ...[
                InkWell(
                  onTap: () {
                    _platformChannel.invokeMethod('openNetworkSettings');
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3CD),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFFEEBA)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.wifi_off_rounded, color: Color(0xFF856404), size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Network Access is Turned Off',
                                style: TextStyle(
                                  color: Color(0xFF856404),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Tap to enable Wi-Fi & Mobile data in settings',
                                style: TextStyle(
                                  color: Color(0xFF856404),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF856404), size: 14),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              // Decoy Logo
              Hero(
                tag: 'app_emblem',
                child: Container(
                  width: 72,
                  height: 72,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2979FF), Color(0xFF1565C0)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withValues(alpha: 0.25),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                  child: const Icon(
                    Icons.public_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
                    const Text(
                      'Search',
                      style: TextStyle(
                        color: Color(0xFF1E293B),
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Web search & private browsing',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Normal Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        cursorColor: const Color(0xFF2563EB),
                        onSubmitted: (query) {
                          _searchFocusNode.unfocus();
                          final trimmed = query.trim();
                          _searchController.clear();
                          if (trimmed.isNotEmpty) {
                            widget.onSearchOrNavigate(trimmed);
                          }
                        },
                        decoration: InputDecoration(
                          hintText: 'Search the web or type a URL',
                          hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                          prefixIcon: const Icon(Icons.search_rounded, color: Colors.blueAccent),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                      ),
                    ),
                    if (_searchFocusNode.hasFocus && _searchController.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      OmniboxSuggestionsOverlay(
                        query: _searchController.text,
                        isSecretProfile: false,
                        onSelectSuggestion: (urlOrQuery, isDirectUrl) {
                          _searchFocusNode.unfocus();
                          widget.onSearchOrNavigate(urlOrQuery);
                        },
                        onFillIn: (text) {
                          _searchController.text = text;
                          _searchController.selection = TextSelection.fromPosition(
                            TextPosition(offset: text.length),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 36),

                    // Standard Tiles Section
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Favorites',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: standardTiles.length,
                      itemBuilder: (context, index) {
                        final tile = standardTiles[index];
                        final tileColor = tile['color'] as Color;
                        return InkWell(
                          onTap: () => widget.onSearchOrNavigate(tile['url'] as String),
                          borderRadius: BorderRadius.circular(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: tileColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  tile['icon'] as IconData,
                                  color: tileColor,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tile['name'] as String,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF343A40),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 48),

                    // Fast browsing card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.speed_rounded, color: Colors.blueAccent, size: 28),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Fast & Lightweight Browsing',
                                  style: TextStyle(
                                    color: Colors.blue.shade900,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Tab groups, history, and quick access',
                                  style: TextStyle(
                                    color: Colors.blue.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
