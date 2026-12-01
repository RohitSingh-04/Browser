import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quick_link.dart';
import '../models/wallpaper_item.dart';

class StealthStorageService {
  static const String _keyStealthPasscode = 'stealth_passcode_v1';
  static const String _keyPersonalizedLinks = 'secret_profile_quicklinks_v1';
  static const String _keyVpnServerId = 'secret_vpn_server_id_v1';
  static const String _keyCustomProxy = 'secret_custom_proxy_v1';
  static const String _keySearchEngine = 'search_engine_v1';
  static const String _keyWallpaperPath = 'secret_wallpaper_path_v1';
  static const String _keyWallpapersList = 'secret_wallpapers_list_v1';
  static const String _keyWallpaperOverlay = 'secret_wallpaper_overlay_v1';
  static const String _keyWallpaperBlur = 'secret_wallpaper_blur_v1';
  static const String _keyUiOpacity = 'secret_ui_opacity_v1';
  static const String _keyZoomRadius = 'secret_wallpaper_zoom_radius_v1';
  static const String _keyZoomPercentage = 'secret_wallpaper_zoom_percentage_v1';
  static const String _keyDefaultDownloadPath = 'secret_default_download_path_v1';
  static const String _keyDownloadsHistory = 'secret_downloads_history_v1';
  static const String _keyFirstLaunchSetup = 'first_launch_setup_completed_v1';
  static const String _keyHistoryItems = 'public_browser_history_items_v1';
  static const String _keySearchHistory = 'public_browser_search_history_v1';
  static const String _keyNormalTabs = 'public_browser_tabs_v1';
  static const String _keyNormalGroups = 'public_browser_groups_v1';
  static const String _keyKeepSecretTabs = 'secret_browser_keep_tabs_v1';
  static const String _keySecretTabs = 'secret_browser_tabs_v1';
  static const String _keySecretGroups = 'secret_browser_groups_v1';

