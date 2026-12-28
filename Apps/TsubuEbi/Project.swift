import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

/// つぶえび — ビーシュリンプの抱卵と水の記録
let settings: SettingsDictionary = [
    "CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
    "MARKETING_VERSION": "1.0.1", "CURRENT_PROJECT_VERSION": "2",
]

func bundle(_ name: String, _ kind: Product, _ suffix: String = "", plist: InfoPlist = .default, needs: [TargetDependency] = []) -> Target {
    .target(name: name, destinations: [.iPhone], product: kind, bundleId: "tech.sesame.tsubuebi" + suffix, deploymentTargets: .iOS("17.0"),
            infoPlist: plist, buildableFolders: [.folder("\(kind == .app ? "Tank" : name)")], dependencies: needs)
}

let project = Project(
    name: "TsubuEbi",
    settings: .settings(base: settings),
    targets: [
        bundle("TsubuEbi", .app, plist: .extendingDefault(with: [
            "CFBundleDisplayName": "つぶえび", "CFBundleDevelopmentRegion": "ja",
            "CFBundleShortVersionString": "$(MARKETING_VERSION)", "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
            "UILaunchScreen": .dictionary([:]), "UIUserInterfaceStyle": "Dark", "ITSAppUsesNonExemptEncryption": false,
            "GADApplicationIdentifier": "ca-app-pub-6105029932689433~4311797289",
            "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、つぶえびの機能はすべて使えます。",
            "SKAdNetworkItems": skAd,
            "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        ]), needs: [.external(name: "GoogleMobileAds")]),
        bundle("TankTests", .unitTests, ".TankTests", needs: [.target(name: "TsubuEbi")]),
        bundle("TankStroll", .uiTests, ".TankStroll", needs: [.target(name: "TsubuEbi")]),
    ],
    schemes: [
        .scheme(name: "TsubuEbi", shared: true, buildAction: .buildAction(targets: ["TsubuEbi"]), testAction: .targets(["TankTests"])),
        .scheme(name: "TankStroll", shared: true, buildAction: .buildAction(targets: ["TsubuEbi", "TankStroll"]), testAction: .targets(["TankStroll"], configuration: .release)),
    ]
)
