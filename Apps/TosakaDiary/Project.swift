import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

let phone: Destinations = [.iPhone]
let ios17: DeploymentTargets = .iOS("17.0")

let app = Target.target(
    name: "TosakaDiary",
    destinations: phone,
    product: .app,
    bundleId: "tech.sesame.tosakadiary",
    deploymentTargets: ios17,
    infoPlist: .extendingDefault(with: [
        "CFBundleDisplayName": "とさか日記",
        "CFBundleDevelopmentRegion": "ja",
        "CFBundleShortVersionString": "$(MARKETING_VERSION)",
        "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
        "UILaunchScreen": .dictionary([:]),
        "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        "ITSAppUsesNonExemptEncryption": false,
        "GADApplicationIdentifier": "ca-app-pub-6105029932689433~3896864310",
        "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、とさか日記の機能はすべて使えます。",
        "SKAdNetworkItems": skAd,
    ]),
    buildableFolders: ["App"],
    dependencies: [.external(name: "GoogleMobileAds")]
)

let checks = Target.target(
    name: "TosakaChecks", destinations: phone, product: .unitTests, bundleId: "tech.sesame.tosakadiary.checks",
    deploymentTargets: ios17, infoPlist: .default, buildableFolders: ["Checks"], dependencies: [.target(name: "TosakaDiary")]
)

let walk = Target.target(
    name: "TosakaWalk", destinations: phone, product: .uiTests, bundleId: "tech.sesame.tosakadiary.walk",
    deploymentTargets: ios17, infoPlist: .default, buildableFolders: ["Walk"], dependencies: [.target(name: "TosakaDiary")]
)

let project = Project(
    name: "TosakaDiary",
    settings: .settings(base: [
        "MARKETING_VERSION": "1.0.1",
        "CURRENT_PROJECT_VERSION": "2",
        "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
        "CODE_SIGN_STYLE": "Automatic",
    ]),
    targets: [app, checks, walk],
    schemes: [
        .scheme(name: "TosakaDiary", shared: true, buildAction: .buildAction(targets: ["TosakaDiary"]), testAction: .targets(["TosakaChecks"])),
        .scheme(name: "TosakaWalk", shared: true, buildAction: .buildAction(targets: ["TosakaDiary", "TosakaWalk"]), testAction: .targets(["TosakaWalk"], configuration: .release)),
    ]
)
