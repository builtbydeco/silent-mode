# Silent Mode for Mac

A Control Center switch for the Mac that works like the iPhone's silent mode.

- **On:** alert and notification sounds are muted.
- **Off:** they come back at the level they had before.
- Music, video and calls are never touched, and notification banners still appear.
- On a MacBook with a notch, a small pill opens at the notch when you flip it, with the bell turning into the slashed bell.

It does this by setting the Mac's alert volume (System Settings, Sound, Alert volume) to zero and remembering the old level.

## Download

Get the app from the website: https://builtbydeco.github.io/silent-mode/

Open the disk image and drag Silent Mode into Applications, then open it once. The app is not notarized by Apple, so macOS blocks the first open: in System Settings, Privacy & Security, choose Open Anyway. Then add the control as described below.

## Requirements

To run it: macOS 26 or later. To build it yourself you also need:

- Xcode 26 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Build it yourself

```sh
git clone https://github.com/builtbydeco/silent-mode.git
cd silent-mode
./install.sh
```

Then click Control Center in the menu bar, choose **Edit Controls**, find **Silent Mode**, and drag it into Control Center or up to the menu bar.

`install.sh` builds the app, runs the tests, and copies it to `/Applications`. If an older copy is there it is moved to the Trash, not deleted.

By default the app is signed ad hoc for your own Mac. To sign with your own Apple developer certificate or use your own bundle identifier, copy `Config/Local.example.xcconfig` to `Config/Local.xcconfig` and fill it in. That file is ignored by git.

## How it works

- The control is a WidgetKit `ControlWidget` with a toggle. Control extensions are sandboxed, and macOS silently ignores alert-volume changes from sandboxed code, so the control cannot do the work itself.
- Instead it opens the host app in the background with `silentmode://on` or `silentmode://off`. The app is not sandboxed, makes the change, shows the notch pill, and quits about ten seconds later. Nothing stays running and there is no Dock icon.
- Opening the app by hand shows one small window with the same switch.
- The app must be registered with Launch Services as trusted, or macOS refuses the control's action and the button does nothing. `install.sh` does this.

## The notch pill

The pill is a borderless overlay window drawn over the notch. Its size and timing are modeled on the volume pill of the notch app Alcove, so the two look at home together. Silent Mode does not modify, depend on or talk to Alcove.

To appear above other notch apps, the pill is placed in its own window-server space using private SkyLight calls (`App/TopSpace.swift`). Every call is looked up at run time; if a future macOS removes one, the pill simply shows at a normal window level. On a screen with no notch the pill is not shown.

## Limits

- Apps that play their own sounds through the normal output (some chat apps, some web notifications) are not muted. Only sounds that follow the Mac's alert volume are.
- The alert-volume property (`'ssvl'`) and the SkyLight calls are not public API. This is a personal utility, not something for the App Store.
- Control Center decides how a control animates; an app cannot add its own motion there.

## Development

`./check.sh` generates the Xcode project, builds the app and its control, and runs the tests.

The icon is an Icon Composer document (`App/AppIcon.icon`), so macOS draws it in every icon style: Default, Dark, Clear and Tinted. Its bell is Apple's `bell.slash.fill` SF Symbol, drawn by `tools/make-icon-layer.swift`.

`tools/make-dmg.sh` builds the download (`site/Silent-Mode.dmg`), and `site/` is the website.

## Uninstall

Turn silent mode off, drag the control out of Control Center, and move `/Applications/Silent Mode.app` to the Trash.

## License

MIT. See [LICENSE](LICENSE).

Silent Mode is not affiliated with Apple or with Alcove.
