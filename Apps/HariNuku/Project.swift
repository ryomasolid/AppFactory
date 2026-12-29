import ProjectDescription

let shortVersion = "1.1.1"
let build = "3"

/// Google の案内にある SKAdNetwork の ID（AdMob 用）。
let adNetworks = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// 単体テストと審査用の録画は広告なしで動かす。
let quietLaunch: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "HariNuku",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "HariNuku",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.harinuku",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "はりぬく",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // AdMob「はりぬく」（2026-11-23 登録・ストア未掲載で作成）。
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~5161259424",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、はりぬくの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(adNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["HariNuku/Sources", "HariNuku/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "HariNukuTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.harinuku.tests",
            infoPlist: .default,
            buildableFolders: ["HariNuku/Tests"],
            dependencies: [.target(name: "HariNuku")]
        ),
        .target(
            name: "HariNukuUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.harinuku.uitests",
            infoPlist: .default,
            buildableFolders: ["HariNuku/UITests"],
            dependencies: [.target(name: "HariNuku")]
        ),
    ],
    schemes: [
        .scheme(
            name: "HariNuku",
            shared: true,
            buildAction: .buildAction(targets: ["HariNuku"]),
            testAction: .targets(["HariNukuTests"], arguments: quietLaunch)
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "HariNukuReviewTour",
            shared: true,
            buildAction: .buildAction(targets: ["HariNuku", "HariNukuUITests"]),
            testAction: .targets(["HariNukuUITests"], arguments: quietLaunch, configuration: .release)
        ),
    ]
)
