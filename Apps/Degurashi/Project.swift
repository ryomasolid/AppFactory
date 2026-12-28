import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

let id = "tech.sesame.degurashi"
let base: SettingsDictionary = [
    "CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
    "CURRENT_PROJECT_VERSION": "2", "MARKETING_VERSION": "1.0.1",
]
let info: [String: Plist.Value] = [
    "CFBundleDevelopmentRegion": "ja",
    "CFBundleDisplayName": "でぐらし",
    "CFBundleShortVersionString": "$(MARKETING_VERSION)",
    "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
    "ITSAppUsesNonExemptEncryption": false,
    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~2288269177",
    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、でぐらしの機能はすべて使えます。",
    "SKAdNetworkItems": skAd,
    "UIUserInterfaceStyle": "Light",
    "UILaunchScreen": .dictionary([:]),
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
]

let project = Project(
    name: "Degurashi",
    settings: .settings(base: base),
    targets: [
        .target(name: "Degurashi", destinations: [.iPhone], product: .app, bundleId: id, deploymentTargets: .iOS("17.0"),
                infoPlist: .extendingDefault(with: info), buildableFolders: ["Main"], dependencies: [.external(name: "GoogleMobileAds")]),
        .target(name: "LogicTests", destinations: [.iPhone], product: .unitTests, bundleId: id + ".logic", deploymentTargets: .iOS("17.0"),
                buildableFolders: ["LogicTests"], dependencies: [.target(name: "Degurashi")]),
        .target(name: "ScreenTests", destinations: [.iPhone], product: .uiTests, bundleId: id + ".screen", deploymentTargets: .iOS("17.0"),
                buildableFolders: ["ScreenTests"], dependencies: [.target(name: "Degurashi")]),
    ],
    schemes: [
        .scheme(name: "Degurashi", shared: true, buildAction: .buildAction(targets: ["Degurashi"]), testAction: .targets(["LogicTests"])),
        .scheme(name: "ScreenTests", shared: true, buildAction: .buildAction(targets: ["Degurashi", "ScreenTests"]), testAction: .targets(["ScreenTests"], configuration: .release)),
    ]
)
