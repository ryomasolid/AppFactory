import ProjectDescription

// しましっぽ — シマリスの四季の手帳
let base = "tech.sesame.shimashippo"
let phone = Destination.iPhone
let floor = DeploymentTargets.iOS("17.0")

func skan(_ ids: String...) -> Plist.Value { .array(ids.map { ["SKAdNetworkIdentifier": .string($0 + ".skadnetwork")] }) }

let app = Target.target(
    name: "ShimaShippo", destinations: [phone], product: .app, bundleId: base, deploymentTargets: floor,
    infoPlist: .extendingDefault(with: [
        "CFBundleDisplayName": "しましっぽ",
        "CFBundleDevelopmentRegion": "ja",
        "CFBundleShortVersionString": "1.0",
        "CFBundleVersion": "1",
        "ITSAppUsesNonExemptEncryption": false,
        "UILaunchScreen": [:],
        "UIUserInterfaceStyle": "Light",
        "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        "GADApplicationIdentifier": "ca-app-pub-6105029932689433~1382368305",
        "NSUserTrackingUsageDescription": "あなたに合った広告を選ぶために使います。許可しなくても、アプリの機能は変わりません。",
        "SKAdNetworkItems": skan("cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5", "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5", "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43"),
    ]),
    buildableFolders: ["Forest"], dependencies: [.external(name: "GoogleMobileAds")]
)

func check(_ name: String, _ kind: Product, _ tail: String) -> Target {
    .target(name: name, destinations: [phone], product: kind, bundleId: "\(base).\(tail)", deploymentTargets: floor, infoPlist: .default,
            buildableFolders: [.folder("\(name)")], dependencies: [.target(name: "ShimaShippo")])
}

let project = Project(
    name: "ShimaShippo",
    settings: .settings(base: ["CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U"]),
    targets: [app, check("ForestTests", .unitTests, "tests"), check("ForestTrail", .uiTests, "trail")],
    schemes: [
        .scheme(name: "ShimaShippo", shared: true, buildAction: .buildAction(targets: ["ShimaShippo"]),
                testAction: .targets(["ForestTests"], arguments: .arguments(launchArguments: [.launchArgument(name: "-quiet", isEnabled: true)]))),
        .scheme(name: "ForestTrail", shared: true, buildAction: .buildAction(targets: ["ShimaShippo", "ForestTrail"]),
                testAction: .targets(["ForestTrail"], configuration: .release)),
    ]
)
