import ProjectDescription

let marketingVersion = "1.0.1"
let buildNumber = "2"

/// 広告の効果測定に使う SKAdNetwork ID（AdMob の案内より）。
let adNetworks = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// テストと画面収録は広告なしで流す。
let quiet: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "YoruMomo",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "YoruMomo",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.yorumomo",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "よるモモ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~2511617148",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、よるモモの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(adNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["YoruMomo/Sources", "YoruMomo/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "YoruMomoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.yorumomo.tests",
            infoPlist: .default,
            buildableFolders: ["YoruMomo/Tests"],
            dependencies: [.target(name: "YoruMomo")]
        ),
        .target(
            name: "YoruMomoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.yorumomo.uitests",
            infoPlist: .default,
            buildableFolders: ["YoruMomo/UITests"],
            dependencies: [.target(name: "YoruMomo")]
        ),
    ],
    schemes: [
        .scheme(
            name: "YoruMomo",
            shared: true,
            buildAction: .buildAction(targets: ["YoruMomo"]),
            testAction: .targets(["YoruMomoTests"], arguments: quiet)
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "YoruMomoWalk",
            shared: true,
            buildAction: .buildAction(targets: ["YoruMomo", "YoruMomoUITests"]),
            testAction: .targets(["YoruMomoUITests"], arguments: quiet, configuration: .release)
        ),
    ]
)
