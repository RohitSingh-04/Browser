# Browser

A lightweight, dual-profile Android mobile browser built with **Flutter** and **Native Android Kotlin**. It runs as a full-featured everyday web browser (`Browser`) with tab groups, download manager, live Android notification progress, search history, and system default-browser integration—while concealing a passcode-gated **Secret Vault** mode with ephemeral RAM sessions, built-in VPN/proxy routing, customizable interactive Earth/space wallpapers, and zero-trace wiping.

Repository: `https://github.com/RohitSingh-04/Browser`  
Usage & Settings Guide: [docs/USAGE.md](docs/USAGE.md)

---

## Screenshots

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/public_home.png" width="220" alt="Public Browser Home" /><br />
      <sub><b>Public Browser Home</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/secret_vault.png" width="220" alt="Secret Vault Mode" /><br />
      <sub><b>Secret Vault Mode</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/tab_groups.png" width="220" alt="Tabs and Tab Groups" /><br />
      <sub><b>Tabs &amp; Tab Groups</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/downloads.png" width="220" alt="Download Manager" /><br />
      <sub><b>Download Manager</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/settings.png" width="220" alt="Settings and Permissions" /><br />
      <sub><b>Settings &amp; Permissions</b></sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/permissions_setup.png" width="220" alt="Onboarding Permissions Setup" /><br />
      <sub><b>Onboarding Permissions</b></sub>
    </td>
  </tr>
</table>

---

## Key Features

### Dual-Profile Architecture
- **Public Browser**: Standard light-themed web browser with persistent tabs, tab groups, search/browsing history, and omnibox search suggestions.
- **Secret Vault (Passcode-Gated)**: Unlocked silently by typing the stealth passcode (default `#007` or `*#007#`, customizable) into the URL/search bar without triggering any search request or saving to history.
- **Configurable Vault Tab Retention**: Choose in **Settings → Keep Open Tabs** whether open private tabs and groups stay across vault locks/restarts—browsing and search history are **never** saved in Vault mode.

### Tabs, Tab Groups & Context Menus
- **Tab Groups**: Create color-coded tab groups, move tabs between groups, open new tabs directly inside a group, and delete individual or all tabs & groups in both profiles.
- **Long-Press Context Menus**: Long-pressing inside web pages detects links, images, and audio/video elements with actions to:
  - Open link / image / media in a new tab or directly inside a chosen tab group
  - Download image or media
  - Copy link, image, or media URL

### Download Manager & System Notifications
- **Full Download Center**: Track active, paused, and completed downloads with speed metrics, progress bars, pause/resume, cancel, retry, custom download URL input, and configurable save directory.
- **Native Download Notifications & APK Installs**: Displays live Android notification progress bars and completion/failure alerts; tapping a completed file (including `.apk` packages once **Install Unknown Apps** is allowed) opens or installs it directly via Android `FileProvider`.
- **Google Drive & Attachment Support**: Intercepts `window.open`, `target="_blank"`, `download` links, `blob:`/`data:` payloads, WebView cookies across redirects, `Content-Disposition` filenames, and Google Drive confirmation pages.

### History, Omnibox Suggestions & Settings
- **Public History Manager**: Search visited pages, multi-select to delete specific items, or clear all history (strictly disabled in Secret Vault).
- **Shared Omnibox Suggestions**: Both Public and Private URL bars suggest matching queries and pages from Public browsing history without writing Private activity back.
- **Unified Settings Screen**: Access History (Public only), Keep Open Tabs toggle (Private only), Wipe RAM Session, Default Browser setup, Default Download Location, Search Engine (`DuckDuckGo` / `Google`), and Android Permissions (Notifications, Files/Storage, Network, Install Unknown Apps).

### Privacy, VPN Gate & Native Android Integration
- **Android Default Browser Support**: Registers `http`/`https` `BROWSABLE` intent filters, supports Android `RoleManager.ROLE_BROWSER`, opens "Open by default" settings, and handles incoming external links.
- **Native VPN & Proxy Routing**: `SecretVpnService` (`VpnService`) with `ProxyController` WebView routing across global gateways (US Silicon Valley, Zurich, Berlin, Paris, Brussels, New York, Singapore) or custom user proxies, plus automatic disconnection on lock, backgrounding, or task removal.
- **Interactive Wallpaper Vault HUD**: Built-in wallpapers (`earth.jpg`, `earth_night.jpg`, `deep_space.jpg`) plus custom URL/local wallpapers, localized zoom lens, blur, darkness overlay, UI transparency slider, and customizable Quick Links.
- **Modern In-App Dialogs & Offline View**: Custom Material dialogs for JavaScript `alert()`, `confirm()`, `prompt()`, HTTP authentication, and WebView site permissions, plus a clean technical **No Internet** fallback view for offline errors.

---

## Project Structure

