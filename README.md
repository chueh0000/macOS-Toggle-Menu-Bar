# macOS Toggle Menu Bar

An AppleScript for the macOS **Shortcuts** app to instantly toggle menu bar visibility between **"Never"** (always visible) and **"In Full Screen Only"** (hidden in full screen unless hovered).

Compatible with **macOS 12 Monterey through macOS 27+**, and can be run seamlessly from **Control Center**, the **Menu Bar**, or a **Global Keyboard Shortcut**.

---

## Features

- **Instant Background Toggle**: Directly updates `AppleMenuBarVisibleInFullscreen` in `NSGlobalDomain` and broadcasts `AppleInterfaceFullScreenMenuBarVisibilityChangedNotification` via `NSDistributedNotificationCenter`—the exact internal mechanism used by `ControlCenterSettings.appex`.
- **Zero UI Flashing**: Does not open or quit `System Settings`, and never steals window focus from your active application.
- **No Accessibility Permissions Needed**: Does not use `System Events` or simulated keystrokes (`key code`), avoiding macOS 27's out-of-process `ExtensionKit` / `MenuBarAgent` popup menu restrictions and TCC Accessibility blocks.
- **Language-Independent**: Works on any macOS display language without relying on localized UI strings.

---

## macOS Compatibility

| macOS Version | Supported? | Details |
| :--- | :---: | :--- |
| **macOS 27+** | ✅ **Yes** | Fully supported. Bypasses `ControlCenterSettings.appex` / `MenuBarAgent` UI scripting limits. |
| **macOS 26** | ✅ **Yes** | Fully supported. |
| **macOS 15 Sequoia** | ✅ **Yes** | Fully supported. |
| **macOS 14 Sonoma** | ✅ **Yes** | Fully supported. |
| **macOS 13 Ventura** | ✅ **Yes** | Fully supported (no longer depends on whether the setting lives under Desktop & Dock or Control Center). |
| **macOS 12 Monterey** | ✅ **Yes** | Fully supported (the version where Apple introduced both the macOS Shortcuts app and `AppleMenuBarVisibleInFullscreen`). |
| **macOS 11 Big Sur & older** | ❌ **No** | No native **Shortcuts** app on macOS, and no built-in full-screen-only menu bar toggle. |

---

## How to Set Up in Shortcuts

### 1. Create the Shortcut
1. Open the **Shortcuts** app on your Mac.
2. Click **`+`** to create a new shortcut and name it **Toggle Menu Bar**.
3. In the action search bar on the right, find **"Run AppleScript"** and drag it into the editor.
4. Replace the default template text with the full contents of [`toggle-menu-bar.applescript`](toggle-menu-bar.applescript).

### 2. Add to Control Center, Menu Bar, or Keyboard Shortcut
1. In the Shortcuts editor, open the **Shortcut Details** sidebar (click the **`(i)`** icon in the upper-right corner).
2. Enable any trigger method you prefer:
   - **Show in Control Center**
   - **Pin in Menu Bar**
   - **Add Keyboard Shortcut** (works globally without Accessibility errors since `System Events` is no longer needed)

---

## Script Source

[`toggle-menu-bar.applescript`](toggle-menu-bar.applescript):

```applescript
use framework "Foundation"
use scripting additions

set defaults to current application's NSUserDefaults's standardUserDefaults()
set globalDomain to (defaults's persistentDomainForName:(current application's NSGlobalDomain))'s mutableCopy()

set currentVal to (globalDomain's objectForKey:"AppleMenuBarVisibleInFullscreen")
if currentVal is missing value then
	set isVisibleInFullscreen to false
else
	set isVisibleInFullscreen to currentVal as boolean
end if

-- Toggle between "Never" (true) and "In Full Screen Only" (false)
globalDomain's setObject:(not isVisibleInFullscreen) forKey:"AppleMenuBarVisibleInFullscreen"
globalDomain's setObject:false forKey:"_HIHideMenuBar"
defaults's setPersistentDomain:globalDomain forName:(current application's NSGlobalDomain)
defaults's synchronize()

-- Notify WindowServer / MenuBarAgent immediately
set dnc to current application's NSDistributedNotificationCenter's defaultCenter()
dnc's postNotificationName:"AppleInterfaceFullScreenMenuBarVisibilityChangedNotification" object:(missing value) userInfo:(missing value) deliverImmediately:true
```

---

## Why UI Scripting (`System Events`) Breaks on macOS 27

In earlier versions of this script, toggling was performed by opening `x-apple.systempreferences:com.apple.ControlCenter-Settings.extension`, clicking `pop up button "Automatically hide and show the menu bar"`, and sending simulated arrow/return keystrokes (`key code 125`/`126` + `key code 36`).

On **macOS 27**, that UI-scripting approach fails for two reasons:
1. **SwiftUI Menu Item Click Limitation**: Clicking `menu item` elements inside SwiftUI `Picker` popups via Accessibility (`AXPress`) still fails to trigger the underlying SwiftUI selection binding.
2. **Out-of-Process `MenuBarAgent` / `ContextualMenu` Key Filtering**: In macOS 27, `ControlCenterSettings.appex` hosts popup menus via `MenuBarAgent` (`com.apple.menubar:menu-xpc-client`) with BackBoard HID deferring (`NSViewServiceMarshal` → `ContextualMenu`), while `tccd` denies `kTCCServiceListenEvent` to `.appex` extensions. When a popup menu is opened via Accessibility (`click thePopup`) rather than a physical mouse click, synthetic HID `key code` events posted by `System Events` never trigger `+[NSRemoteView _menuDidEndTracking:]` or `AppKit sendAction:`.

By calling `NSUserDefaults` and `NSDistributedNotificationCenter` directly via AppleScriptObjC, the toggle executes instantaneously in the background with zero UI dependencies.
