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
    name: "HireToAwa",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "HireToAwa",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.hiretoawa",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ひれとあわ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                    // AdMob「ひれとあわ」（2026-12-25 登録）。
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~9557542657",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、ひれとあわの機能はすべて使えます。",
                    "SKAdNetworkItems": .array(skAdNetworks.map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) }),
                ]
            ),
            buildableFolders: ["HireToAwa/Sources", "HireToAwa/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "HireToAwaTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.hiretoawa.tests",
            infoPlist: .default,
            buildableFolders: ["HireToAwa/Tests"],
            dependencies: [.target(name: "HireToAwa")]
        ),
        .target(
            name: "HireToAwaUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.hiretoawa.uitests",
            infoPlist: .default,
            buildableFolders: ["HireToAwa/UITests"],
            dependencies: [.target(name: "HireToAwa")]
        ),
    ],
    schemes: [
        .scheme(
            name: "HireToAwa",
            shared: true,
            buildAction: .buildAction(targets: ["HireToAwa"]),
            testAction: .targets(["HireToAwaTests"], arguments: withoutAds)
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "HireToAwaWalk",
            shared: true,
            buildAction: .buildAction(targets: ["HireToAwa", "HireToAwaUITests"]),
            testAction: .targets(["HireToAwaUITests"], arguments: withoutAds, configuration: .release)
        ),
    ]
)
