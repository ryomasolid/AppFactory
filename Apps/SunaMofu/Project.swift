import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

// すなもふ（チンチラ）。アプリ本体・計算のテスト・画面めぐりの3つ。
func part(_ name: String, _ product: Product, id: String, folder: String, info: InfoPlist = .default, needs: [TargetDependency] = []) -> Target {
    .target(name: name, destinations: [.iPhone], product: product, bundleId: id, deploymentTargets: .iOS("17.0"),
            infoPlist: info, buildableFolders: [.folder(.relativeToManifest(folder))], dependencies: needs)
}

let plist: InfoPlist = .extendingDefault(with: [
    "CFBundleDisplayName": "すなもふ",
    "CFBundleDevelopmentRegion": "ja",
    "CFBundleShortVersionString": "$(MARKETING_VERSION)",
    "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
    "ITSAppUsesNonExemptEncryption": false,
    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~3326018679",
    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、すなもふの機能はすべて使えます。",
    "SKAdNetworkItems": skAd,
    "UILaunchScreen": .dictionary([:]),
    "UIUserInterfaceStyle": "Light",
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
])

let project = Project(
    name: "SunaMofu",
    settings: .settings(base: ["DEVELOPMENT_TEAM": "ZP3T7MAT5U", "CODE_SIGN_STYLE": "Automatic", "MARKETING_VERSION": "1.0.1", "CURRENT_PROJECT_VERSION": "2"]),
    targets: [
        part("SunaMofu", .app, id: "tech.sesame.sunamofu", folder: "Sunamofu", info: plist, needs: [.external(name: "GoogleMobileAds")]),
        part("SunamofuTests", .unitTests, id: "tech.sesame.sunamofu.tests", folder: "SunamofuTests", needs: [.target(name: "SunaMofu")]),
        part("SunamofuTour", .uiTests, id: "tech.sesame.sunamofu.tour", folder: "SunamofuTour", needs: [.target(name: "SunaMofu")]),
    ],
    schemes: [
        .scheme(name: "SunaMofu", shared: true, buildAction: .buildAction(targets: ["SunaMofu"]), testAction: .targets(["SunamofuTests"])),
        .scheme(name: "SunamofuTour", shared: true, buildAction: .buildAction(targets: ["SunaMofu", "SunamofuTour"]), testAction: .targets(["SunamofuTour"], configuration: .release)),
    ]
)
