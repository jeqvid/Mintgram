# Mintgram

A Telegram client for iPhone, based on the official **Telegram for iOS 11.10** source
(`TelegramMessenger/Telegram-iOS`, tag `release-11.10`).

## What it changes

- App name on the home screen: **Mintgram**
- New **Nullgram** row in Settings, just under "My Profile" (white icon with a ∅ symbol),
  like the Whitegram row in Whitegram.
- Tapping it opens the **Nullgram** client settings screen, which is empty for now.

- App icon: white with a black ∅ (same as the settings row)
- Screenshot badge behind the Dynamic Island: white "NULLGRAM" pill (replaces Telegram's blue AppBadge)
- Siri/iCloud disabled and app extensions left out, so it runs when sideloaded

- Nullgram settings: header with logo and version, About Nullgram, and Info Display
  (switches to show a user's ID and estimated account creation date on their profile)
- Welcome screen says Nullgram and shows the Nullgram logo
- Black and white theme by default (night theme, white accent)
- Own app ID: com.mintgram.app
- Ghost mode (from Ghostgram's idea): don't send read receipts, hide typing, stay offline
- Chats: reveal spoilers, warn before a call, send with Return, no voice autoplay
- Ghost mode also hides recording / sending files statuses and story views
- Messages: keep messages others delete (labelled "deleted"), keep edit history (long-press → Edit History), hide sponsored messages
- Self-destructing photos, videos, video messages and voice messages (timer or view-once, normal and secret chats) are kept: no timer, never expire, open as many times as you like, can be saved. Switch in Settings → Nullgram → Deleted & Edited.
- Name history (same screen): Mintgram writes down username and name changes it sees, on the phone only. "Look Up Name History" takes a username or ID and lists what this phone has recorded. It knows nothing from before it first saw the person.
- Restriction bypass (same screen): copy/forward/save in protected chats (forwards are sent as a copy, optionally crediting the author), screenshots and screen recording of protected content (secret chats do not report screenshots), and channels/bots/messages marked "unavailable on your device".

Everything else is stock Telegram 11.10. All changes are in `nullgram.patch`.

## Easiest: one click on Windows

Double-click `Build-Nullgram.bat`. It installs GitHub CLI if needed, signs you in to GitHub,
asks for your api_id/api_hash, creates the repo, starts the build and downloads
`Mintgram.ipa` to `Desktop\Nullgram` when done.

## Building the IPA manually (GitHub Actions, no Mac needed)

1. Get your own API credentials at https://my.telegram.org/apps
   (Telegram requires forks to use their own `api_id`/`api_hash`).
2. Create a new GitHub repo and upload this folder's contents (including the hidden `.github` folder).
3. Repo → Settings → Secrets and variables → Actions → add:
   - `NULLGRAM_API_ID`
   - `NULLGRAM_API_HASH`
4. Actions tab → **Build Nullgram IPA** → **Run workflow**.
5. When it finishes (first build is long, often 1–3 hours), download the
   **Mintgram-11.10** artifact. It contains `Mintgram.ipa`.

## Installing

The IPA is signed with Telegram's fake development certificate, so it must be re-signed
when installing: use Sideloadly, AltStore or SideStore with your Apple ID, or TrollStore
if your iOS version supports it.

Note: with re-signing tools, notifications (push) won't work unless you sign with a
paid developer account and matching entitlements. The same goes for every Telegram fork.

## Adding options to the Nullgram settings screen later

Edit `submodules/SettingsUI/Sources/Nullgram/NullgramSettingsController.swift`
(inside the patch): add cases to `NullgramSettingsEntry` and append them in
`nullgramSettingsEntries()`.

## Building on a Mac instead

Requires macOS 15 and Xcode 16.2.

```sh
git clone --branch release-11.10 --recursive https://github.com/TelegramMessenger/Telegram-iOS.git
cd Telegram-iOS
git apply ../nullgram.patch
# then follow Telegram-iOS README.md (Make.py build, release_arm64)
```
