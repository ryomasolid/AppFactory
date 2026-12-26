import ProjectDescription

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
        "MARKETING_VERSION": "1.0",
        "CURRENT_PROJECT_VERSION": "1",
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
                "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
            ]),
            buildableFolders: ["FerreBiyori/Sources", "FerreBiyori/Resources"]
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