```text
Browser/
├── android/
│   └── app/
│       ├── build.gradle.kts                     # Android build & release signing config
│       └── src/main/
│           ├── AndroidManifest.xml              # Browser intent filters, permissions & FileProvider
│           ├── res/xml/                         # Network security config & FileProvider paths
│           └── kotlin/com/example/secret_browser/
│               ├── MainActivity.kt              # MethodChannel bridge (notifications, cookies, permissions, role, files)
│               └── SecretVpnService.kt          # Native Android VpnService tunnel
├── assets/images/
│   ├── earth.jpg
│   ├── earth_night.jpg
│   └── deep_space.jpg
├── lib/
│   ├── main.dart                                # App entry point, Material 3 light/dark themes
│   ├── models/
│   │   ├── browser_tab.dart                     # Tab & group membership model
│   │   ├── download_item.dart                   # Download state & formatting model
│   │   ├── history_item.dart                    # History, search query & suggestion models
│   │   ├── quick_link.dart                      # Vault quick link shortcuts
│   │   ├── tab_group.dart                       # Color-coded tab group model
│   │   ├── vpn_server.dart                      # Gateway node definitions
│   │   └── wallpaper_item.dart                  # Built-in & custom wallpaper metadata
│   ├── services/
│   │   ├── dns_resolver_service.dart            # DoH diagnostics helper
│   │   ├── download_service.dart                # Resumable HTTP downloader, cookies, Drive & notifications
│   │   ├── history_service.dart                 # Public-only history & shared omnibox suggestions
│   │   ├── ip_locator_page.dart                 # Local IP status page generator
│   │   ├── stealth_storage_service.dart         # SharedPreferences persistence layer
│   │   ├── vpn_service.dart                     # VPN state manager & MethodChannel client
│   │   └── zero_trace_manager.dart              # Cookie, cache & WebStorage trace wiper
│   └── views/
│       ├── browser_screen.dart                  # Main dual-profile browser shell & WebView hooks
│       ├── normal_home_view.dart                # Public home start page
│       ├── secret_home_view.dart                # Vault home HUD with interactive wallpaper
│       ├── settings_view.dart                   # Unified settings screen
│       ├── tab_switcher_dialog.dart             # Grouped tab switcher sheet
│       ├── downloads_view.dart                  # Downloads manager screen
│       ├── download_settings_dialog.dart        # Default download path dialog
│       ├── history_view.dart                    # History search & selective deletion UI
│       ├── omnibox_suggestions_overlay.dart     # URL/search autocomplete dropdown
│       ├── web_context_menu_sheet.dart          # Long-press link/image/media bottom sheet
│       ├── modern_browser_dialogs.dart          # JS alert/confirm/prompt, auth & permission dialogs
│       ├── default_browser_dialog.dart          # System default browser role dialog
│       ├── first_launch_permission_dialog.dart  # First-run Files, Network, Notifications & APK install setup
│       ├── dns_error_view.dart                  # Offline / "No Internet" technical fallback view
│       ├── vpn_modal.dart                       # VPN gateway switcher & custom proxy modal
│       ├── wallpaper_dialog.dart                # Wallpaper & HUD customization dialog
│       ├── stealth_passcode_dialog.dart         # Passcode configuration dialog
│       └── add_edit_link_dialog.dart            # Quick link editor dialog
└── test/
    └── widget_test.dart
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`3.x`, Dart `^3.11.4`)
- Android SDK & Java JDK

### Clone & Install Dependencies
```bash
git clone https://github.com/RohitSingh-04/Browser.git
cd Browser
flutter pub get
```

### Run on a Connected Android Device
```bash
flutter run
```

### Static Analysis & Tests
```bash
flutter analyze
flutter test
```

---

## Production Signing & Release Build

Release builds read signing credentials from `android/key.properties` (excluded from Git via `.gitignore`):

```properties
storePassword=<your-store-password>
keyPassword=<your-key-password>
keyAlias=upload
storeFile=upload-keystore.jks
```

Place your keystore at `android/app/upload-keystore.jks`, then build:

```bash
# Split ARM64 release APK
flutter build apk --release --target-platform android-arm64 --split-per-abi --no-tree-shake-icons

# Universal release APK
flutter build apk --release --no-tree-shake-icons

# Play Store App Bundle (.aab)
flutter build appbundle --release --no-tree-shake-icons
```

*(If `android/key.properties` is not present, `android/app/build.gradle.kts` falls back to debug signing so local builds continue to work.)*

---

## Versioning & Future Updates

This project manages both `versionName` and `versionCode` from [`pubspec.yaml`](pubspec.yaml) (Gradle reads `flutter.versionName` and `flutter.versionCode` automatically in `android/app/build.gradle.kts`):

```yaml
# pubspec.yaml
version: 1.0.1+2
#        │ │ │ └─ versionCode (Android build number: MUST increase on every update, e.g. 2 → 3 → 4)
#        └─┴─┴─── versionName (User-visible version, e.g. v1.0.1 → v1.0.2 → v1.1.0)
```

### How to Bump Version for a New Release
1. Edit line 4 of `pubspec.yaml`:
   - Patch fix: `1.0.1+2` → `1.0.2+3`
   - New feature: `1.0.2+3` → `1.1.0+4`
   - Major release: `1.1.0+4` → `2.0.0+5`
2. *(Optional one-off override via CLI without editing `pubspec.yaml`)*:
   ```bash
   flutter build apk --release --build-name=1.0.2 --build-number=3 --no-tree-shake-icons
   ```
3. Run `flutter pub get` (or `flutter build apk`) so `android/local.properties` syncs the new `flutter.versionName` and `flutter.versionCode`.
4. Always sign update builds with the **same** `android/app/upload-keystore.jks` so Android allows in-place upgrades without uninstalling.

---

## Disclaimer

This application is intended for personal privacy, UI engineering, and Android browser development purposes.
