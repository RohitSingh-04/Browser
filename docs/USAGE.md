# Browser Usage & Feature Guide

This guide explains how to use **Browser**, unlock and configure **Secret Mode (Vault)**, manage tabs and groups, use the download manager, and configure every option inside **Settings**.

---

## Table of Contents
1. [First Launch & Permissions Setup](#1-first-launch--permissions-setup)
2. [Public (Normal) Browser](#2-public-normal-browser)
3. [How to Access & Exit Secret Mode (Vault)](#3-how-to-access--exit-secret-mode-vault)
4. [Secret Vault Controls, VPN & Interactive Wallpaper](#4-secret-vault-controls-vpn--interactive-wallpaper)
5. [Tabs & Tab Groups](#5-tabs--tab-groups)
6. [Long-Press Context Menus](#6-long-press-context-menus)
7. [Downloads, Live Notifications & Google Drive Support](#7-downloads-live-notifications--google-drive-support)
8. [Settings Reference](#8-settings-reference)
9. [Offline View & Modern Web Dialogs](#9-offline-view--modern-web-dialogs)

---

## 1. First Launch & Permissions Setup

When opening the app for the first time (or when any required system permission is missing), the **Permissions Setup** dialog appears with three status cards:

1. **Internet / Network Access**
   - Detects whether system Wi-Fi or mobile data is restricted for the app (including OEM network toggles on ColorOS / OxygenOS).
   - If shown as **Disabled**, tap **Enable Network in Settings** to open the device's app network controls.
2. **Files & Downloads Permission**
   - Required to save downloaded files, images, and media to storage.
   - Tap **Allow Files Access** to grant media/storage permissions.
3. **Download Notifications**
   - Required to display live progress bars in the notification shade while files download, as well as completion/failure notifications.
   - Tap **Allow Notifications** (or enable in system App Notifications settings on Android 12 and below).

Tap **Check Again** to refresh all statuses, then tap **Start Browsing**.

---

## 2. Public (Normal) Browser

By default, the app opens into the **Public Browser** home screen (`Search`):

- **Search & URL Navigation**: Type any URL (e.g., `wikipedia.org`) or search query into either the top URL bar or the home search box and press **Search / Go**.
- **Favorites**: Quick access tiles (`Wikipedia`, `Weather`, `News`, `Dictionary`).
- **History & Shared Suggestions**:
  - Public browser searches and visited pages are saved locally.
  - Typing in the URL bar or home search box displays matching search queries and visited URLs from your public history.
  - Tap the arrow (`↖`) icon on a search suggestion to insert it into the box for editing, or tap the item directly to navigate.
- **Persistent Tabs**: Public tabs and tab groups are preserved across app restarts.

---

## 3. How to Access & Exit Secret Mode (Vault)

Secret Mode is completely hidden from the Public Browser UI and has no visible "Incognito" button on the home screen or overflow menu.

### Step-by-Step: Entering Secret Mode
1. Open the **Public Browser**.
2. Tap either the **top URL / Search bar** or the **Search box** on the start page.
3. Type the stealth passcode:
   - **Default passcodes**: `#007` or `*#007#`
   - Or your **custom passcode** if you changed it inside the Vault.
4. Press **Go / Search / Enter** on your keyboard.
5. The query is intercepted locally without making any web request or saving anything to history, and the browser immediately transitions into the **Secret Vault** (dark theme with cyan accents and HUD controls).

> **Note:** Both `#007` and `*#007#` always continue to work as backup unlock codes even after setting a custom passcode. Passcode inputs (strings starting with `#` or `*#`) are also blocked from ever being recorded into public search history.

### Step-by-Step: Customizing Your Stealth Passcode
1. Unlock **Secret Mode**.
2. Scroll the action pills below the Personalized Weblinks grid and tap **Passcode**.
3. Enter a new passcode (minimum 3 characters) and save.

### Exiting / Locking Secret Mode
- **From a Web Page (3-dot menu)**: Tap **⋮ → Lock Vault**.
- **From the Secret Home Navbar**:
  - Tap the **Red Shield/Lock** action on the bottom bar (`Nuke Traces`) or **Clear RAM & Lock** button on the top Vault bar to immediately wipe traces and return to the Public Browser.
- **Automatic Lock on App Switch / Minimize**:
  - Whenever you switch apps, press Home, lock your screen, or minimize the browser, any active VPN connection disconnects automatically and Secret Mode locks back to the Public Browser.
- **What happens to your open Secret Tabs when locked?**
  - Controlled by **Settings → Keep Open Tabs** inside Secret Mode (see [Settings Reference](#8-settings-reference)).
  - **Browsing history and search queries are NEVER saved in Secret Mode**, regardless of whether Keep Open Tabs is ON or OFF.

---

## 4. Secret Vault Controls, VPN & Interactive Wallpaper

Inside **Secret Home**, you have dedicated privacy and visual controls:

### Top VPN & Privacy Bar
- **VPN Switch & Status Pill (`VPN OFF` / `CONNECTING...` / `VPN ON`)**: Toggle encrypted `SecretVpnService` + WebView `ProxyController` routing.
- **Country / Node Selector**: Choose from global nodes (`United States`, `Switzerland`, `Germany`, `France`, `Belgium`, `Singapore`) or enter a **Custom SOCKS/HTTP Proxy** inside the VPN modal.
- **IP Locator**: Inspect active tunnel status and virtual node details.
- **Clear RAM & Lock**: Wipes active session traces and locks back to the Public Browser.

### Personalized Weblinks
- Default tiles: `TikTok`, `Google`, `DuckDuckGo`, `YouTube`, `Instagram`, `X`.
- Tap **+ Add Link** to create custom shortcuts (title, URL, icon, color), or **long-press** any shortcut tile to edit or delete it.

### Action Pills
- **Interact with Wallpaper**: Enters fullscreen Zen Explorer mode with pinch-to-zoom, double-tap zoom, stardust effects, telemetry HUD, and quick wallpaper atmosphere pills (`Earth`, `Night Lights`, `Deep Space`, `Cyber Grid`). Press system Back to exit Zen mode.
- **Glass: Frosted / Clear**: Toggles UI card and search bar transparency over the wallpaper.
- **Wallpaper**: Choose built-in wallpapers, add custom wallpapers by URL or local file path, and adjust **Overlay Darkness**, **Glass Blur**, **UI Opacity**, **Lens Radius**, and **Magnification %** for the touch magnifying lens.
- **Passcode**: Change your stealth unlock code.
- **VPN Servers**: Open the full VPN gateway selector and proxy settings.
- **Nuke RAM**: Clears cookies, WebView cache, DOM storage, and resets open Vault tabs.

---

## 5. Tabs & Tab Groups

Tap the numbered tab counter square (`[ 1 ]`) in the top bar to open the **Tabs & Groups** sheet. Tabs and groups are isolated between the Public Browser and Secret Mode.

- **New Tab**: Tap **New** in the header (or **⋮ → New Tab**).
- **Create Group**: Tap the **Folder+ icon** (`Create New Group`), enter a name, and pick a color badge.
- **Add Tab Directly to a Group**: Tap the **`+`** icon on any group header bar.
- **Move Tab Between Groups / Ungroup**: Tap the **`⋯`** menu on any tab card → **Add to Group** / **Change Group** (or **Remove from Group**).
- **Delete a Group**: Tap **`⋮`** on the group header → **Delete Group** (ungroups its tabs without losing them).
- **Delete All Tabs & Groups**: Tap the **Sweep Trash** icon (`Delete All Tabs & Groups`) in the top right of the tab switcher to clear all tabs and groups in the active browser profile.

---

## 6. Long-Press Context Menus

Long-pressing elements inside any loaded web page (in both Public and Secret modes) opens an action sheet tailored to what you pressed:

- **Links**:
  - `Open in new tab`
  - `Open in new tab in group` (pick an existing group or create one on the spot)
  - `Copy URL`
- **Images**:
  - `Open image in new tab`
  - `Open image in new tab in group`
  - `Download image`
  - `Copy image URL`
- **Media (`<video>` / `<audio>`)**:
  - `Open media in new tab`
  - `Open media in new tab in group`
  - `Download media`
  - `Copy media URL`

---

## 7. Downloads, Live Notifications & Google Drive Support

Access Downloads anytime via **⋮ → Downloads** or the download badge icon in the top bar.

- **Tabs**: Switch between **All**, **Downloading**, and **Completed**.
- **Controls**: Pause active downloads (HTTP Range resume supported), resume paused downloads, cancel, retry failed items, open completed files, or add a download manually via **`+`** (`Download from URL`, with 1-tap Clipboard Paste).
- **Google Drive & Web Downloads**:
  - Tapping Download on Google Drive (or `target="_blank"`, `download`, `blob:`, `data:`, and `Content-Disposition: attachment` URLs) opens the download confirmation dialog cleanly.
  - WebView session cookies are automatically forwarded across redirects and large-file Drive virus-scan confirmation pages.
- **Live System Notifications**:
  - Ongoing downloads display a progress bar and transfer speed in your Android notification shade; tapping returns you to **Downloads**.
  - Completed downloads show a notification that opens the saved file directly when tapped.

---

## 8. Settings Reference

Open **Settings** from the overflow menu (**⋮ → Settings**). Options automatically adapt based on whether you are in the **Public Browser** or **Secret Vault**.

### Public Browser Settings
- **History & Privacy**
  - **History**: Opens the Browsing History viewer:
    - Search through visited page titles and URLs.
    - Tap **`×`** on a row to delete one entry, or **long-press** any item to enter multi-select mode (`Select All`, `Delete Selected`).
    - Tap the **Sweep** icon in the top bar to **Clear All History**.
  - **Wipe RAM Session**: Clears active cookies, WebView cache, DOM storage, and resets open public tabs/groups after confirmation.
- **Browser & Downloads**
  - **Default Browser**: Check default status, trigger Android's `Set as Default Browser` role prompt, or open system **Open by default** link settings.
  - **Default Download Location**: View or change the folder where files are saved (defaults to `/storage/emulated/0/Download`).
  - **Search Engine**: Switch between **DuckDuckGo** and **Google**.
- **Permissions & Notifications**
  - **Download Notifications**: Displays `Allowed` / `Enable`; tap to grant notification permission or open App Notification settings.
  - **Files & Storage Access**: Displays `Granted` / `Enable`; tap to grant storage access.
  - **Internet / Network Access**: Displays `Active` / `Settings`; tap to open device Wi-Fi / Mobile Data app restriction settings.

### Secret Vault Settings (`Vault Settings`)
- **Vault Privacy**
  - *(History section is intentionally absent—Secret Mode never records history.)*
  - **Keep Open Tabs** (Toggle Switch):
    - **ON (Default)**: Your open private tabs and tab groups remain available when you lock the Vault or restart the app (history is still never saved).
    - **OFF**: Locking the Vault, backgrounding the app, or restarting immediately clears all private tabs, groups, cookies, and cache.
  - **Wipe RAM Session**: Immediately clears cookies, WebView cache, local storage, and all open private tabs/groups.
- **Browser & Downloads** & **Permissions & Notifications**
  - Same configuration controls for Default Browser, Default Download Location, Search Engine, Notifications, Storage, and Network Access.

---

## 9. Offline View & Modern Web Dialogs

- **JavaScript & Web Dialogs**: Page `alert()`, `confirm()`, `prompt()`, HTTP basic authentication prompts, and site camera/microphone permission requests render as themed Material dialogs matching your current profile (light for Public, dark cyan for Vault).
- **No Internet Screen**: Main-frame connectivity or DNS errors show a clean **No Internet** page (`0xOFFLINE • PACKETS LOST IN SPACE`) with **Retry** and **Home** buttons.
