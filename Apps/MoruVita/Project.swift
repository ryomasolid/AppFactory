import ProjectDescription

let shortVersion = "1.0.1"
let build = "2"

/// 広告の効果測定に使う SKAdNetwork ID（AdMob の案内より）。
let adNetworks = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// テストと画面収録は広告なしで流す。
let quiet: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "MoruVita",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "MoruVita",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.moruvita",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "もるビタ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~2475600302",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、もるビタの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(adNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["MoruVita/Sources", "MoruVita/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "MoruVitaTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.moruvita.tests",
            infoPlist: .default,
            buildableFolders: ["MoruVita/Tests"],
            dependencies: [.target(name: "MoruVita")]
        ),
        .target(
            name: "MoruVitaUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.moruvita.uitests",
            infoPlist: .default,
            buildableFolders: ["MoruVita/UITests"],
            dependencies: [.target(name: "MoruVita")]
        ),
    ],
    schemes: [
        .scheme(
            name: "MoruVita",
            shared: true,
            buildAction: .buildAction(targets: ["MoruVita"]),
            testAction: .targets(["MoruVitaTests"], arguments: quiet)
        ),
        // 審査用の画面収録：Release の UI テストを流して撮る。
        .scheme(
            name: "MoruVitaTour",
            shared: true,
            buildAction: .buildAction(targets: ["MoruVita", "MoruVitaUITests"]),
            testAction: .targets(["MoruVitaUITests"], arguments: quiet, configuration: .release)
        ),
    ]
)
