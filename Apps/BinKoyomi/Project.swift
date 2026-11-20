import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

/// SKAdNetwork の ID（AdMob の案内どおり）。
let skanIDs = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// 単体テストと審査用の録画は広告なしで起動する。
let adFree: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "BinKoyomi",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "BinKoyomi",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.binkoyomi",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ビンこよみ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // TODO: AdMob に登録したら本番のアプリ ID に（いまは Google の見本）。
                    "GADApplicationIdentifier": "ca-app-pub-3940256099942544~1458002511",
                    "NSUserTrackingUsageDescription": "興味に合いそうな広告を出すために使います。許可しなくても、ビンこよみの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(skanIDs.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["BinKoyomi/Sources", "BinKoyomi/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "BinKoyomiTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.binkoyomi.tests",
            infoPlist: .default,
            buildableFolders: ["BinKoyomi/Tests"],
            dependencies: [.target(name: "BinKoyomi")]
        ),
        .target(
            name: "BinKoyomiUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.binkoyomi.uitests",
            infoPlist: .default,
            buildableFolders: ["BinKoyomi/UITests"],
            dependencies: [.target(name: "BinKoyomi")]
        ),
    ],
    schemes: [
        .scheme(
            name: "BinKoyomi",
            shared: true,
            buildAction: .buildAction(targets: ["BinKoyomi"]),
            testAction: .targets(["BinKoyomiTests"], arguments: adFree)
        ),
        // 審査用の画面収録（Release）。
        .scheme(
            name: "BinKoyomiWalkthrough",
            shared: true,
            buildAction: .buildAction(targets: ["BinKoyomi", "BinKoyomiUITests"]),
            testAction: .targets(["BinKoyomiUITests"], arguments: adFree, configuration: .release)
        ),
    ]
)
