<img src="Resources/icon.png" width="128" alt="RedQuit icon">

# RedQuit

On a Mac, the red button often closes a window but leaves the app running. RedQuit makes it quit the app, like Cmd+Q, once its last window is closed.

- Other windows still open, minimized or on another Space? The app keeps running.
- Unsaved work? You still get the usual "Save changes?" prompt. It never force quits.
- Finder and menu bar apps are left alone.
- Only the red button counts. Cmd+W works as before.

## Install

Needs macOS 13 or later, on Apple silicon or Intel.

### With Homebrew

Paste this line into Terminal. You need [Homebrew](https://brew.sh).

```
brew install ayuslharora/tap/redquit && brew services start redquit
```

Then turn on **RedQuit** in System Settings > Privacy & Security > Accessibility. It needs this to see which button you clicked. RedQuit starts at login by itself.

### Or download it

1. Download **RedQuit.zip** from the [latest release](https://github.com/ayuslharora/RedQuit/releases/latest), unzip it and move **RedQuit** to your Applications folder.
2. Open it. macOS will say it can't check the app, because it isn't notarized by Apple. Click **Done**.
3. Go to System Settings > Privacy & Security, scroll down and click **Open Anyway**.
4. In Privacy & Security > Accessibility, turn on **RedQuit**. It needs this to see which button you clicked.
5. To start it at login, add it in System Settings > General > Login Items.

RedQuit has no window or Dock icon, and it makes no network connections. To remove it, quit it in Activity Monitor, then move it to the Trash.

### Or build it yourself

This avoids the warning and starts RedQuit at login for you. It needs Apple's command line tools (`xcode-select --install`).

```
git clone https://github.com/ayuslharora/RedQuit.git
cd RedQuit
make install
```

Then turn on **RedQuit** in Privacy & Security > Accessibility.

macOS ties that permission to the app's signature. If your keychain has a code-signing certificate named `ClaudeTouchBar Local Signing` (self-signed is fine), `make` uses it and the permission survives rebuilds. Without it, remove RedQuit from the list and add it back after each rebuild.

## Keep an app running

To leave an app alone, such as WhatsApp so its notifications keep coming:

```
defaults write dev.local.RedQuit exclude -array-add net.whatsapp.WhatsApp
```

To clear the list: `defaults delete dev.local.RedQuit exclude`

## Good to know

RedQuit uses private macOS calls to find windows on other Spaces, so a macOS update could break that check. If it can't tell, it leaves the app running.

## Remove

With Homebrew: `brew services stop redquit && brew uninstall redquit`

If you built it yourself: `make uninstall`

## Licence

MIT
