import 'package:flutter/foundation.dart';

class HistoryItem {
  final String id;
  final String url;
  final String title;
  final DateTime timestamp;

  HistoryItem({
    required this.id,
    required this.url,
    required this.title,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'title': title,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
        id: json['id'] as String? ?? UniqueKey().toString(),
        url: json['url'] as String? ?? '',
        title: json['title'] as String? ?? 'Untitled',
        timestamp: json['timestamp'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int)
            : DateTime.now(),
      );
}

class SearchQueryItem {
  final String query;
  final DateTime timestamp;

  SearchQueryItem({
    required this.query,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'query': query,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory SearchQueryItem.fromJson(Map<String, dynamic> json) => SearchQueryItem(
        query: json['query'] as String? ?? '',
        timestamp: json['timestamp'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int)
            : DateTime.now(),
      );
}

class BrowserSuggestion {
  final String text;
  final String? subtitle;
  final String? url;
  final bool isSearchQuery;

  BrowserSuggestion({
    required this.text,
    this.subtitle,
    this.url,
    required this.isSearchQuery,
  });
}
