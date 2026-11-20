import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

/// AdMob の案内に並んでいる SKAdNetwork ID。
let networkIDs = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// テストと審査の録画では広告を止める。
let noAdsLaunch: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "NekoChikko",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "NekoChikko",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.nekochikko",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ねこちっこ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // TODO: AdMob 登録後に本番 ID へ（いまは Google のサンプル）。
                    "GADApplicationIdentifier": "ca-app-pub-3940256099942544~1458002511",
                    "NSUserTrackingUsageDescription": "あなたの興味に近い広告を表示するために使います。許可しなくても、ねこちっこはすべての機能を使えます。",
                    "SKAdNetworkItems": .array(networkIDs.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["NekoChikko/Sources", "NekoChikko/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "NekoChikkoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.nekochikko.tests",
            infoPlist: .default,
            buildableFolders: ["NekoChikko/Tests"],
            dependencies: [.target(name: "NekoChikko")]
        ),
        .target(
            name: "NekoChikkoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.nekochikko.uitests",
            infoPlist: .default,
            buildableFolders: ["NekoChikko/UITests"],
            dependencies: [.target(name: "NekoChikko")]
        ),
    ],
    schemes: [
        .scheme(
            name: "NekoChikko",
            shared: true,
            buildAction: .buildAction(targets: ["NekoChikko"]),
            testAction: .targets(["NekoChikkoTests"], arguments: noAdsLaunch)
        ),
        // 審査用の画面収録（Release で流す）。
        .scheme(
            name: "NekoChikkoWalkthrough",
            shared: true,
            buildAction: .buildAction(targets: ["NekoChikko", "NekoChikkoUITests"]),
            testAction: .targets(["NekoChikkoUITests"], arguments: noAdsLaunch, configuration: .release)
        ),
    ]
)
