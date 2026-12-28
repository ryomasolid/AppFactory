import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

let shortVersion = "1.0.1"
let build = "2"

let project = Project(
    name: "KushunCho",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "KushunCho",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.kushuncho",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "くしゅん帳",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~6799406003",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、くしゅん帳の機能はすべて使えます。",
                    "SKAdNetworkItems": skAd,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["KushunCho/Sources", "KushunCho/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "KushunChoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.kushuncho.tests",
            infoPlist: .default,
            buildableFolders: ["KushunCho/Tests"],
            dependencies: [.target(name: "KushunCho")]
        ),
        .target(
            name: "KushunChoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.kushuncho.uitests",
            infoPlist: .default,
            buildableFolders: ["KushunCho/UITests"],
            dependencies: [.target(name: "KushunCho")]
        ),
    ],
    schemes: [
        .scheme(
            name: "KushunCho",
            shared: true,
            buildAction: .buildAction(targets: ["KushunCho"]),
            testAction: .targets(["KushunChoTests"])
        ),
        // 審査用の画面収録：Release の UI テストを流して撮る。
        .scheme(
            name: "KushunChoWalk",
            shared: true,
            buildAction: .buildAction(targets: ["KushunCho", "KushunChoUITests"]),
            testAction: .targets(["KushunChoUITests"], configuration: .release)
        ),
    ]
)
