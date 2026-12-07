# GrokShare

A free desktop app for [Grok](https://grok.com) on **Mac and Windows**, with one-shortcut opening of Grok share links.

## Download

### ➜ [Download the latest version](https://github.com/zoom1781/GrokShare/releases/latest)

| Computer | File to download |
| --- | --- |
| **Mac** (Intel or Apple Silicon) | `GrokShare-…-mac-universal.dmg` |
| **Windows** 10 / 11 | `GrokShare-Windows.zip` |

It's free. You don't need an account, Xcode, Node or any developer tools to install it.

---

## Install on Mac

1. Open the `.dmg` file you downloaded.
2. Drag **GrokShare** onto the **Applications** folder.
3. Open GrokShare from Applications.

**If the Mac says it "can't be opened" or "Apple could not verify" it**, you only have to fix it once. Pick either way:

**Option A — Terminal (fastest)**
1. Press **Command + Space**, type **Terminal**, press **Return**.
2. Paste this line and press **Return**:
   ```
   xattr -dr com.apple.quarantine /Applications/GrokShare.app
   ```
3. Open GrokShare again. Nothing shows up in Terminal after step 2; that means it worked.

**Option B — System Settings**
1. Try to open GrokShare, then click **Done** on the warning.
2. Open **System Settings → Privacy & Security**.
3. Scroll down, click **Open Anyway**, enter your Mac password, then click **Open**.

These steps are also inside the `.dmg` as **If GrokShare won't open.txt**.

## Install on Windows

1. Download `GrokShare-Windows.zip`.
   - If your browser says the file *"isn't commonly downloaded"*, choose **Keep** (in Edge: **… → Keep → Show more → Keep anyway**).
2. Open the zip and double-click **GrokShare-Setup-….exe**.
3. If a blue **"Windows protected your PC"** screen appears, click **More info → Run anyway**.

GrokShare installs, adds Start menu and desktop shortcuts, and opens.

To uninstall it, go to **Settings → Apps → Installed apps → GrokShare → Uninstall**.

## Why the warnings?

Apple and Microsoft show a warning for any app that isn't signed with a paid developer certificate. Apple charges $99 a year, and a Windows certificate costs money too. GrokShare is free and open source, so it isn't signed. The warning shows up once, and the steps above get past it. You can read every line of the code in this repo.

---

## Using GrokShare

- Sign in to Grok as usual. You stay signed in between launches.
- Press **Ctrl+K** (Control+K on Mac), or click **Open Share Link**, to paste a Grok share link. If a share link is already copied, it fills in for you.
- Accepted links: `grok.com/share/…`, `grok.x.ai/share/…` and `share.x.ai/…`.
- Use the **Back**, **Forward** and **Reload** buttons at the top.
- When a new version comes out, GrokShare asks once. Click **Keep Going** to carry on, **Download Update** to get it, or **Skip This Version**.

---

## For developers

The app is in [`desktop/`](desktop) and is built with Electron, so one codebase makes both installers.

```bash
cd desktop
npm install
npm start            # run it
npm test             # share-link parser tests
npm run dist:mac     # dist/GrokShare-…-mac-universal.dmg
npm run dist:win     # dist/GrokShare-Setup-….exe (also builds on a Mac)
```

**Releasing:** bump `version` in `desktop/package.json`, then push a tag:

```bash
git tag v2.0.1
git push origin v2.0.1
```

GitHub Actions ([`release-desktop.yml`](.github/workflows/release-desktop.yml)) builds the Mac `.dmg` and Windows `.zip` and publishes them as a release. Installed copies then offer the update.

The original macOS-only Swift version is in [`GrokShare/`](GrokShare) (open `GrokShare.xcodeproj` in Xcode 15+).

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and is not affiliated with xAI.
