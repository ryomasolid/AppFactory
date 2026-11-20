import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

/// AdMob が案内している SKAdNetwork の ID。
let adNetworks = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// テストと審査用の録画では、広告・同意・ATT を出さない。
let quiet: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "UsaMogu",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "UsaMogu",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.usamogu",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "うさもぐ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // TODO: AdMob に登録したら本番のアプリ ID に替える（いまは Google の見本 ID）。
                    "GADApplicationIdentifier": "ca-app-pub-3940256099942544~1458002511",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、うさもぐはすべて使えます。",
                    "SKAdNetworkItems": .array(adNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["UsaMogu/Sources", "UsaMogu/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "UsaMoguTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.usamogu.tests",
            infoPlist: .default,
            buildableFolders: ["UsaMogu/Tests"],
            dependencies: [.target(name: "UsaMogu")]
        ),
        .target(
            name: "UsaMoguUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.usamogu.uitests",
            infoPlist: .default,
            buildableFolders: ["UsaMogu/UITests"],
            dependencies: [.target(name: "UsaMogu")]
        ),
    ],
    schemes: [
        .scheme(
            name: "UsaMogu",
            shared: true,
            buildAction: .buildAction(targets: ["UsaMogu"]),
            testAction: .targets(["UsaMoguTests"], arguments: quiet)
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "UsaMoguWalkthrough",
            shared: true,
            buildAction: .buildAction(targets: ["UsaMogu", "UsaMoguUITests"]),
            testAction: .targets(["UsaMoguUITests"], arguments: quiet, configuration: .release)
        ),
    ]
)
