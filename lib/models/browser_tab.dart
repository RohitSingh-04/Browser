import 'package:webview_flutter/webview_flutter.dart';

class BrowserTab {
  final String id;
  String title;
  String url;
  final bool isSecret;
  bool isDesktopMode;
  double progress;
  bool isLoading;
  bool canGoBack;
  bool canGoForward;
  WebViewController? controller;

  BrowserTab({
    required this.id,
    this.title = 'New Tab',
    this.url = '',
    required this.isSecret,
    this.isDesktopMode = false,
    this.progress = 0.0,
    this.isLoading = false,
    this.canGoBack = false,
    this.canGoForward = false,
    this.controller,
  });

  bool get isHome => url.trim().isEmpty;
}
