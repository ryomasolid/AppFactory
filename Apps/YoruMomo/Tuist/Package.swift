// swift-tools-version: 6.0
import PackageDescription

#if TUIST
    import struct ProjectDescription.PackageSettings

    let packageSettings = PackageSettings(productTypes: [:])
#endif

// よるモモ：各タブの下のバナー広告（AdMob と、いっしょに入る同意フォームの UMP）。
let package = Package(
    name: "YoruMomo",
    dependencies: [
        .package(url: "https://github.com/googleads/swift-package-manager-google-mobile-ads.git", from: "11.0.0"),
    ]
)
