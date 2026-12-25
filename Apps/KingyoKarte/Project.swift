import ProjectDescription

let marketingVersion = "1.0.1"
let buildNumber = "2"

/// AdMob の SKAdNetwork ID（Google の案内より）。
let skAdNetworks = [
    "cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5",
    "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5",
    "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43",
]

/// 単体テストと画面収録では広告を出さない。
let withoutAds: Arguments = .arguments(launchArguments: [.launchArgument(name: "-noAds", isEnabled: true)])

let project = Project(
    name: "KingyoKarte",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "KingyoKarte",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.kingyokarte",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "金魚カルテ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // AdMob「金魚カルテ」（2026-12-25 登録）。
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~8052889297",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、金魚カルテの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(skAdNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["KingyoKarte/Sources", "KingyoKarte/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "KingyoKarteTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.kingyokarte.tests",
            infoPlist: .default,
            buildableFolders: ["KingyoKarte/Tests"],
            dependencies: [.target(name: "KingyoKarte")]
        ),
        .target(
            name: "KingyoKarteUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.kingyokarte.uitests",
            infoPlist: .default,
            buildableFolders: ["KingyoKarte/UITests"],
            dependencies: [.target(name: "KingyoKarte")]
        ),
    ],
    schemes: [
        .scheme(
            name: "KingyoKarte",
            shared: true,
            buildAction: .buildAction(targets: ["KingyoKarte"]),
            testAction: .targets(["KingyoKarteTests"], arguments: withoutAds)
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "KingyoKarteReviewRun",
            shared: true,
            buildAction: .buildAction(targets: ["KingyoKarte", "KingyoKarteUITests"]),
            testAction: .targets(["KingyoKarteUITests"], arguments: withoutAds, configuration: .release)
        ),
    ]
)
