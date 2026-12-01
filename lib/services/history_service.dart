import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/history_item.dart';
import 'stealth_storage_service.dart';

class HistoryService extends ChangeNotifier {
  static final HistoryService _instance = HistoryService._internal();
  factory HistoryService() => _instance;
  HistoryService._internal();

  StealthStorageService? _storage;
  final List<HistoryItem> _historyItems = [];
  final List<SearchQueryItem> _searchQueries = [];

  List<HistoryItem> get historyItems => List.unmodifiable(_historyItems);
  List<SearchQueryItem> get searchQueries => List.unmodifiable(_searchQueries);

  void init(StealthStorageService storage) {
    _storage = storage;
    _loadHistory();
    _loadSearchHistory();
  }

  void _loadHistory() {
    final raw = _storage?.getHistoryJson();
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _historyItems.clear();
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          _historyItems.add(HistoryItem.fromJson(item));
        }
      }
      _historyItems.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (e) {
      debugPrint('Error loading history: $e');
    }
  }

  void _loadSearchHistory() {
    final raw = _storage?.getSearchHistoryJson();
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _searchQueries.clear();
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          _searchQueries.add(SearchQueryItem.fromJson(item));
        }
      }
      _searchQueries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (e) {
      debugPrint('Error loading search history: $e');
    }
  }

  Future<void> _saveHistory() async {
    if (_storage == null) return;
    final jsonList = _historyItems.map((h) => h.toJson()).toList();
    await _storage!.setHistoryJson(jsonEncode(jsonList));
  }

  Future<void> _saveSearchHistory() async {
    if (_storage == null) return;
    final jsonList = _searchQueries.map((s) => s.toJson()).toList();
    await _storage!.setSearchHistoryJson(jsonEncode(jsonList));
  }

  /// Add a visited web page.
  /// Strictly rejected if [isSecret] is true to guarantee zero trace for the private browser.
  void addPageVisit({
    required String url,
    required String title,
    required bool isSecret,
  }) {
    if (isSecret) return; // Never record private browser history

    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty ||
        cleanUrl.startsWith('vault://') ||
        cleanUrl.startsWith('home://') ||
        cleanUrl == 'about:blank') {
      return;
    }

    // Deduplicate consecutive visits to identical URL within 5 seconds
    if (_historyItems.isNotEmpty &&
        _historyItems.first.url == cleanUrl &&
        DateTime.now().difference(_historyItems.first.timestamp).inSeconds < 5) {
      return;
    }

    // Remove any identical URL to move it to the top
    _historyItems.removeWhere((item) => item.url == cleanUrl);

    final cleanTitle = title.trim().isEmpty ? cleanUrl : title.trim();
    _historyItems.insert(
      0,
      HistoryItem(
        id: 'hist_${DateTime.now().millisecondsSinceEpoch}',
        url: cleanUrl,
        title: cleanTitle,
        timestamp: DateTime.now(),
      ),
    );

    // Limit to 500 items to preserve speed
    if (_historyItems.length > 500) {
      _historyItems.removeRange(500, _historyItems.length);
    }

    _saveHistory();
    notifyListeners();
  }

  /// Add a search query.
  /// Strictly rejected if [isSecret] is true.
  void addSearchQuery({
    required String query,
    required bool isSecret,
  }) {
    if (isSecret) return; // Never record private queries

    final clean = query.trim();
    if (clean.isEmpty) return;

    // Do not save URLs as search queries
    if (clean.startsWith('http://') ||
        clean.startsWith('https://') ||
        clean.contains('.com') ||
        clean.contains('.org') ||
        clean.contains('.net') ||
        clean.contains('.io') ||
        clean.contains('.app')) {
      return;
    }

    // Do not save stealth passcodes as search queries!
    if (clean.startsWith('#') || clean.startsWith('*#')) {
      return;
    }

    _searchQueries.removeWhere((s) => s.query.toLowerCase() == clean.toLowerCase());
    _searchQueries.insert(
      0,
      SearchQueryItem(query: clean, timestamp: DateTime.now()),
    );

    if (_searchQueries.length > 100) {
      _searchQueries.removeRange(100, _searchQueries.length);
    }

    _saveSearchHistory();
    notifyListeners();
  }

  /// Delete a single history item by id
  void deleteHistoryItem(String id) {
    _historyItems.removeWhere((item) => item.id == id);
    _saveHistory();
    notifyListeners();
  }

  /// Delete selected history items
  void deleteSelectedHistoryItems(Set<String> ids) {
    _historyItems.removeWhere((item) => ids.contains(item.id));
    _saveHistory();
    notifyListeners();
  }

  /// Clear all browsing history and search history
  void clearAllHistory() {
    _historyItems.clear();
    _searchQueries.clear();
    _saveHistory();
    _saveSearchHistory();
    notifyListeners();
  }

  /// Returns autocomplete suggestions based on public browser search and page history.
  /// Shared by both public and private browser omniboxes.
  List<BrowserSuggestion> getSuggestions(String rawInput) {
    final query = rawInput.trim().toLowerCase();
    final List<BrowserSuggestion> results = [];

    if (query.isEmpty) {
      // Return recent search queries
      for (final s in _searchQueries.take(6)) {
        results.add(
          BrowserSuggestion(
            text: s.query,
            isSearchQuery: true,
          ),
        );
      }
      return results;
    }

    // 1. Matching search queries
    for (final s in _searchQueries) {
      if (s.query.toLowerCase().contains(query)) {
        results.add(
          BrowserSuggestion(
            text: s.query,
            isSearchQuery: true,
          ),
        );
        if (results.length >= 4) break;
      }
    }

    // 2. Matching visited URLs/titles
    int urlCount = 0;
    for (final h in _historyItems) {
      if (h.url.toLowerCase().contains(query) || h.title.toLowerCase().contains(query)) {
        results.add(
          BrowserSuggestion(
            text: h.title,
            subtitle: h.url,
            url: h.url,
            isSearchQuery: false,
          ),
        );
        urlCount++;
        if (urlCount >= 4) break;
      }
    }

    return results;
  }
}
