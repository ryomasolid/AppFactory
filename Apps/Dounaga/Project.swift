import ProjectDescription

/// どうなが日記 — ミニチュアダックスの腰と毎日
let id = "tech.sesame.dounaga"

/// SKAdNetwork（AdMob の案内より）
let networks = """
cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43
""".split(separator: " ").map { Plist.Value.dictionary(["SKAdNetworkIdentifier": .string("\($0.filter { !$0.isWhitespace }).skadnetwork")]) }

let plist: [String: Plist.Value] = [
    "CFBundleDisplayName": "どうなが日記",
    "CFBundleDevelopmentRegion": "ja",
    "CFBundleShortVersionString": "1.0",
    "CFBundleVersion": "1",
    "UILaunchScreen": .dictionary([:]),
    "UIUserInterfaceStyle": "Light",
    "ITSAppUsesNonExemptEncryption": false,
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~3054184804",
    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、すべての機能を使えます。",
    "SKAdNetworkItems": .array(networks),
]

let project = Project(
    name: "Dounaga",
    settings: .settings(base: ["DEVELOPMENT_TEAM": "ZP3T7MAT5U", "CODE_SIGN_STYLE": "Automatic"]),
    targets: [
        .target(name: "Dounaga", destinations: [.iPhone], product: .app, bundleId: id, deploymentTargets: .iOS("17.0"),
                infoPlist: .extendingDefault(with: plist), buildableFolders: ["Dogrun"], dependencies: [.external(name: "GoogleMobileAds")]),
        .target(name: "DogrunTests", destinations: [.iPhone], product: .unitTests, bundleId: id + ".tests", deploymentTargets: .iOS("17.0"),
                infoPlist: .default, buildableFolders: ["DogrunTests"], dependencies: [.target(name: "Dounaga")]),
        .target(name: "DogrunWalk", destinations: [.iPhone], product: .uiTests, bundleId: id + ".walk", deploymentTargets: .iOS("17.0"),
                infoPlist: .default, buildableFolders: ["DogrunWalk"], dependencies: [.target(name: "Dounaga")]),
    ],
    schemes: [
        .scheme(name: "Dounaga", shared: true, buildAction: .buildAction(targets: ["Dounaga"]),
                testAction: .targets(["DogrunTests"], arguments: .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)]))),
        .scheme(name: "DogrunWalk", shared: true, buildAction: .buildAction(targets: ["Dounaga", "DogrunWalk"]),
                testAction: .targets(["DogrunWalk"], configuration: .release)),
    ]
)
