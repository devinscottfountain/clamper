# Clamper

**Type two sizes. Paste one line of CSS.**

Clamper is a Mac menu bar calculator for fluid type. Give it the smallest and largest size you want, and the two screen widths to scale between, and it writes the `clamp()` for you.

<img src="docs/screenshot.png" width="288" alt="Clamper's calculator: viewport and element fields above the finished clamp() formula">

*16px on a 320px phone, 32px on a 1440px desktop, and every size in between: `clamp(1rem, 1.429vw + 0.714rem, 2rem)`.*

## What it does

A heading that is 32px on a desktop is too big on a phone. CSS `clamp()` fixes that with one line: the text grows smoothly with the screen and stops at the sizes you set. The line is easy to use and tedious to work out, because the middle value takes a slope and an intercept.

Clamper does that arithmetic. Click its icon in the menu bar, fill in four numbers, and press **Copy Clamp**. Paste the result into Webflow, Framer or your stylesheet.

## The details

- **Breakpoint presets.** Click the chevron beside Min Viewport or Max Viewport to pick a width instead of typing it.
  - Webflow: 479, 767, 991, 992, 1280, 1440, 1920
  - Framer: 390, 810, 1200
  - Browser: 320, 375, 480, 640, 768, 1024, 1280, 1440, 1536, 1920
- **Pixels or REMs.** Each pair of fields has its own switch, and flipping it converts the numbers you already typed (16px = 1rem). The answer is always in REMs, so it respects your visitor's browser font size.
- **Fields that do sums.** Type `18/16` or `1.5*16` and Clamper works it out when you leave the field.
- **Out of the way.** It lives in the menu bar with no Dock icon and no window. Right-click the icon to start it at login, show it in the Dock, or check for updates.
- **Private.** Clamper collects nothing. The only time it goes online is to ask GitHub, about once a day, whether a newer version is out. You can turn that off from the right-click menu.

## Download & install

**Requires macOS 15 or newer.**

1. Download **Clamper-x.y.dmg** from the [latest release](https://github.com/devinscottfountain/clamper/releases/latest).
2. Open the DMG and drag **ClamperApp** into **Applications**.
3. Open it from Applications. The first time, macOS stops it (see below).

### "Apple could not verify ClamperApp…"

Clamper isn't signed with a paid Apple Developer ID, so macOS blocks the first launch. You only need to approve it once:

1. When the warning appears, click **Done** (not Move to Trash).
2. Open **System Settings › Privacy & Security** and scroll down to **Security**.
3. Next to "ClamperApp was blocked to protect your Mac", click **Open Anyway**, then confirm.

Or do the same thing in Terminal:

```bash
xattr -dr com.apple.quarantine /Applications/ClamperApp.app
```

**Updating:** Clamper updates itself. It shows what's new and installs with one click. Updates are signed, and Clamper only installs ones signed with this project's key.

## Build from source

Clamper is built with Xcode 27.2.

```bash
git clone https://github.com/devinscottfountain/clamper.git
```

Open `ClamperApp.xcodeproj` and press Run. Xcode fetches [Sparkle](https://sparkle-project.org), the only dependency.

| Where | What |
|---|---|
| `ClamperApp/CalculatorView.swift` | The calculator and the clamp arithmetic |
| `ClamperApp/Breakpoints.swift` | The preset widths. Add a platform or a width here and the menu picks it up |
| `ClamperApp/ClamperAppApp.swift` | The menu bar icon, right-click menu and About window |
| `ClamperApp/Updater.swift` | Sparkle setup; the update feed is `appcast.xml` in this repo |
| `Tools/release.sh` | Builds, signs and packages a release. The steps are at the top of the file |

Made by [Devin Fountain](mailto:hello@devinfountain.com).
