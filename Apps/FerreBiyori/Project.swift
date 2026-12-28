import ProjectDescription

/// 広告の効果測定（SKAdNetwork）の ID。AdMob の案内より。
let skAd: Plist.Value = .array("cstr6suwn9 4fzdc2evr5 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap 424m5254lk uw77j35x4d 578prtvx9j 4dzt52r2t5 gta9lk7p23 e5fvkxwrpn zq492l623r 3qcr597p9d 3rd42ekr43"
    .split(separator: " ").map { .dictionary(["SKAdNetworkIdentifier": .string("\($0).skadnetwork")]) })

let name = "FerreBiyori"
let bundle = "tech.sesame.ferrebiyori"

func testBundle(_ suffix: String, _ product: Product, _ id: String) -> Target {
    .target(
        name: name + suffix, destinations: [.iPhone], product: product, bundleId: "\(bundle).\(id)",
        deploymentTargets: .iOS("17.0"), infoPlist: .default,
        buildableFolders: [.folder(.relativeToManifest("\(name)/\(suffix)"))], dependencies: [.target(name: name)]
    )
}

let project = Project(
    name: name,
    settings: .settings(base: [
        "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
        "CODE_SIGN_STYLE": "Automatic",
        "MARKETING_VERSION": "1.0.1",
        "CURRENT_PROJECT_VERSION": "2",
    ]),
    targets: [
        .target(
            name: name, destinations: [.iPhone], product: .app, bundleId: bundle,
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(with: [
                "UILaunchScreen": .dictionary([:]),
                "CFBundleDisplayName": "ふぇれびより",
                "CFBundleDevelopmentRegion": "ja",
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "ITSAppUsesNonExemptEncryption": false,
                "GADApplicationIdentifier": "ca-app-pub-6105029932689433~7402041237",
                "NSUserTrackingUsageDescription": "興味に合った広告を出すために使います。許可しなくても、ふぇれびよりの機能はすべて使えます。",
                "SKAdNetworkItems": skAd,
                "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
            ]),
            buildableFolders: ["FerreBiyori/Sources", "FerreBiyori/Resources"],
            dependencies: [.external(name: "GoogleMobileAds")]
        ),
        testBundle("Tests", .unitTests, "tests"),
        testBundle("UITests", .uiTests, "uitests"),
    ],
    schemes: [
        .scheme(name: name, shared: true, buildAction: .buildAction(targets: ["FerreBiyori"]),
                testAction: .targets(["FerreBiyoriTests"])),
        // 画面をひととおり触る（Release で流す。審査用の録画にも使う）。
        .scheme(name: "FerreBiyoriStroll", shared: true, buildAction: .buildAction(targets: ["FerreBiyori", "FerreBiyoriUITests"]),
                testAction: .targets(["FerreBiyoriUITests"], configuration: .release)),
    ]
)
