import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quick_link.dart';

class StealthStorageService {
  static const String _keyStealthPasscode = 'stealth_passcode_v1';
  static const String _keyPersonalizedLinks = 'secret_profile_quicklinks_v1';
  static const String _keyVpnServerId = 'secret_vpn_server_id_v1';
  static const String _keySearchEngine = 'search_engine_v1';

  static const String defaultPasscode = '#007';

  final SharedPreferences _prefs;

  StealthStorageService(this._prefs);

  static Future<StealthStorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StealthStorageService(prefs);
  }

  // Stealth Passcode
  String getStealthPasscode() {
    return _prefs.getString(_keyStealthPasscode) ?? defaultPasscode;
  }

  Future<bool> setStealthPasscode(String newCode) async {
    return await _prefs.setString(_keyStealthPasscode, newCode.trim());
  }

  bool verifyPasscode(String input) {
    final stored = getStealthPasscode().trim();
    final candidate = input.trim();
    if (candidate == stored) return true;

    // Also support default emergency codes if desired
    if (candidate == '#007' || candidate == '*#007#') return true;

    return false;
  }

  // Personalized Quicklinks for the Secret Instance
  List<QuickLink> getPersonalizedLinks() {
    final rawJson = _prefs.getString(_keyPersonalizedLinks);
    if (rawJson == null || rawJson.isEmpty) {
      return QuickLink.getDefaultLinks();
    }
    try {
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      return decoded
          .map((item) => QuickLink.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return QuickLink.getDefaultLinks();
    }
  }

  Future<bool> savePersonalizedLinks(List<QuickLink> links) async {
    final jsonList = links.map((e) => e.toJson()).toList();
    return await _prefs.setString(_keyPersonalizedLinks, jsonEncode(jsonList));
  }

  // VPN Preferred Server
  String getVpnServerId() {
    return _prefs.getString(_keyVpnServerId) ?? 'ch_zurich';
  }

  Future<bool> setVpnServerId(String serverId) async {
    return await _prefs.setString(_keyVpnServerId, serverId);
  }

  // Search Engine
  String getSearchEngine() {
    return _prefs.getString(_keySearchEngine) ?? 'DuckDuckGo';
  }

  Future<bool> setSearchEngine(String engine) async {
    return await _prefs.setString(_keySearchEngine, engine);
  }
}
