// swift-tools-version: 6.0
import PackageDescription

#if TUIST
    import struct ProjectDescription.PackageSettings
    let packageSettings = PackageSettings()
#endif

/// ありべやが使う外の部品は、広告の SDK だけ。
let package = Package(
    name: "Aribeya",
    dependencies: [.package(url: "https://github.com/googleads/swift-package-manager-google-mobile-ads.git", from: "11.0.0")]
)
