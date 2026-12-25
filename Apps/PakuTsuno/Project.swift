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
    name: "PakuTsuno",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "PakuTsuno",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.pakutsuno",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ぱくつの",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // AdMob「ぱくつの」（2026-12-25 登録）。
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~7147001736",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、ぱくつのの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(skAdNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["PakuTsuno/Sources", "PakuTsuno/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "PakuTsunoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.pakutsuno.tests",
            infoPlist: .default,
            buildableFolders: ["PakuTsuno/Tests"],
            dependencies: [.target(name: "PakuTsuno")]
        ),
        .target(
            name: "PakuTsunoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.pakutsuno.uitests",
            infoPlist: .default,
            buildableFolders: ["PakuTsuno/UITests"],
            dependencies: [.target(name: "PakuTsuno")]
        ),
    ],
    schemes: [
        .scheme(
            name: "PakuTsuno",
            shared: true,
            buildAction: .buildAction(targets: ["PakuTsuno"]),
            testAction: .targets(["PakuTsunoTests"], arguments: withoutAds)
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "PakuTsunoWalk",
            shared: true,
            buildAction: .buildAction(targets: ["PakuTsuno", "PakuTsunoUITests"]),
            testAction: .targets(["PakuTsunoUITests"], arguments: withoutAds, configuration: .release)
        ),
    ]
)
