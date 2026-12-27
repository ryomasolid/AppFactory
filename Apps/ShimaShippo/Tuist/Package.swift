// swift-tools-version: 6.0
import PackageDescription

#if TUIST
    import ProjectDescription
    let packageSettings = PackageSettings()
#endif

// しましっぽ：広告は GoogleMobileAds だけ
let package = Package(name: "ShimaShippo", dependencies: [
    .package(url: "https://github.com/googleads/swift-package-manager-google-mobile-ads.git", from: "11.0.0"),
])
