# SecretBrowser 🌐 🛡️

A dual-profile stealth private mobile browser for Android built with Flutter and Native Android Kotlin. Features zero-trace ephemeral memory storage, a native **VPN privacy tunnel** with global gateways, a stealth gatekeeper passcode mechanism, and a secret personalized home profile with an Earth wallpaper and customizable shortcuts.

---

## 🎯 Key Features & Requirements Met

| Requirement | Implementation Details |
| :--- | :--- |
| **Dual Instances (Decoy vs Secret)** | **Decoy Profile**: Clean, ordinary mobile browser ("Apex Browser"). No hints of secrets or VPN.<br>**Secret Profile**: High-tech vault HUD, Earth wallpaper, top-bar VPN toggle, and personalized weblinks. |
| **Stealth Password Gate** | Unlock the Secret Profile by typing the stealth passcode (`#007`, `*#007#`, or custom code) directly into the normal URL/search bar and pressing Enter/Go. Intercepts the query before navigation with zero history trace. Or long-press the browser emblem for 1.5s. |
| **Zero-Trace Privacy Policy** | **NEVER stores cache, cookies, or history**: WebViews run with `LOAD_NO_CACHE`, ephemeral RAM-only sessions, automatic cookie purging, and a native Android cache-directory wiper (`clearZeroTraceData`). No SQLite/disk history table. |
| **Integrated Stealth VPN** | Native Android `VpnService` (`SecretVpnService`) with top-bar toggle switch on the secret home tab. Live statistics (Virtual IP, Latency, Uptime, Bytes Transferred), encrypted DNS (Cloudflare DoH 1.1.1.1 & Quad9 9.9.9.9), and 6 global private bunker nodes (🇨🇭 Switzerland, 🇮🇸 Iceland, 🇩🇪 Germany, 🇯🇵 Japan, 🇺🇸 US, 🇸🇬 Singapore). |
| **Personalized Earth Profile** | High-definition Earth from space wallpaper (`assets/images/earth.jpg`) with acrylic glassmorphic HUD. |
| **Personalized Weblinks** | Default tiles: **Google** (`google.com`), **DuckDuckGo** (`duckduckgo.com`), **YouTube** (`youtube.com`), **Instagram** (`ig.com` / `instagram.com`), **X / Twitter** (`x.com`).<br>Includes **"+ Add Link"** modal to add unlimited custom links with custom icons and accent colors, plus long-press Edit/Delete. |
| **Full Browser Capabilities** | Multi-tab manager (tab switcher preview, individual close, close all), Desktop Mode switcher (User-Agent toggle), SSL lock security verification, progress bar, URL navigation, and DuckDuckGo/Google search integration. |
| **1-Tap Panic & Nuke** | Instant Panic Lock button returns immediately to decoy profile; "Nuke RAM" completely purges all open tabs, cookies, and cache in milliseconds. |

---

## 🏗️ Architecture & Project Structure

```
SecretBrowser/
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml          # Declares BIND_VPN_SERVICE and network permissions
│       └── kotlin/com/example/secret_browser/
│           ├── MainActivity.kt          # Flutter MethodChannel for VPN & system cache wipe
│           └── SecretVpnService.kt      # Android VpnService implementation (TUN tunnel interface)
├── assets/
│   └── images/
│       └── earth.jpg                    # High-definition Earth wallpaper (1080x810)
├── lib/
│   ├── main.dart                        # App entry point & theme initialization
│   ├── models/
│   │   ├── browser_tab.dart             # Ephemeral RAM tab model
│   │   ├── quick_link.dart              # Personalized shortcuts model & defaults
│   │   └── vpn_server.dart              # VPN server nodes with latency & flags
│   ├── services/
│   │   ├── stealth_storage_service.dart # Encrypted storage for passcode & bookmarks only
│   │   ├── vpn_service.dart             # VPN state manager & MethodChannel bridge
│   │   └── zero_trace_manager.dart      # Memory wiper & cookie purger
│   └── views/
│       ├── browser_screen.dart          # Master browser screen & stealth gatekeeper
│       ├── normal_home_view.dart        # Decoy normal browser start page
│       ├── secret_home_view.dart        # Secret Earth profile with top VPN & links
│       ├── vpn_modal.dart               # Full VPN HUD & server switcher
│       ├── tab_switcher_dialog.dart     # Multi-tab switcher preview drawer
│       ├── stealth_passcode_dialog.dart # Passcode manager dialog
│       └── add_edit_link_dialog.dart    # Add/edit personalized shortcuts
└── test/
    └── widget_test.dart                 # Verification tests for passcode, links & decoy UI
```

---

## 🔒 How the Stealth Gate Works

```
                        ┌────────────────────────────────────┐
                        │       Normal Decoy Browser         │
                        │       ("Apex Web Browser")         │
                        └─────────────────┬──────────────────┘
                                          │
                  User types query into the URL / Search bar
                                          │
                     ┌────────────────────┴────────────────────┐
                     ▼                                         ▼
            Standard query or URL                      Stealth Passcode
        (e.g., "cats" or "github.com")              (e.g., "#007" or "*#007#")
                     │                                         │
            Opens ephemeral tab                                │
           with LOAD_NO_CACHE                                  │
                     │                                         ▼
                     │                        ┌─────────────────────────────────┐
                     │                        │    Stealth Gate Intercepted!    │
                     │                        │   (No search query executed)    │
                     │                        │    Haptic & Vault Transition    │
                     │                        └────────────────┬────────────────┘
                     │                                         │
                     │                                         ▼
                     │                        ┌─────────────────────────────────┐
                     │                        │     SECRET VAULT INSTANCE       │
                     │                        │  • High-Res Earth Wallpaper     │
                     │                        │  • Top-Bar VPN Switcher         │
                     │                        │  • Google, DDG, YouTube, IG, X  │
                     │                        │  • Custom Links Manager         │
                     │                        └────────────────┬────────────────┘
                     │                                         │
                     └────────────────◄────────────────────────┘
                                   Tap "Panic Lock"
                               (Wipes RAM & closes Vault)
```

1. **URL Bar Stealth Trigger**:
   - In the normal browser, enter `#007` (or your custom passcode) into the URL/search bar and tap Enter / Go.
   - The browser automatically intercepts the code without executing any web request or search query.
   - The app transitions to the **Secret Vault Instance**!
2. **Discreet Emblem Gesture**:
   - Long-press the blue browser shield/emblem in the normal browser for 1.5 seconds.
   - A subtle PIN entry dialog will appear allowing you to enter your passcode directly.
3. **Panic / Quick Lock**:
   - Whenever you need to exit the secret vault, tap the red lock icon in the top bar.
   - All secret tabs and memory traces are instantly cleared and the app reverts back to the decoy browser.

---

## 🚀 Building & Running

### 1. Pre-built Debug APK
The compiled debug APK is located at:
```
build/app/outputs/apk/debug/app-debug.apk
```

### 2. Install to Connected Android Device
To install and run directly on your connected Android phone:
```powershell
flutter run -d AQTWNN8DWSMNG6KJ
```

### 3. Build Release APK
```powershell
flutter build apk --release
```

### 4. Run Automated Tests
```powershell
flutter test
```
All unit and widget tests pass:
- Stealth passcode verification logic
- Personalized default links verification (Google, DuckDuckGo, YouTube, Instagram, X/Twitter)
- Initial decoy normal browser rendering check
