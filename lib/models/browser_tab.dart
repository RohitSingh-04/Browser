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
  String? targetCloakedUrl;
  bool isCloakedSession;
  bool hasDnsError;
  String? lastDnsErrorUrl;
  String? groupId;
  String? groupName;
  int? groupColorValue;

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
    this.targetCloakedUrl,
    this.isCloakedSession = false,
    this.hasDnsError = false,
    this.lastDnsErrorUrl,
    this.groupId,
    this.groupName,
    this.groupColorValue,
  });

  bool get isHome => url.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'isSecret': isSecret,
        'isDesktopMode': isDesktopMode,
        'groupId': groupId,
        'groupName': groupName,
        'groupColorValue': groupColorValue,
      };

  factory BrowserTab.fromJson(Map<String, dynamic> json) => BrowserTab(
        id: json['id'] as String? ?? 'tab_${DateTime.now().millisecondsSinceEpoch}',
        title: json['title'] as String? ?? 'Start Page',
        url: json['url'] as String? ?? '',
        isSecret: json['isSecret'] as bool? ?? false,
        isDesktopMode: json['isDesktopMode'] as bool? ?? false,
        groupId: json['groupId'] as String?,
        groupName: json['groupName'] as String?,
        groupColorValue: json['groupColorValue'] as int?,
      );
}
