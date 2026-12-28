import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

let shortVersion = "1.0.1"
let build = "2"

let project = Project(
    name: "HeraCafe",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "HeraCafe",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.heracafe",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "へらカフェ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "GADApplicationIdentifier": "ca-app-pub-6105029932689433~1547079322",
                    "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、へらカフェの機能はすべて使えます。",
                    "SKAdNetworkItems": skAd,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["HeraCafe/Sources", "HeraCafe/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        .target(
            name: "HeraCafeTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.heracafe.tests",
            infoPlist: .default,
            buildableFolders: ["HeraCafe/Tests"],
            dependencies: [.target(name: "HeraCafe")]
        ),
        .target(
            name: "HeraCafeUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.heracafe.uitests",
            infoPlist: .default,
            buildableFolders: ["HeraCafe/UITests"],
            dependencies: [.target(name: "HeraCafe")]
        ),
    ],
    schemes: [
        .scheme(
            name: "HeraCafe",
            shared: true,
            buildAction: .buildAction(targets: ["HeraCafe"]),
            testAction: .targets(["HeraCafeTests"])
        ),
        // 審査用の画面収録：Release の UI テストを流して撮る。
        .scheme(
            name: "HeraCafeSteps",
            shared: true,
            buildAction: .buildAction(targets: ["HeraCafe", "HeraCafeUITests"]),
            testAction: .targets(["HeraCafeUITests"], configuration: .release)
        ),
    ]
)
