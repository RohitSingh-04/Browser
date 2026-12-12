import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../models/browser_tab.dart';
import '../models/tab_group.dart';
import '../services/download_service.dart';
import '../services/history_service.dart';
import '../services/ip_locator_page.dart';
import '../services/stealth_storage_service.dart';
import '../services/vpn_service.dart';
import '../services/zero_trace_manager.dart';
import 'dns_error_view.dart';
import 'downloads_view.dart';
import 'first_launch_permission_dialog.dart';
import 'modern_browser_dialogs.dart';
import 'normal_home_view.dart';
import 'omnibox_suggestions_overlay.dart';
import 'secret_home_view.dart';
import 'settings_view.dart';
import 'tab_switcher_dialog.dart';
import 'web_context_menu_sheet.dart';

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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const MethodChannel _platformChannel =
      MethodChannel('com.example.secret_browser/vpn');

  bool _isSecretProfile = false;

  // Normal / Public browser tabs & tab groups (persisted across sessions)
  final List<BrowserTab> _normalTabs = [];
  final List<TabGroup> _normalGroups = [];
  int _normalActiveIndex = 0;

  // Secret / Private browser tabs & tab groups
  // Kept strictly according to storage.getKeepSecretTabs() — history is NEVER saved.
  final List<BrowserTab> _secretTabs = [];
  final List<TabGroup> _secretGroups = [];
  int _secretActiveIndex = 0;

  // Tracks recent main-frame navigations to catch DownloadListener loops for URLs without extensions
  final Map<String, DateTime> _recentNavUrls = {};

  final TextEditingController _urlController = TextEditingController();
  final FocusNode _urlFocusNode = FocusNode();
  bool _isUrlFocused = false;

  late AnimationController _stealthAnimController;

  List<BrowserTab> get _tabs => _isSecretProfile ? _secretTabs : _normalTabs;
  List<TabGroup> get _groups => _isSecretProfile ? _secretGroups : _normalGroups;
  int get _activeTabIndex => _isSecretProfile ? _secretActiveIndex : _normalActiveIndex;
  set _activeTabIndex(int val) {
    if (_isSecretProfile) {
      _secretActiveIndex = val;
    } else {
      _normalActiveIndex = val;
    }
  }

  BrowserTab get _currentTab {
    final list = _tabs;
    if (list.isEmpty) {
      final fallback = BrowserTab(
        id: 'tab_${DateTime.now().millisecondsSinceEpoch}',
        title: _isSecretProfile ? 'Vault Home' : 'Start Page',
        url: '',
        isSecret: _isSecretProfile,
      );
      list.add(fallback);
      _activeTabIndex = 0;
    }
    if (_activeTabIndex >= list.length) {
      _activeTabIndex = list.length - 1;
    }
    return list[_activeTabIndex];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.vpnManager.addListener(_onVpnStateChanged);

    _stealthAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // Initialize download manager and public browsing history service
    DownloadService().init(widget.storage);
    HistoryService().init(widget.storage);

    // Load persisted normal tabs & groups
    _loadNormalTabsAndGroups();

    // Preload secret tabs if Keep Open Tabs is enabled (history is never persisted)
    if (widget.storage.getKeepSecretTabs()) {
      _loadSecretTabsAndGroups();
    }

    // Focus listener for omnibox suggestions
    _urlFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isUrlFocused = _urlFocusNode.hasFocus;
        });
      }
    });

    _urlController.addListener(() {
      if (mounted && _isUrlFocused) {
        setState(() {});
      }
    });

    // Listen for incoming URLs and notification tap events
    _platformChannel.setMethodCallHandler((call) async {
      if (call.method == 'onUrlOpened') {
        final url = call.arguments?['url'] as String?;
        if (url != null && url.trim().isNotEmpty) {
          _handleExternalIncomingUrl(url.trim());
        }
      } else if (call.method == 'onOpenDownloads') {
        if (mounted) _openDownloadsView();
      }
    });

    _checkInitialLaunchActions();

    // Check first-launch permissions (Files, Network, Notifications)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_currentTab.isHome && _currentTab.controller == null) {
        _loadUrlInCurrentTab(_currentTab.url);
      }
      FirstLaunchPermissionDialog.showIfRequired(
        context,
        storage: widget.storage,
        isSecretProfile: _isSecretProfile,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.vpnManager.removeListener(_onVpnStateChanged);
    _stealthAnimController.dispose();
    _urlController.dispose();
    _urlFocusNode.dispose();
    super.dispose();
  }

  void _loadNormalTabsAndGroups() {
    final groupsRaw = widget.storage.getNormalGroupsJson();
    if (groupsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(groupsRaw) as List<dynamic>;
        _normalGroups.clear();
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            _normalGroups.add(TabGroup.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final tabsRaw = widget.storage.getNormalTabsJson();
    if (tabsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(tabsRaw) as List<dynamic>;
        _normalTabs.clear();
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            _normalTabs.add(BrowserTab.fromJson(item));
          }
        }
      } catch (_) {}
    }

    if (_normalTabs.isEmpty) {
      _normalTabs.add(BrowserTab(
        id: 'tab_0',
        title: 'Start Page',
        url: '',
        isSecret: false,
      ));
    }
    _normalActiveIndex = 0;
  }

  Future<void> _saveNormalTabsAndGroups() async {
    try {
      final groupsJson = jsonEncode(_normalGroups.map((g) => g.toJson()).toList());
      await widget.storage.setNormalGroupsJson(groupsJson);

      final tabsJson = jsonEncode(_normalTabs.map((t) => t.toJson()).toList());
      await widget.storage.setNormalTabsJson(tabsJson);
    } catch (_) {}
  }

  void _loadSecretTabsAndGroups() {
    if (!widget.storage.getKeepSecretTabs()) return;
    final groupsRaw = widget.storage.getSecretGroupsJson();
    if (groupsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(groupsRaw) as List<dynamic>;
        _secretGroups.clear();
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            _secretGroups.add(TabGroup.fromJson(item));
          }
        }
      } catch (_) {}
    }

    final tabsRaw = widget.storage.getSecretTabsJson();
    if (tabsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(tabsRaw) as List<dynamic>;
        _secretTabs.clear();
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            _secretTabs.add(BrowserTab.fromJson(item));
          }
        }
      } catch (_) {}
    }

    if (_secretTabs.isEmpty) {
      _secretTabs.add(BrowserTab(
        id: 'secret_0',
        title: 'Vault Home',
        url: '',
        isSecret: true,
      ));
    }
    _secretActiveIndex = 0;
  }

  Future<void> _saveSecretTabsAndGroups() async {
    if (!widget.storage.getKeepSecretTabs()) {
      await widget.storage.clearSecretTabsAndGroups();
      return;
    }
    try {
      final groupsJson = jsonEncode(_secretGroups.map((g) => g.toJson()).toList());
      await widget.storage.setSecretGroupsJson(groupsJson);

      final tabsJson = jsonEncode(_secretTabs.map((t) => t.toJson()).toList());
      await widget.storage.setSecretTabsJson(tabsJson);
    } catch (_) {}
  }

  Future<void> _saveActiveProfileTabs() async {
    if (_isSecretProfile) {
      await _saveSecretTabsAndGroups();
    } else {
      await _saveNormalTabsAndGroups();
    }
  }

  void _onVpnStateChanged() {
    if (_tabs.isNotEmpty && _activeTabIndex < _tabs.length) {
      final cur = _currentTab;
      if (cur.url.contains('iplocation') || cur.url == 'vault://iplocator') {
        final html = IpLocatorPage.generateHtml(
          isVpnActive: widget.vpnManager.isConnected,
          server: widget.vpnManager.currentServer,
          virtualIp: widget.vpnManager.currentVirtualIp,
        );
        cur.controller?.loadHtmlString(html, baseUrl: 'https://iplocation.net');
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      if (!widget.vpnManager.isConnecting) {
        widget.vpnManager.disconnect();
      }
      if (_isSecretProfile) {
        _lockVault();
      } else {
        _saveNormalTabsAndGroups();
        if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
          Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
        }
      }
    } else if (state == AppLifecycleState.resumed) {
      if (mounted) {
        if (!_isSecretProfile) {
          _urlFocusNode.unfocus();
          setState(() {
            _isUrlFocused = false;
            _urlController.text = _currentTab.url;
          });
          if (Navigator.of(context, rootNavigator: true).canPop()) {
            Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
          }
        }
      }
    }
  }

  void _onSearchOrNavigate(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    // STEALTH GATE CHECK: If user types the stealth passcode into the URL bar
    if (!_isSecretProfile && widget.storage.verifyPasscode(trimmed)) {
      _unlockSecretInstance();
      return;
    }

    String finalUrl = trimmed;
    final isUrl = (trimmed.contains('.') && !trimmed.contains(' ')) ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://');

    if (isUrl) {
      if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://')) {
        finalUrl = 'https://$finalUrl';
      }
    } else {
      // Record search query ONLY in public browser (strictly never in private browser)
      if (!_isSecretProfile) {
        HistoryService().addSearchQuery(query: trimmed, isSecret: false);
      }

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
      _urlFocusNode.unfocus();

      if (widget.storage.getKeepSecretTabs() && _secretTabs.isEmpty) {
        _loadSecretTabsAndGroups();
      }

      if (_secretTabs.isEmpty) {
        _secretTabs.add(BrowserTab(
          id: 'secret_0',
          title: 'Vault Home',
          url: '',
          isSecret: true,
        ));
        _secretActiveIndex = 0;
      }

      _urlController.text = _currentTab.url;
    });

    _stealthAnimController.forward(from: 0.0);

    // Lazily load restored active secret tab if it hasn't been initialized yet
    if (!_currentTab.isHome && _currentTab.controller == null) {
      _loadUrlInCurrentTab(_currentTab.url);
    }
  }

  void _lockVault() {
    if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
    }

    HapticFeedback.mediumImpact();
    widget.vpnManager.disconnect();

    final keepTabs = widget.storage.getKeepSecretTabs();
    if (keepTabs) {
      _saveSecretTabsAndGroups();
      // Detach live WebViewControllers so background secret WebViews cannot fire callbacks
      // or overwrite the public browser's URL bar on pause/resume.
      for (final t in _secretTabs) {
        t.isLoading = false;
        t.progress = 0.0;
        t.controller = null;
      }
    } else {
      ZeroTraceManager.wipeAllTraces(
        controllers: _secretTabs.map((t) => t.controller).toList(),
      );
      widget.storage.clearSecretTabsAndGroups();
    }

    _urlFocusNode.unfocus();
    setState(() {
      _isSecretProfile = false;
      _isUrlFocused = false;
      if (!keepTabs) {
        _secretTabs.clear();
        _secretGroups.clear();
        _secretActiveIndex = 0;
      }
      _urlController.text = _currentTab.url;
    });
  }

  void _nukeSession() {
    widget.vpnManager.disconnect();

    ZeroTraceManager.wipeAllTraces(
      controllers: _tabs.map((t) => t.controller).toList(),
    );

    setState(() {
      if (_isSecretProfile) {
        _secretTabs.clear();
        _secretGroups.clear();
        _secretTabs.add(BrowserTab(
          id: 'secret_nuked_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Vault Home',
          url: '',
          isSecret: true,
        ));
        _secretActiveIndex = 0;
        widget.storage.clearSecretTabsAndGroups();
      } else {
        _normalTabs.clear();
        _normalGroups.clear();
        _normalTabs.add(BrowserTab(
          id: 'nuked_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Start Page',
          url: '',
          isSecret: false,
        ));
        _normalActiveIndex = 0;
        _saveNormalTabsAndGroups();
      }
      _urlController.clear();
    });
  }

  void _closeAllTabsInActiveProfile() {
    setState(() {
      if (_isSecretProfile) {
        ZeroTraceManager.wipeAllTraces(
          controllers: _secretTabs.map((t) => t.controller).toList(),
        );
        _secretTabs.clear();
        _secretGroups.clear();
        _secretTabs.add(BrowserTab(
          id: 'secret_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Vault Home',
          url: '',
          isSecret: true,
        ));
        _secretActiveIndex = 0;
        widget.storage.clearSecretTabsAndGroups();
      } else {
        _normalTabs.clear();
        _normalGroups.clear();
        _normalTabs.add(BrowserTab(
          id: 'tab_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Start Page',
          url: '',
          isSecret: false,
        ));
        _normalActiveIndex = 0;
        _saveNormalTabsAndGroups();
      }
      _urlController.clear();
    });
  }

  void _showContextMenu(WebContextMenuData menuData) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => WebContextMenuSheet(
        data: menuData,
        isSecretProfile: _isSecretProfile,
        groups: _groups,
        onOpenInNewTab: (url, {groupId}) {
          _openInNewTab(url, groupId: groupId);
        },
        onDownload: (url) {
          DownloadService().startDownload(url, referer: _currentTab.url);
        },
        onCreateGroup: (name, color) {
          _createGroup(name, color);
        },
      ),
    );
  }

  void _handleJsDownloadMessage(String rawJson, BrowserTab tab) {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final type = decoded['type'] as String? ?? '';
      final url = decoded['url'] as String? ?? '';
      final fileName = decoded['fileName'] as String?;
      final referer = decoded['referer'] as String? ?? tab.url;

      if (type == 'blob_data') {
        final base64Data = decoded['base64'] as String? ?? '';
        if (base64Data.isNotEmpty) {
          DownloadService().saveBase64Download(
            base64DataUrl: base64Data,
            customFileName: fileName,
          );
        }
        return;
      }

      if (url.isEmpty || url == 'about:blank') return;

      if (type == 'download' || _isDownloadableUrl(url)) {
        _showDownloadConfirmDialog(
          url,
          customFileName: (fileName != null && fileName.isNotEmpty) ? fileName : null,
          referer: referer,
        );
      } else if (type == 'window_open') {
        // Load popup/target="_blank" links cleanly inside browser instead of silently dropping them
        _openInNewTab(url);
      }
    } catch (e) {
      debugPrint('WebDownloadChannel parse error: $e');
    }
  }

  void _loadUrlInCurrentTab(String rawUrl) {
    var targetUrl = rawUrl.trim();
    if (targetUrl.isEmpty) return;

    if (!targetUrl.startsWith('http://') &&
        !targetUrl.startsWith('https://') &&
        !targetUrl.startsWith('vault://')) {
      if (targetUrl.contains('.') && !targetUrl.contains(' ')) {
        targetUrl = 'https://$targetUrl';
      } else {
        targetUrl = 'https://duckduckgo.com/?q=${Uri.encodeComponent(targetUrl)}';
      }
    }

    if (targetUrl == 'https://tiktok.com' || targetUrl == 'http://tiktok.com') {
      targetUrl = 'https://www.tiktok.com/';
    }

    final tab = _currentTab;
    tab.hasDnsError = false;
    tab.url = targetUrl;
    tab.title = targetUrl;
    _urlController.text = targetUrl;
    _urlFocusNode.unfocus();

    if (kIsWeb) {
      setState(() {});
      return;
    }

    if (tab.controller == null) {
      final controller = WebViewController();
      ZeroTraceManager.configureControllerForZeroTrace(controller);

      // Register modern Flutter popups for JavaScript alert(), confirm(), and prompt()
      controller.setOnJavaScriptAlertDialog((request) async {
        if (!mounted) return;
        await ModernBrowserDialogs.showJsAlert(
          context,
          url: request.url,
          message: request.message,
          isSecret: tab.isSecret,
        );
      });

      controller.setOnJavaScriptConfirmDialog((request) async {
        if (!mounted) return false;
        return await ModernBrowserDialogs.showJsConfirm(
          context,
          url: request.url,
          message: request.message,
          isSecret: tab.isSecret,
        );
      });

      controller.setOnJavaScriptTextInputDialog((request) async {
        if (!mounted) return '';
        return await ModernBrowserDialogs.showJsPrompt(
          context,
          url: request.url,
          message: request.message,
          defaultText: request.defaultText,
          isSecret: tab.isSecret,
        );
      });

      // Long-press context menu channel
      controller.addJavaScriptChannel(
        'WebContextMenuChannel',
        onMessageReceived: (JavaScriptMessage message) {
          try {
            final decoded = jsonDecode(message.message) as Map<String, dynamic>;
            final menuData = WebContextMenuData.fromJson(decoded);
            if (menuData.hasContent) {
              _showContextMenu(menuData);
            }
          } catch (e) {
            debugPrint('Context menu parse error: $e');
          }
        },
      );

      // Download & popup/target="_blank" channel (fixes Google Drive & blob downloads)
      controller.addJavaScriptChannel(
        'WebDownloadChannel',
        onMessageReceived: (JavaScriptMessage message) {
          _handleJsDownloadMessage(message.message, tab);
        },
      );

      // Android-specific WebView setup (cookies, media, site permission popups)
      if (defaultTargetPlatform == TargetPlatform.android &&
          controller.platform is AndroidWebViewController) {
        final androidController = controller.platform as AndroidWebViewController;
        androidController.setMediaPlaybackRequiresUserGesture(false);
        androidController.setOnPlatformPermissionRequest((request) async {
          if (!mounted) {
            await request.deny();
            return;
          }
          final labels = request.types.map((t) => t.name).join(', ');
          final allow = await ModernBrowserDialogs.showWebPermissionDialog(
            context,
            permissionLabel: labels.isEmpty ? 'Device Resource' : labels,
            isSecret: tab.isSecret,
          );
          if (allow) {
            await request.grant();
          } else {
            await request.deny();
          }
        });
        try {
          final cookieManager =
              WebViewCookieManager().platform as AndroidWebViewCookieManager;
          cookieManager.setAcceptThirdPartyCookies(androidController, true);
        } catch (_) {}
      }

      controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final url = request.url;

            // 1. Direct or Google Drive download pattern match
            if (_isDownloadableUrl(url)) {
              _showDownloadConfirmDialog(url, referer: tab.url);
              return NavigationDecision.prevent;
            }

            // 2. Detect AndroidDownloadListener.onDownloadStart loop:
            // When an attachment URL without a file extension loads, WebView calls onDownloadStart ->
            // which calls onNavigationRequest a second time within seconds without onPageStarted firing.
            final now = DateTime.now();
            final previousAttempt = _recentNavUrls[url];
            if (previousAttempt != null && now.difference(previousAttempt).inSeconds < 5) {
              _recentNavUrls.remove(url);
              _showDownloadConfirmDialog(url, referer: tab.url);
              return NavigationDecision.prevent;
            }
            if (request.isMainFrame) {
              _recentNavUrls[url] = now;
            }

            return NavigationDecision.navigate;
          },
          onHttpAuthRequest: (HttpAuthRequest request) async {
            if (!mounted) {
              request.onCancel();
              return;
            }
            final creds = await ModernBrowserDialogs.showHttpAuthDialog(
              context,
              host: request.host,
              realm: request.realm ?? '',
              isSecret: tab.isSecret,
            );
            if (creds != null) {
              request.onProceed(WebViewCredential(
                user: creds['user'] ?? '',
                password: creds['pass'] ?? '',
              ));
            } else {
              request.onCancel();
            }
          },
          onProgress: (progress) {
            if (!mounted) return;
            if (tab.isSecret && !_isSecretProfile) return;
            setState(() {
              tab.progress = progress / 100.0;
            });
          },
          onPageStarted: (startedUrl) {
            _recentNavUrls.remove(startedUrl);
            if (!mounted) return;
            // Ignore late callbacks if vault was locked while page was starting
            if (tab.isSecret && !_isSecretProfile) return;

            setState(() {
              tab.hasDnsError = false;
              tab.isLoading = true;
              tab.url = startedUrl;
              if (tab.id == _currentTab.id && tab.isSecret == _isSecretProfile) {
                _urlController.text = startedUrl;
              }
            });

            const stealthScript = '''
              (function() {
                try {
                  Object.defineProperty(navigator, 'webdriver', {
                    get: () => undefined,
                    configurable: true
                  });
                  if (!window.chrome) {
                    window.chrome = {
                      runtime: {},
                      loadTimes: function() {
                        return {
                          commitLoadTime: Date.now() / 1000,
                          connectionInfo: 'h2',
                          finishDocumentLoadTime: Date.now() / 1000 + 0.1,
                          finishLoadTime: Date.now() / 1000 + 0.2,
                          firstPaintAfterLoadTime: 0,
                          firstPaintTime: Date.now() / 1000 + 0.05,
                          navigationType: 'Other',
                          npnNegotiatedProtocol: 'h2',
                          requestTime: Date.now() / 1000 - 0.2,
                          startLoadTime: Date.now() / 1000 - 0.1,
                          wasAlternateProtocolAvailable: false,
                          wasFetchedViaSpdy: true,
                          wasNpnNegotiated: true
                        };
                      },
                      csi: function() {},
                      app: {}
                    };
                  }
                  if (!navigator.userAgentData) {
                    Object.defineProperty(navigator, 'userAgentData', {
                      get: () => ({
                        brands: [
                          { brand: 'Chromium', version: '124' },
                          { brand: 'Google Chrome', version: '124' },
                          { brand: 'Not-A.Brand', version: '99' }
                        ],
                        mobile: true,
                        platform: 'Android'
                      }),
                      configurable: true
                    });
                  }
                } catch (e) {}
              })();
            ''';
            try {
              controller.runJavaScript(stealthScript);
              _injectWebHelpers(controller);
            } catch (_) {}
          },
          onPageFinished: (finishedUrl) async {
            if (!mounted) return;
            if (tab.isSecret && !_isSecretProfile) return;

            final title = await controller.getTitle();
            final canGoBack = await controller.canGoBack();
            final canGoForward = await controller.canGoForward();

            if (!mounted) return;
            if (tab.isSecret && !_isSecretProfile) return;

            setState(() {
              tab.isLoading = false;
              tab.progress = 0.0;
              tab.canGoBack = canGoBack;
              tab.canGoForward = canGoForward;
              if (title != null && title.isNotEmpty) {
                tab.title = title;
              }
              tab.url = finishedUrl;
              if (tab.id == _currentTab.id && tab.isSecret == _isSecretProfile) {
                _urlController.text = finishedUrl;
              }
            });

            // Record history ONLY in public browser (never in private browser!)
            if (!tab.isSecret && finishedUrl.isNotEmpty) {
              HistoryService().addPageVisit(
                url: finishedUrl,
                title: tab.title,
                isSecret: false,
              );
              _saveNormalTabsAndGroups();
            } else if (tab.isSecret && widget.storage.getKeepSecretTabs()) {
              // Persist open tab URL/title if Keep Open Tabs is ON (without saving history)
              _saveSecretTabsAndGroups();
            }

            _injectWebHelpers(controller);

            if (widget.vpnManager.isConnected) {
              final s = widget.vpnManager.currentServer;
              final jsGeoCloak = '''
                (function() {
                  try {
                    if (navigator.geolocation) {
                      const vpnCoords = {
                        latitude: ${s.latitude},
                        longitude: ${s.longitude},
                        accuracy: 25,
                        altitude: null,
                        altitudeAccuracy: null,
                        heading: null,
                        speed: null
                      };
                      navigator.geolocation.getCurrentPosition = function(success, error, options) {
                        success({ coords: vpnCoords, timestamp: Date.now() });
                      };
                      navigator.geolocation.watchPosition = function(success, error, options) {
                        success({ coords: vpnCoords, timestamp: Date.now() });
                        return 1;
                      };
                    }
                  } catch (e) {}
                })();
              ''';
              try {
                await controller.runJavaScript(jsGeoCloak);
              } catch (_) {}
            }
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (tab.isSecret && !_isSecretProfile) return;
            // Only replace the page on main-frame connectivity failures (ignore subresources/ads)
            if (error.isForMainFrame == false) return;

            final desc = error.description.toLowerCase();
            final code = error.errorCode;
            debugPrint('WebResourceError: code=$code, desc=${error.description}');

            final isOfflineError = code == -2 ||
                code == -6 ||
                code == -7 ||
                code == -8 ||
                desc.contains('name_not_resolved') ||
                desc.contains('err_name_not_resolved') ||
                desc.contains('host_lookup') ||
                desc.contains('internet_disconnected') ||
                desc.contains('address_unreachable') ||
                desc.contains('connection_refused') ||
                desc.contains('timed_out') ||
                desc.contains('network_changed');

            if (isOfflineError) {
              setState(() {
                tab.hasDnsError = true;
                tab.lastDnsErrorUrl = tab.url;
                tab.isLoading = false;
                tab.progress = 0.0;
              });

              if (!widget.vpnManager.isConnected) {
                widget.vpnManager.clearProxyOverride();
              }
              return;
            }

            setState(() {
              tab.isLoading = false;
              tab.progress = 0.0;
            });
          },
        ),
      );

      tab.controller = controller;
    }

    if (targetUrl == 'vault://iplocator') {
      final html = IpLocatorPage.generateHtml(
        isVpnActive: widget.vpnManager.isConnected,
        server: widget.vpnManager.currentServer,
        virtualIp: widget.vpnManager.currentVirtualIp,
      );
      tab.controller?.loadHtmlString(html, baseUrl: 'https://iplocation.net');
      setState(() {});
      return;
    }

    tab.targetCloakedUrl = null;
    tab.isCloakedSession = widget.vpnManager.isConnected;
    tab.controller?.loadRequest(Uri.parse(targetUrl));
    setState(() {});
  }

  void _injectWebHelpers(WebViewController controller) {
    const js = '''
      (function() {
        // 1. Long-press Context Menu Handler (links, images, audio, video)
        if (!window.__contextMenuHandlerAttached) {
          window.__contextMenuHandlerAttached = true;

          function findLinkAndMedia(target) {
            var link = null;
            var image = null;
            var media = null;
            var curr = target;
            while (curr && curr !== document.body && curr !== document.documentElement) {
              if (!link && curr.tagName === 'A' && curr.href) {
                link = curr;
              }
              if (!image && curr.tagName === 'IMG' && curr.src) {
                image = curr;
              }
              if (!media && (curr.tagName === 'VIDEO' || curr.tagName === 'AUDIO') && (curr.src || curr.currentSrc)) {
                media = curr;
              }
              curr = curr.parentElement;
            }
            return { link: link, image: image, media: media };
          }

          function sendMenu(target) {
            var res = findLinkAndMedia(target);
            if (!res.link && !res.image && !res.media) return false;

            var payload = {
              linkUrl: res.link ? res.link.href : null,
              linkText: res.link ? (res.link.innerText || res.link.title || '').trim() : null,
              imageUrl: res.image ? res.image.src : null,
              mediaUrl: res.media ? (res.media.currentSrc || res.media.src) : null,
              mediaType: res.media ? res.media.tagName.toLowerCase() : null
            };

            if (window.WebContextMenuChannel && window.WebContextMenuChannel.postMessage) {
              window.WebContextMenuChannel.postMessage(JSON.stringify(payload));
              return true;
            }
            return false;
          }

          window.addEventListener('contextmenu', function(e) {
            if (sendMenu(e.target)) {
              e.preventDefault();
              e.stopPropagation();
            }
          }, true);

          var touchTimer = null;
          var touchStart = null;
          window.addEventListener('touchstart', function(e) {
            if (e.touches.length !== 1) {
              clearTimeout(touchTimer);
              return;
            }
            var t = e.touches[0];
            touchStart = { x: t.clientX, y: t.clientY };
            var target = e.target;
            clearTimeout(touchTimer);
            touchTimer = setTimeout(function() {
              sendMenu(target);
            }, 550);
          }, { passive: true });

          window.addEventListener('touchmove', function(e) {
            if (!touchStart || e.touches.length !== 1) return;
            var t = e.touches[0];
            if (Math.abs(t.clientX - touchStart.x) > 10 || Math.abs(t.clientY - touchStart.y) > 10) {
              clearTimeout(touchTimer);
            }
          }, { passive: true });

          window.addEventListener('touchend', function() {
            clearTimeout(touchTimer);
          }, { passive: true });
          window.addEventListener('touchcancel', function() {
            clearTimeout(touchTimer);
          }, { passive: true });
        }

        // 2. Download & Popup / Google Drive Intercept Handler
        if (!window.__downloadHooksAttached) {
          window.__downloadHooksAttached = true;

          function isDriveOrDownloadUrl(u) {
            if (!u) return false;
            var low = u.toLowerCase();
            return low.indexOf('export=download') !== -1 ||
                   low.indexOf('drive.usercontent.google.com/download') !== -1 ||
                   low.indexOf('googleusercontent.com/docs/securesc') !== -1 ||
                   low.indexOf('response-content-disposition=attachment') !== -1;
          }

          function handleBlobOrDataUrl(url, fileName) {
            try {
              if (url.indexOf('data:') === 0) {
                if (window.WebDownloadChannel) {
                  window.WebDownloadChannel.postMessage(JSON.stringify({
                    type: 'blob_data',
                    fileName: fileName || '',
                    base64: url
                  }));
                }
                return true;
              }
              if (url.indexOf('blob:') === 0) {
                fetch(url).then(function(r) { return r.blob(); }).then(function(blob) {
                  var reader = new FileReader();
                  reader.onloadend = function() {
                    if (window.WebDownloadChannel && reader.result) {
                      window.WebDownloadChannel.postMessage(JSON.stringify({
                        type: 'blob_data',
                        fileName: fileName || '',
                        base64: reader.result
                      }));
                    }
                  };
                  reader.readAsDataURL(blob);
                }).catch(function() {});
                return true;
              }
            } catch (e) {}
            return false;
          }

          function forwardUrl(type, url, fileName) {
            if (!url || url === 'about:blank') return;
            if (handleBlobOrDataUrl(url, fileName)) return;
            if (window.WebDownloadChannel && window.WebDownloadChannel.postMessage) {
              window.WebDownloadChannel.postMessage(JSON.stringify({
                type: type,
                url: url,
                fileName: fileName || '',
                referer: window.location.href
              }));
            }
          }

          // Intercept window.open (Android WebView with supportMultipleWindows drops window.open otherwise)
          var origOpen = window.open;
          window.open = function(url, name, specs) {
            if (url && typeof url === 'string' && url.trim() !== '' && url !== 'about:blank') {
              try {
                var resolved = new URL(url, window.location.href).href;
                forwardUrl(isDriveOrDownloadUrl(resolved) ? 'download' : 'window_open', resolved, '');
                return null;
              } catch (e) {}
            }
            return origOpen ? origOpen.apply(this, arguments) : null;
          };

          // Intercept programmatic anchor clicks: const a = document.createElement('a'); a.target='_blank'; a.click()
          var origAnchorClick = HTMLAnchorElement.prototype.click;
          HTMLAnchorElement.prototype.click = function() {
            try {
              var href = this.href;
              if (href && href !== 'about:blank') {
                var hasDl = this.hasAttribute('download');
                var isBlank = (this.target === '_blank');
                if (hasDl || isBlank || isDriveOrDownloadUrl(href)) {
                  forwardUrl(hasDl || isDriveOrDownloadUrl(href) ? 'download' : 'window_open', href, this.getAttribute('download') || '');
                  return;
                }
              }
            } catch (e) {}
            return origAnchorClick.apply(this, arguments);
          };

          // Intercept DOM clicks on <a download>, <a target="_blank">, or Drive download links
          document.addEventListener('click', function(e) {
            var el = e.target;
            while (el && el.tagName !== 'A') el = el.parentElement;
            if (el && el.href) {
              var hasDl = el.hasAttribute('download');
              var isBlank = (el.target === '_blank');
              if (hasDl || isBlank || isDriveOrDownloadUrl(el.href)) {
                e.preventDefault();
                e.stopPropagation();
                forwardUrl(hasDl || isDriveOrDownloadUrl(el.href) ? 'download' : 'window_open', el.href, el.getAttribute('download') || '');
              }
            }
          }, true);

          // Intercept <form target="_blank"> or Drive confirmation form submissions
          var origSubmit = HTMLFormElement.prototype.submit;
          HTMLFormElement.prototype.submit = function() {
            try {
              if (this.action && (this.target === '_blank' || isDriveOrDownloadUrl(this.action))) {
                var params = new URLSearchParams(new FormData(this)).toString();
                var fullUrl = params ? (this.action + (this.action.indexOf('?') === -1 ? '?' : '&') + params) : this.action;
                forwardUrl(isDriveOrDownloadUrl(fullUrl) ? 'download' : 'window_open', fullUrl, '');
                return;
              }
            } catch (e) {}
            return origSubmit.apply(this, arguments);
          };
        }
      })();
    ''';
    try {
      controller.runJavaScript(js);
    } catch (_) {}
  }

  void _openInNewTab(String url, {String? groupId}) {
    final matchingGroups = groupId != null ? _groups.where((g) => g.id == groupId) : const <TabGroup>[];
    final TabGroup? group = matchingGroups.isNotEmpty ? matchingGroups.first : null;

    final newTab = BrowserTab(
      id: 'tab_${DateTime.now().millisecondsSinceEpoch}',
      title: url.isEmpty ? (_isSecretProfile ? 'Vault Home' : 'Start Page') : url,
      url: url,
      isSecret: _isSecretProfile,
      groupId: group?.id,
      groupName: group?.name,
      groupColorValue: group?.colorValue,
    );

    setState(() {
      _tabs.add(newTab);
      _activeTabIndex = _tabs.length - 1;
      _urlController.text = url;
    });

    _saveActiveProfileTabs();

    if (url.isNotEmpty) {
      _loadUrlInCurrentTab(url);
    }
  }

  void _createGroup(String name, int color) {
    final group = TabGroup(
      id: 'group_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      colorValue: color,
      isSecret: _isSecretProfile,
    );
    setState(() {
      _groups.add(group);
    });
    _saveActiveProfileTabs();
  }

  void _editGroup(String groupId, String newName, int newColor) {
    setState(() {
      final matching = _groups.where((x) => x.id == groupId);
      if (matching.isEmpty) return;
      final g = matching.first;
      g.name = newName;
      g.colorValue = newColor;
      for (final t in _tabs) {
        if (t.groupId == groupId) {
          t.groupName = newName;
          t.groupColorValue = newColor;
        }
      }
    });
    _saveActiveProfileTabs();
  }

  void _deleteGroup(String groupId) {
    setState(() {
      _groups.removeWhere((g) => g.id == groupId);
      for (final t in _tabs) {
        if (t.groupId == groupId) {
          t.groupId = null;
          t.groupName = null;
          t.groupColorValue = null;
        }
      }
    });
    _saveActiveProfileTabs();
  }

  void _moveTabToGroup(int tabIndex, String? targetGroupId) {
    setState(() {
      final tab = _tabs[tabIndex];
      if (targetGroupId == null) {
        tab.groupId = null;
        tab.groupName = null;
        tab.groupColorValue = null;
      } else {
        final g = _groups.firstWhere((x) => x.id == targetGroupId);
        tab.groupId = g.id;
        tab.groupName = g.name;
        tab.groupColorValue = g.colorValue;
      }
    });
    _saveActiveProfileTabs();
  }

  void _toggleDesktopMode() async {
    final tab = _currentTab;
    tab.isDesktopMode = !tab.isDesktopMode;
    const desktopAgent =
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
    const mobileAgent = '';

    await tab.controller?.setUserAgent(tab.isDesktopMode ? desktopAgent : mobileAgent);
    tab.controller?.reload();
    if (!mounted) return;
    setState(() {});
  }

  bool _isDownloadableUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final lower = url.toLowerCase();
    final path = uri.path.toLowerCase();

    // Google Drive & direct export/attachment URLs (have no file extension in URL)
    if (uri.host.contains('drive.usercontent.google.com') && path.contains('/download')) {
      return true;
    }
    if (uri.host.contains('drive.google.com') &&
        (uri.queryParameters['export'] == 'download' || path.endsWith('/uc'))) {
      if (uri.queryParameters['export'] == 'download') return true;
    }
    if (uri.host.contains('googleusercontent.com') && path.contains('/docs/securesc/')) {
      return true;
    }
    if (lower.contains('export=download') ||
        lower.contains('response-content-disposition=attachment')) {
      return true;
    }

    const extensions = [
      '.apk', '.zip', '.rar', '.7z', '.tar', '.gz',
      '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx',
      '.mp3', '.wav', '.flac', '.aac', '.ogg', '.m4a',
      '.mp4', '.mkv', '.avi', '.mov', '.webm',
      '.iso', '.dmg', '.exe', '.msi', '.epub',
      '.csv',
    ];

    for (final ext in extensions) {
      if (path.endsWith(ext) || path.contains('$ext?')) {
        return true;
      }
    }
    return false;
  }

  void _showDownloadConfirmDialog(
    String url, {
    String? customFileName,
    String? referer,
  }) {
    final fileName = customFileName ?? DownloadService.extractFileNameFromUrl(url);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _isSecretProfile ? const Color(0xFF161B22) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: _isSecretProfile
                ? Colors.cyanAccent.withValues(alpha: 0.25)
                : Colors.black.withValues(alpha: 0.08),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (_isSecretProfile ? Colors.cyanAccent : Colors.blueAccent)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.download_for_offline_rounded,
                color: _isSecretProfile ? Colors.cyanAccent : Colors.blueAccent,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Download File?',
              style: TextStyle(
                color: _isSecretProfile ? Colors.white : Colors.black87,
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
            Text(
              fileName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: _isSecretProfile ? Colors.cyanAccent : Colors.blueAccent,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Text(
              url,
              style: TextStyle(
                fontSize: 12,
                color: _isSecretProfile ? Colors.white54 : Colors.black54,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              'Save to: ${widget.storage.getDefaultDownloadPath()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: _isSecretProfile ? Colors.white38 : Colors.black45,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: _isSecretProfile ? Colors.white54 : Colors.black54),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              DownloadService().startDownload(
                url,
                customFileName: customFileName,
                referer: referer,
              );
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Download'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _isSecretProfile ? Colors.cyanAccent : Colors.blueAccent,
              foregroundColor: _isSecretProfile ? Colors.black : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  void _openDownloadsView() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DownloadsView(
          storage: widget.storage,
          isSecretProfile: _isSecretProfile,
        ),
      ),
    );
  }

  void _openSettingsView() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsView(
          storage: widget.storage,
          isSecretProfile: _isSecretProfile,
          onNavigate: (url) {
            _loadUrlInCurrentTab(url);
          },
          onWipeRamSession: _nukeSession,
          onKeepTabsChanged: () {
            if (_isSecretProfile) {
              _saveSecretTabsAndGroups();
            }
          },
        ),
      ),
    );
  }

  Future<void> _checkInitialLaunchActions() async {
    try {
      final openDl = await _platformChannel.invokeMethod<bool>('consumeOpenDownloadsFlag');
      if (openDl == true && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openDownloadsView();
        });
      }
      final initialUrl = await _platformChannel.invokeMethod<String>('getInitialUrl');
      if (initialUrl != null && initialUrl.trim().isNotEmpty) {
        _handleExternalIncomingUrl(initialUrl.trim());
      }
    } catch (_) {}
  }

  void _handleExternalIncomingUrl(String url) {
    if (!mounted) return;
    if (_tabs.isEmpty || _currentTab.isHome) {
      _loadUrlInCurrentTab(url);
    } else {
      _openInNewTab(url);
    }
  }

  void _openTabSwitcher() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TabSwitcherSheet(
        tabs: _tabs,
        groups: _groups,
        activeIndex: _activeTabIndex,
        isSecretProfile: _isSecretProfile,
        onSelectTab: (index) {
          setState(() {
            _activeTabIndex = index;
            _urlController.text = _currentTab.url;
          });
          if (!_currentTab.isHome && _currentTab.controller == null) {
            _loadUrlInCurrentTab(_currentTab.url);
          }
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
          _saveActiveProfileTabs();
          if (!_currentTab.isHome && _currentTab.controller == null) {
            _loadUrlInCurrentTab(_currentTab.url);
          }
        },
        onNewTab: () {
          _openInNewTab('');
        },
        onNewTabInGroup: (groupId) {
          _openInNewTab('', groupId: groupId);
        },
        onCreateGroup: (name, color) {
          _createGroup(name, color);
        },
        onEditGroup: (groupId, newName, newColor) {
          _editGroup(groupId, newName, newColor);
        },
        onDeleteGroup: (groupId) {
          _deleteGroup(groupId);
        },
        onMoveTabToGroup: (tabIndex, targetGroupId) {
          _moveTabToGroup(tabIndex, targetGroupId);
        },
        onCloseAll: () {
          _closeAllTabsInActiveProfile();
        },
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
            tab.title = isSecret ? 'Vault Home' : 'Start Page';
            _urlController.clear();
          });
          _saveActiveProfileTabs();
          return;
        }
        if (isSecret) {
          _lockVault();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: isSecret ? const Color(0xFF0D1117) : const Color(0xFFF8F9FA),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildAppBar(isSecret),

                  if (tab.isLoading)
                    LinearProgressIndicator(
                      value: tab.progress > 0 ? tab.progress : null,
                      backgroundColor: Colors.transparent,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isSecret ? Colors.cyanAccent : Colors.blueAccent,
                      ),
                      minHeight: 2.5,
                    ),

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
                              ))
                        : _buildWebViewContainer(tab),
                  ),

                  if (!tab.isHome) _buildBottomBar(isSecret),
                ],
              ),

              // Shared search & visited-URL suggestions from public browser
              if (_isUrlFocused)
                Positioned(
                  top: 58,
                  left: 12,
                  right: 12,
                  child: OmniboxSuggestionsOverlay(
                    query: _urlController.text,
                    isSecretProfile: isSecret,
                    onSelectSuggestion: (urlOrQuery, isDirectUrl) {
                      _urlFocusNode.unfocus();
                      if (isDirectUrl) {
                        _loadUrlInCurrentTab(urlOrQuery);
                      } else {
                        _onSearchOrNavigate(urlOrQuery);
                      }
                    },
                    onFillIn: (text) {
                      _urlController.text = text;
                      _urlController.selection = TextSelection.fromPosition(
                        TextPosition(offset: text.length),
                      );
                    },
                  ),
                ),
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
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.grey.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: isSecret
                  ? Colors.cyanAccent.withValues(alpha: 0.15)
                  : Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isSecret ? Icons.vpn_lock_rounded : Icons.public_rounded,
              size: 20,
              color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isSecret
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFFF1F3F5),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSecret
                      ? Colors.cyanAccent.withValues(alpha: 0.3)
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
                      onSubmitted: (query) {
                        _urlFocusNode.unfocus();
                        _onSearchOrNavigate(query);
                      },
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
                  if (isSecret && widget.vpnManager.isConnected)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF00E676).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.shield_rounded, color: Color(0xFF00E676), size: 12),
                          const SizedBox(width: 4),
                          Text(
                            widget.vpnManager.currentServer.flag,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ],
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

          ListenableBuilder(
            listenable: DownloadService(),
            builder: (context, _) {
              final activeCount = DownloadService().activeDownloadsCount;
              final totalCount = DownloadService().items.length;
              if (totalCount == 0 && activeCount == 0) return const SizedBox.shrink();

              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  onTap: _openDownloadsView,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: activeCount > 0
                          ? (isSecret ? Colors.cyanAccent : Colors.blueAccent)
                              .withValues(alpha: 0.15)
                          : Colors.transparent,
                      border: Border.all(
                        color: activeCount > 0
                            ? (isSecret ? Colors.cyanAccent : Colors.blueAccent)
                            : (isSecret ? Colors.white24 : Colors.grey.shade400),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          activeCount > 0 ? Icons.downloading_rounded : Icons.download_rounded,
                          size: 18,
                          color: activeCount > 0
                              ? (isSecret ? Colors.cyanAccent : Colors.blueAccent)
                              : (isSecret ? Colors.white70 : Colors.black87),
                        ),
                        if (activeCount > 0)
                          Positioned(
                            top: 2,
                            right: 2,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Color(0xFF00E676),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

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

          // Overflow 3-dot menu (History, Default Browser, Wipe RAM Session are inside Settings)
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: isSecret ? Colors.white70 : Colors.black87,
            ),
            color: isSecret ? const Color(0xFF161B22) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (val) {
              if (val == 'new_tab') _openInNewTab('');
              if (val == 'downloads') _openDownloadsView();
              if (val == 'desktop') _toggleDesktopMode();
              if (val == 'settings') _openSettingsView();
              if (val == 'lock') _lockVault();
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
                value: 'downloads',
                child: Row(
                  children: [
                    Icon(Icons.download_rounded,
                        color: isSecret ? Colors.cyanAccent : Colors.blueAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Downloads', style: TextStyle(color: textColor)),
                    ),
                    ListenableBuilder(
                      listenable: DownloadService(),
                      builder: (context, _) {
                        final active = DownloadService().activeDownloadsCount;
                        if (active == 0) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$active',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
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
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(
                      Icons.settings_rounded,
                      color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
                    ),
                    const SizedBox(width: 10),
                    Text('Settings', style: TextStyle(color: textColor)),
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebViewContainer(BrowserTab tab) {
    if (tab.hasDnsError) {
      return DnsErrorView(
        failedUrl: tab.lastDnsErrorUrl ?? tab.url,
        isSecretProfile: _isSecretProfile,
        vpnManager: widget.vpnManager,
        onRetry: () {
          setState(() {
            tab.hasDnsError = false;
          });
          _loadUrlInCurrentTab(tab.lastDnsErrorUrl ?? tab.url);
        },
        onGoHome: () {
          setState(() {
            tab.hasDnsError = false;
            tab.url = '';
            _urlController.clear();
          });
        },
      );
    }

    if (tab.controller == null) {
      return Center(
        child: CircularProgressIndicator(
          color: _isSecretProfile ? Colors.cyanAccent : Colors.blueAccent,
        ),
      );
    }

    return WebViewWidget(
      key: ValueKey('wv_${tab.id}_${tab.isSecret}'),
      controller: tab.controller!,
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
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.grey.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded),
            color: tab.canGoBack ? iconColor : disabledColor,
            onPressed: tab.canGoBack ? () => tab.controller?.goBack() : null,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded),
            color: tab.canGoForward ? iconColor : disabledColor,
            onPressed: tab.canGoForward ? () => tab.controller?.goForward() : null,
          ),
          IconButton(
            icon: const Icon(Icons.home_rounded),
            color: isSecret ? Colors.cyanAccent : Colors.blueAccent,
            onPressed: () {
              setState(() {
                tab.url = '';
                tab.title = isSecret ? 'Vault Home' : 'Start Page';
                _urlController.clear();
              });
              _saveActiveProfileTabs();
            },
          ),
          IconButton(
            icon: Icon(tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded),
            color: iconColor,
            onPressed: () {
              if (!tab.isLoading) {
                tab.controller?.reload();
              }
            },
          ),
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
