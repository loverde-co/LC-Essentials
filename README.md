![](loverde_company_logo_full.png)

# Loverde Co. Essentials

Essential Swift scripts, extensions, SwiftUI components, and UIKit-era helpers,
shared across Loverde Co. projects. Evolves with Swift, improves every release.

## Requirements

- iOS 15 or newer · Swift 5 or newer

## Installation — Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/loverde-co/LC-Essentials.git", .upToNextMajor(from: "2.1.6"))
]
```

Or add it in Xcode via **File ▸ Add Package Dependencies…** with the URL:

```
https://github.com/loverde-co/LC-Essentials.git
```

```swift
import LCEssentials
```

## Documentation

| Guide | Covers |
| --- | --- |
| **[API.md](Documentation/API.md)** | `API` networking — typed requests, multipart uploads, client certificates, error handling, and why it beats a hand-rolled `URLSession` |
| **[Extensions.md](Documentation/Extensions.md)** | Foundation / value-type / string / collection / numeric / date / crypto extensions and the `LCEssentials` namespace |
| **[SwiftUI.md](Documentation/SwiftUI.md)** | SwiftUI components (`LCENavigationView`) and `View` helpers |
| **[UIKit.md](Documentation/UIKit.md)** | Programmatic layout & constraints, view/control extensions, navigation, tables, and drop-in components (`LCSnackBarView`, image picker/zoom, GIF loading) |
| **[FeatureControl.md](Documentation/FeatureControl.md)** | `LCFeatureControl` — Atomenta Feature Control client: flag evaluation, cache/safe-degrade, notifications inbox, exposure telemetry |

---

Daniel Arantes Loverde — <daniel@loverde.com.br>

[<img src="https://github.githubassets.com/images/modules/logos_page/GitHub-Mark.png" width="28" alt="GitHub">](https://github.com/loverde-co/resume/)
