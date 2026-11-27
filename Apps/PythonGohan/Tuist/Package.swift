// swift-tools-version: 6.0
import PackageDescription

#if TUIST
    import struct ProjectDescription.PackageSettings

    let packageSettings = PackageSettings(productTypes: [:])
#endif

// 1.0 は外部のパッケージなし（AdMob は停止中のため、広告は次の版以降）。
let package = Package(
    name: "PythonGohan",
    dependencies: []
)