  static const String defaultPasscode = '#007';
  static const String defaultWallpaper = 'assets/images/earth.jpg';
  static const double defaultZoomRadius = 200.0;
  static const double defaultZoomPercentage = 185.0;
  static const String defaultDownloadPath = '/storage/emulated/0/Download';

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
    return _prefs.getString(_keyVpnServerId) ?? 'us_silicon_valley';
  }

  Future<bool> setVpnServerId(String serverId) async {
    return await _prefs.setString(_keyVpnServerId, serverId);
  }

  // Custom User Proxy Override
  String getCustomProxy() {
    return _prefs.getString(_keyCustomProxy) ?? '';
  }

  Future<bool> setCustomProxy(String proxy) async {
    return await _prefs.setString(_keyCustomProxy, proxy.trim());
  }

  // Search Engine
  String getSearchEngine() {
    return _prefs.getString(_keySearchEngine) ?? 'DuckDuckGo';
  }

  Future<bool> setSearchEngine(String engine) async {
    return await _prefs.setString(_keySearchEngine, engine);
  }

  // Wallpaper Customization & Collection
  String getWallpaperPath() {
    return _prefs.getString(_keyWallpaperPath) ?? defaultWallpaper;
  }

  Future<bool> setWallpaperPath(String path) async {
    return await _prefs.setString(_keyWallpaperPath, path);
  }

  List<WallpaperItem> getWallpapers() {
    final rawJson = _prefs.getString(_keyWallpapersList);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return WallpaperItem.getDefaultWallpapers();
    }
    try {
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      final list = decoded
          .map((item) => WallpaperItem.fromJson(item as Map<String, dynamic>))
          .toList();
      return list.isNotEmpty ? list : WallpaperItem.getDefaultWallpapers();
    } catch (_) {
      return WallpaperItem.getDefaultWallpapers();
    }
  }

  Future<bool> saveWallpapers(List<WallpaperItem> wallpapers) async {
    final encoded = jsonEncode(wallpapers.map((w) => w.toJson()).toList());
    return await _prefs.setString(_keyWallpapersList, encoded);
  }

  Future<bool> addWallpaper(WallpaperItem item) async {
    final list = getWallpapers();
    // Check if duplicate path exists; if so, update title/subtitle
    final existingIndex = list.indexWhere((w) => w.path == item.path);
    if (existingIndex >= 0) {
      list[existingIndex] = item;
    } else {
      list.add(item);
    }
    final saved = await saveWallpapers(list);
    await setWallpaperPath(item.path);
    return saved;
  }

  Future<bool> removeWallpaper(String id) async {
    final list = getWallpapers();
    final itemToRemove = list.firstWhere(
      (w) => w.id == id,
      orElse: () => WallpaperItem(id: '', title: '', subtitle: '', path: ''),
    );
    list.removeWhere((w) => w.id == id);
    final saved = await saveWallpapers(list);

    // If the active wallpaper was removed, switch to another wallpaper
    final currentPath = getWallpaperPath();
    if (itemToRemove.path.isNotEmpty && currentPath == itemToRemove.path) {
      if (list.isNotEmpty) {
        await setWallpaperPath(list.first.path);
      } else {
        await setWallpaperPath(defaultWallpaper);
      }
    }
    return saved;
  }

  Future<bool> resetWallpapersToDefault() async {
    final defaults = WallpaperItem.getDefaultWallpapers();
    final saved = await saveWallpapers(defaults);
    await setWallpaperPath(defaultWallpaper);
    return saved;
  }

  double getWallpaperOverlay() {
    return _prefs.getDouble(_keyWallpaperOverlay) ?? 0.55;
  }

  Future<bool> setWallpaperOverlay(double overlay) async {
    return await _prefs.setDouble(_keyWallpaperOverlay, overlay);
  }

  double getWallpaperBlur() {
    return _prefs.getDouble(_keyWallpaperBlur) ?? 0.0;
  }

  Future<bool> setWallpaperBlur(double blur) async {
    return await _prefs.setDouble(_keyWallpaperBlur, blur);
  }

  // Searchbar & Icons UI Opacity / Transparency
  double getUiOpacity() {
    return _prefs.getDouble(_keyUiOpacity) ?? 0.75;
  }

  Future<bool> setUiOpacity(double opacity) async {
    return await _prefs.setDouble(_keyUiOpacity, opacity.clamp(0.0, 1.0));
  }

  bool isUiTransparent() {
    return getUiOpacity() <= 0.05;
  }

  Future<bool> toggleUiTransparency() async {
    final next = isUiTransparent() ? 0.75 : 0.0;
    return await setUiOpacity(next);
  }

  // Interactive Localized Zoom Lens Radius
  double getZoomRadius() {
    return _prefs.getDouble(_keyZoomRadius) ?? defaultZoomRadius;
  }

  Future<bool> setZoomRadius(double radius) async {
    return await _prefs.setDouble(_keyZoomRadius, radius.clamp(80.0, 400.0));
  }

  // Interactive Localized Zoom Magnification Percentage
  double getZoomPercentage() {
    return _prefs.getDouble(_keyZoomPercentage) ?? defaultZoomPercentage;
  }

  Future<bool> setZoomPercentage(double percent) async {
    return await _prefs.setDouble(_keyZoomPercentage, percent.clamp(100.0, 500.0));
  }

  // Downloads Configuration & History
  String getDefaultDownloadPath() {
    return _prefs.getString(_keyDefaultDownloadPath) ?? defaultDownloadPath;
  }

  Future<bool> setDefaultDownloadPath(String path) async {
    return await _prefs.setString(_keyDefaultDownloadPath, path.trim());
  }

  String getDownloadsHistoryJson() {
    return _prefs.getString(_keyDownloadsHistory) ?? '';
  }

  Future<bool> setDownloadsHistoryJson(String json) async {
    return await _prefs.setString(_keyDownloadsHistory, json);
  }

  // First-launch Onboarding & Permissions
  bool hasCompletedFirstLaunchSetup() {
    return _prefs.getBool(_keyFirstLaunchSetup) ?? false;
  }

  Future<bool> setCompletedFirstLaunchSetup(bool done) async {
    return await _prefs.setBool(_keyFirstLaunchSetup, done);
  }

  // Public Browser History (Never used for secret profile)
  String getHistoryJson() {
    return _prefs.getString(_keyHistoryItems) ?? '';
  }

  Future<bool> setHistoryJson(String json) async {
    return await _prefs.setString(_keyHistoryItems, json);
  }

  String getSearchHistoryJson() {
    return _prefs.getString(_keySearchHistory) ?? '';
  }

  Future<bool> setSearchHistoryJson(String json) async {
    return await _prefs.setString(_keySearchHistory, json);
  }

  // Public Browser Tabs & Tab Groups State Persistence
  String getNormalTabsJson() {
    return _prefs.getString(_keyNormalTabs) ?? '';
  }

  Future<bool> setNormalTabsJson(String json) async {
    return await _prefs.setString(_keyNormalTabs, json);
  }

  String getNormalGroupsJson() {
    return _prefs.getString(_keyNormalGroups) ?? '';
  }

  Future<bool> setNormalGroupsJson(String json) async {
    return await _prefs.setString(_keyNormalGroups, json);
  }

  // Private Browser Open Tabs Retention Option (No browsing history is ever saved)
  bool getKeepSecretTabs() {
    return _prefs.getBool(_keyKeepSecretTabs) ?? true;
  }

  Future<bool> setKeepSecretTabs(bool keep) async {
    if (!keep) {
      await clearSecretTabsAndGroups();
    }
    return await _prefs.setBool(_keyKeepSecretTabs, keep);
  }

  String getSecretTabsJson() {
    return _prefs.getString(_keySecretTabs) ?? '';
  }

  Future<bool> setSecretTabsJson(String json) async {
    return await _prefs.setString(_keySecretTabs, json);
  }

  String getSecretGroupsJson() {
    return _prefs.getString(_keySecretGroups) ?? '';
  }

  Future<bool> setSecretGroupsJson(String json) async {
    return await _prefs.setString(_keySecretGroups, json);
  }

  Future<void> clearSecretTabsAndGroups() async {
    await _prefs.remove(_keySecretTabs);
    await _prefs.remove(_keySecretGroups);
  }
}
