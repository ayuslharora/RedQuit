<img src="Resources/icon.png" width="128" alt="RedQuit icon">

# RedQuit

On a Mac, the red button often closes a window but leaves the app running. RedQuit makes it quit the app, like Cmd+Q, once its last window is closed.

- Other windows still open, minimized or on another Space? The app keeps running.
- Unsaved work? You still get the usual "Save changes?" prompt. It never force quits.
- Finder and menu bar apps are left alone.
- Only the red button counts. Cmd+W works as before.

## Install

Needs macOS 13 or later and Apple's command line tools (`xcode-select --install`).

```
git clone https://github.com/ayuslharora/RedQuit.git
cd RedQuit
make install
```

Then allow **RedQuit** in System Settings > Privacy & Security > Accessibility. It needs this to see which button you clicked. It starts at login and makes no network connections.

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

`make uninstall`

## Licence

MIT
