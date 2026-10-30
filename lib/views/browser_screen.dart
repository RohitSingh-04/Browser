import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/browser_tab.dart';
import '../services/stealth_storage_service.dart';
import '../services/vpn_service.dart';
import '../services/zero_trace_manager.dart';
import 'normal_home_view.dart';
import 'secret_home_view.dart';
import 'tab_switcher_dialog.dart';

class BrowserScreen extends StatefulWidget {
  final StealthStorageService storage;
  final VpnServiceManager vpnManager;

  const BrowserScreen({
    super.key,
    required this.storage,
    required this.vpnManager,
  });

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen>
    with SingleTickerProviderStateMixin {
  bool _isSecretProfile = false;
  final List<BrowserTab> _tabs = [];
  int _activeTabIndex = 0;

  final TextEditingController _urlController = TextEditingController();
  final FocusNode _urlFocusNode = FocusNode();
  bool _isEditingUrl = false;

  late AnimationController _stealthAnimController;

  @override
  void initState() {
    super.initState();

    _stealthAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // Initial Decoy tab
    _tabs.add(BrowserTab(
      id: 'tab_0',
      title: 'Start Page',
      url: '',
      isSecret: false,
    ));

    _urlFocusNode.addListener(() {
      setState(() {
        _isEditingUrl = _urlFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _stealthAnimController.dispose();
    _urlController.dispose();
    _urlFocusNode.dispose();
    super.dispose();
  }

  BrowserTab get _currentTab => _tabs[_activeTabIndex];

  void _onSearchOrNavigate(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    // STEALTH GATE CHECK: If user types the stealth passcode into the URL bar:
    if (!_isSecretProfile && widget.storage.verifyPasscode(trimmed)) {
      _unlockSecretInstance();
      return;
    }

    // Determine if query is a URL or a search query
    String finalUrl = trimmed;
    final isUrl = trimmed.contains('.') && !trimmed.contains(' ') ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://');

    if (isUrl) {
      if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://')) {
        finalUrl = 'https://$finalUrl';
      }
    } else {
      // Use DuckDuckGo (privacy-first search query)
      final searchEngine = widget.storage.getSearchEngine();
      if (searchEngine == 'Google') {
        finalUrl = 'https://www.google.com/search?q=${Uri.encodeComponent(trimmed)}';
      } else {
        finalUrl = 'https://duckduckgo.com/?q=${Uri.encodeComponent(trimmed)}';
      }
    }

    _loadUrlInCurrentTab(finalUrl);
  }

  void _unlockSecretInstance() {
    HapticFeedback.heavyImpact();
    setState(() {
      _isSecretProfile = true;
      _urlController.clear();
      _urlFocusNode.unfocus();

      // If active tab was just a blank start page, promote it to secret vault home
      if (_currentTab.isHome) {
        _tabs[_activeTabIndex] = BrowserTab(
          id: _currentTab.id,
          title: 'Secret Vault',
          url: '',
          isSecret: true,
        );
      } else {
        // Open a new secret tab
        _tabs.add(BrowserTab(
          id: 'secret_tab_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Secret Vault',
          url: '',
          isSecret: true,
        ));
        _activeTabIndex = _tabs.length - 1;
      }
    });

    _stealthAnimController.forward(from: 0.0);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.vpn_lock_rounded, color: Colors.cyanAccent),
            SizedBox(width: 10),
            Text(
              'SECRET VAULT UNLOCKED • RAM ONLY',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F141C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Colors.cyanAccent),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _lockVault() {
    HapticFeedback.mediumImpact();
    // Wipe active cache immediately
    ZeroTraceManager.wipeAllTraces(
      controllers: _tabs.map((t) => t.controller).toList(),
    );

    setState(() {
      _isSecretProfile = false;
      // Close all secret tabs to ensure zero trace
      _tabs.removeWhere((t) => t.isSecret);
      if (_tabs.isEmpty) {
        _tabs.add(BrowserTab(
          id: 'decoy_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Start Page',
          url: '',
          isSecret: false,
        ));
      }
      _activeTabIndex = 0;
      _urlController.text = _currentTab.url;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Locked. Returned to decoy browser.'),
        backgroundColor: const Color(0xFF212529),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _nukeSession() {
    ZeroTraceManager.wipeAllTraces(
      controllers: _tabs.map((t) => t.controller).toList(),
    );

    setState(() {
      _tabs.clear();
      _tabs.add(BrowserTab(
        id: 'nuked_${DateTime.now().millisecondsSinceEpoch}',
        title: _isSecretProfile ? 'Vault Home' : 'Start Page',
        url: '',
        isSecret: _isSecretProfile,
      ));
      _activeTabIndex = 0;
      _urlController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text('RAM Session Nuked. Zero traces retained.'),
          ],
        ),
        backgroundColor: const Color(0xFF161B22),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _loadUrlInCurrentTab(String url) {
    final tab = _currentTab;
    tab.url = url;
    tab.title = url;
    _urlController.text = url;
    _urlFocusNode.unfocus();

    if (kIsWeb) {
      setState(() {});
      return;
    }

    // Initialize or reuse WebViewController with zero-trace policy
    if (tab.controller == null) {
      final controller = WebViewController();
      ZeroTraceManager.configureControllerForZeroTrace(controller);

      controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            setState(() {
              tab.progress = progress / 100.0;
            });
          },
          onPageStarted: (url) {
            setState(() {
              tab.isLoading = true;
              tab.url = url;
              _urlController.text = url;
            });
            // Purge cache and cookies continuously
            controller.clearCache();
          },
          onPageFinished: (url) async {
            final title = await controller.getTitle();
            final canGoBack = await controller.canGoBack();
            final canGoForward = await controller.canGoForward();
            setState(() {
              tab.isLoading = false;
              tab.progress = 0.0;
              tab.title = (title != null && title.isNotEmpty) ? title : url;
              tab.canGoBack = canGoBack;
              tab.canGoForward = canGoForward;
              _urlController.text = url;
            });
          },
          onWebResourceError: (error) {
            setState(() {
              tab.isLoading = false;
              tab.progress = 0.0;
            });
          },
        ),
      );

      tab.controller = controller;
    }

    tab.controller?.loadRequest(Uri.parse(url));
    setState(() {});
  }

  void _toggleDesktopMode() async {
    final tab = _currentTab;
    tab.isDesktopMode = !tab.isDesktopMode;
    const desktopAgent =
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
    const mobileAgent = '';

    await tab.controller?.setUserAgent(tab.isDesktopMode ? desktopAgent : mobileAgent);
    tab.controller?.reload();
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tab.isDesktopMode ? 'Desktop Site Enabled' : 'Mobile Site Enabled'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _openTabSwitcher() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TabSwitcherSheet(
        tabs: _tabs,
        activeIndex: _activeTabIndex,
        isSecretProfile: _isSecretProfile,
        onSelectTab: (index) {
          setState(() {
            _activeTabIndex = index;
            _urlController.text = _currentTab.url;
          });
        },
        onCloseTab: (index) {
          setState(() {
            final removed = _tabs.removeAt(index);
            removed.controller?.clearCache();
            if (_activeTabIndex >= _tabs.length) {
              _activeTabIndex = _tabs.length - 1;
            }
            if (_tabs.isEmpty) {
              _tabs.add(BrowserTab(
                id: 'new_${DateTime.now().millisecondsSinceEpoch}',
                title: _isSecretProfile ? 'Vault Home' : 'Start Page',
                url: '',
                isSecret: _isSecretProfile,
              ));
              _activeTabIndex = 0;
            }
            _urlController.text = _currentTab.url;
          });
        },
        onNewTab: () {
          Navigator.pop(context);
          setState(() {
            _tabs.add(BrowserTab(
              id: 'tab_${DateTime.now().millisecondsSinceEpoch}',
              title: _isSecretProfile ? 'Vault Home' : 'Start Page',
              url: '',
              isSecret: _isSecretProfile,
            ));
            _activeTabIndex = _tabs.length - 1;
            _urlController.clear();
          });
        },
        onCloseAll: () {
          _nukeSession();
        },
      ),
    );
  }

  void _promptStealthPasscode() {
    final codeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Enter Passcode', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: codeController,
          autofocus: true,
          obscureText: true,
          style: const TextStyle(color: Colors.white, letterSpacing: 2),
          decoration: const InputDecoration(
            hintText: 'Passcode',
            hintStyle: TextStyle(color: Colors.white30),
          ),
          onSubmitted: (code) {
            Navigator.pop(context);
            if (widget.storage.verifyPasscode(code)) {
              _unlockSecretInstance();
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.storage.verifyPasscode(codeController.text)) {
                _unlockSecretInstance();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSecret = _isSecretProfile;
    final tab = _currentTab;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (tab.canGoBack && tab.controller != null) {
          await tab.controller!.goBack();
          return;
        }
        if (!tab.isHome) {
          setState(() {
            tab.url = '';
            _urlController.clear();
          });
          return;
        }
        if (isSecret) {
          _lockVault();
        }
      },
      child: Scaffold(
        backgroundColor: isSecret ? const Color(0xFF0D1117) : const Color(0xFFF8F9FA),
        body: SafeArea(
          child: Column(
            children: [
              // Top URL & Navigation Bar
              _buildAppBar(isSecret),

              // Loading Progress Bar
              if (tab.isLoading)
                LinearProgressIndicator(
                  value: tab.progress > 0 ? tab.progress : null,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isSecret ? Colors.cyanAccent : Colors.blueAccent,
                  ),
                  minHeight: 2.5,
                ),

              // Active Tab Content
              Expanded(
                child: tab.isHome
                    ? (isSecret
                        ? SecretHomeView(
                            vpnManager: widget.vpnManager,
                            storage: widget.storage,
                            onSearchOrNavigate: _onSearchOrNavigate,
                            onLockVault: _lockVault,
                            onNukeSession: _nukeSession,
                          )
                        : NormalHomeView(
                            onSearchOrNavigate: _onSearchOrNavigate,
                            onLongPressLogo: _promptStealthPasscode,
                          ))
                    : _buildWebViewContainer(tab),
              ),

              // Bottom Browser Control Toolbar
              if (!tab.isHome) _buildBottomBar(isSecret),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(bool isSecret) {
    final tab = _currentTab;
    final barBg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final textColor = isSecret ? Colors.white : Colors.black87;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(
          bottom: BorderSide(
            color: isSecret
                ? Colors.white.withOpacity(0.08)
                : Colors.grey.withOpacity(0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          // Left emblem / stealth indicator
          GestureDetector(
            onLongPress: isSecret ? null : _promptStealthPasscode,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: isSecret
                    ? Colors.cyanAccent.withOpacity(0.15)
                    : Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isSecret ? Icons.vpn_lock_rounded : Icons.public_rounded,
                size: 20,
                color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Omnibox (Search / URL Input)
          Expanded(
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isSecret
                    ? Colors.white.withOpacity(0.06)
                    : const Color(0xFFF1F3F5),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSecret
                      ? Colors.cyanAccent.withOpacity(0.3)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    tab.url.startsWith('https://')
                        ? Icons.lock_rounded
                        : (tab.url.isNotEmpty
                            ? Icons.lock_open_rounded
                            : Icons.search_rounded),
                    size: 16,
                    color: tab.url.startsWith('https://')
                        ? const Color(0xFF00E676)
                        : (isSecret ? Colors.white54 : Colors.grey),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _urlController,
                      focusNode: _urlFocusNode,
                      textInputAction: TextInputAction.go,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      onSubmitted: _onSearchOrNavigate,
                      decoration: InputDecoration(
                        hintText: isSecret
                            ? 'Search privately or URL...'
                            : 'Search or enter URL...',
                        hintStyle: TextStyle(
                          color: isSecret ? Colors.white38 : Colors.grey.shade500,
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_urlController.text.isNotEmpty)
                    InkWell(
                      onTap: () {
                        _urlController.clear();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Icon(
                          Icons.clear_rounded,
                          size: 16,
                          color: isSecret ? Colors.white38 : Colors.grey,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Tabs Switcher Counter Button
          InkWell(
            onTap: _openTabSwitcher,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                border: Border.all(
                  color: isSecret ? Colors.cyanAccent : Colors.grey.shade600,
                  width: 1.8,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                '${_tabs.length}',
                style: TextStyle(
                  color: isSecret ? Colors.cyanAccent : Colors.grey.shade800,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Menu / Overflow
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: isSecret ? Colors.white70 : Colors.black87,
            ),
            color: isSecret ? const Color(0xFF161B22) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (val) {
              if (val == 'desktop') _toggleDesktopMode();
              if (val == 'nuke') _nukeSession();
              if (val == 'lock') _lockVault();
              if (val == 'new_tab') {
                setState(() {
                  _tabs.add(BrowserTab(
                    id: 'tab_${DateTime.now().millisecondsSinceEpoch}',
                    title: isSecret ? 'Vault Home' : 'Start Page',
                    url: '',
                    isSecret: isSecret,
                  ));
                  _activeTabIndex = _tabs.length - 1;
                  _urlController.clear();
                });
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'new_tab',
                child: Row(
                  children: [
                    Icon(Icons.add_rounded,
                        color: isSecret ? Colors.cyanAccent : Colors.blueAccent),
                    const SizedBox(width: 10),
                    Text('New Tab', style: TextStyle(color: textColor)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'desktop',
                child: Row(
                  children: [
                    Icon(
                      _currentTab.isDesktopMode
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
                    ),
                    const SizedBox(width: 10),
                    Text('Desktop Site', style: TextStyle(color: textColor)),
                  ],
                ),
              ),
              if (isSecret)
                const PopupMenuItem(
                  value: 'lock',
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, color: Colors.amberAccent),
                      SizedBox(width: 10),
                      Text('Lock Vault', style: TextStyle(color: Colors.amberAccent)),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'nuke',
                child: Row(
                  children: [
                    Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                    SizedBox(width: 10),
                    Text('Wipe RAM Session', style: TextStyle(color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebViewContainer(BrowserTab tab) {
    if (tab.controller == null) {
      return Center(
        child: CircularProgressIndicator(
          color: _isSecretProfile ? Colors.cyanAccent : Colors.blueAccent,
        ),
      );
    }

    return Stack(
      children: [
        WebViewWidget(controller: tab.controller!),
      ],
    );
  }

  Widget _buildBottomBar(bool isSecret) {
    final tab = _currentTab;
    final bg = isSecret ? const Color(0xFF161B22) : Colors.white;
    final iconColor = isSecret ? Colors.white70 : Colors.black87;
    final disabledColor = isSecret ? Colors.white24 : Colors.grey.shade400;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          top: BorderSide(
            color: isSecret
                ? Colors.white.withOpacity(0.08)
                : Colors.grey.withOpacity(0.2),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Back button
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded),
            color: tab.canGoBack ? iconColor : disabledColor,
            onPressed: tab.canGoBack
                ? () {
                    tab.controller?.goBack();
                  }
                : null,
          ),
          // Forward button
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded),
            color: tab.canGoForward ? iconColor : disabledColor,
            onPressed: tab.canGoForward
                ? () {
                    tab.controller?.goForward();
                  }
                : null,
          ),
          // Home button
          IconButton(
            icon: const Icon(Icons.home_rounded),
            color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
            onPressed: () {
              setState(() {
                tab.url = '';
                _urlController.clear();
              });
            },
          ),
          // Reload / Stop button
          IconButton(
            icon: Icon(
              tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded,
            ),
            color: iconColor,
            onPressed: () {
              if (tab.isLoading) {
                // stop
              } else {
                tab.controller?.reload();
              }
            },
          ),
          // Zero-trace Panic Nuke
          IconButton(
            icon: const Icon(Icons.security_rounded),
            color: Colors.redAccent,
            tooltip: 'Nuke Traces',
            onPressed: _nukeSession,
          ),
        ],
      ),
    );
  }
}
