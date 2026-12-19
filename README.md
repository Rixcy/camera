<img src=".github/banner.png" width="100%" alt="Camera — Open from Spotlight. Check yourself. Snap. Close.">

A standalone native macOS alternative to Raycast's "Show Camera" — open from Spotlight, check yourself, take a photo or switch cameras, and close.

<p>
  <img src="docs/camera.png" width="49%" alt="The Camera window showing a 3D desk portrait close up on the built-in camera, with a photo thumbnail, shutter button and switch-camera button along the bottom">
  <img src="docs/switching.png" width="49%" alt="The same 3D desk portrait from further back after switching to Studio Display Camera, with the camera name shown at the top">
</p>

## Install

Requires macOS 14+. Download `Camera-<version>.zip` from the
[latest release](https://github.com/Rixcy/camera/releases/latest) and drag
`Camera.app` into Applications, or build from source with Xcode command line
tools:

```sh
make install   # installs to ~/Applications (override with INSTALL_DIR)
```

Unsigned release blocked on first launch? Allow it in System Settings → Privacy
& Security → Open Anyway, or run
`xattr -dr com.apple.quarantine /Applications/Camera.app`. Set `SIGN_IDENTITY`
when building to keep camera permission across reinstalls.

## Use

| Action | Shortcut |
| --- | --- |
| Take a photo | `Space`, `Return`, or shutter button |
| Next camera | `Tab` or switch button |
| Pick a camera | Hold switch button, Camera menu, or `⌘1`–`⌘9` |
| Reveal last photo | Click thumbnail |
| Close | `Esc` or `⌘W` |

Saves to `~/Pictures/Camera`. Works with built-in, external, iPhone and Desk
View cameras, remembers your last choice, and turns off on close or hide.

## Develop

```sh
make test         # unit tests
make run          # build and open build/Camera.app
make screenshots  # retake docs/ screenshots
make package      # build universal release zip (push a v* tag to release)
```

MIT — see [LICENSE](LICENSE).
