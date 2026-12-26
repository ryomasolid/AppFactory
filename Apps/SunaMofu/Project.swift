import ProjectDescription

// すなもふ（チンチラ）。アプリ本体・計算のテスト・画面めぐりの3つ。
func part(_ name: String, _ product: Product, id: String, folder: String, info: InfoPlist = .default, needs: [TargetDependency] = []) -> Target {
    .target(name: name, destinations: [.iPhone], product: product, bundleId: id, deploymentTargets: .iOS("17.0"),
            infoPlist: info, buildableFolders: [.folder(.relativeToManifest(folder))], dependencies: needs)
}

let plist: InfoPlist = .extendingDefault(with: [
    "CFBundleDisplayName": "すなもふ",
    "CFBundleDevelopmentRegion": "ja",
    "CFBundleShortVersionString": "$(MARKETING_VERSION)",
    "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
    "ITSAppUsesNonExemptEncryption": false,
    "UILaunchScreen": .dictionary([:]),
    "UIUserInterfaceStyle": "Light",
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
])

let project = Project(
    name: "SunaMofu",
    settings: .settings(base: ["DEVELOPMENT_TEAM": "ZP3T7MAT5U", "CODE_SIGN_STYLE": "Automatic", "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1"]),
    targets: [
        part("SunaMofu", .app, id: "tech.sesame.sunamofu", folder: "Sunamofu", info: plist),
        part("SunamofuTests", .unitTests, id: "tech.sesame.sunamofu.tests", folder: "SunamofuTests", needs: [.target(name: "SunaMofu")]),
        part("SunamofuTour", .uiTests, id: "tech.sesame.sunamofu.tour", folder: "SunamofuTour", needs: [.target(name: "SunaMofu")]),
    ],
    schemes: [
        .scheme(name: "SunaMofu", shared: true, buildAction: .buildAction(targets: ["SunaMofu"]), testAction: .targets(["SunamofuTests"])),
        .scheme(name: "SunamofuTour", shared: true, buildAction: .buildAction(targets: ["SunaMofu", "SunamofuTour"]), testAction: .targets(["SunamofuTour"], configuration: .release)),
    ]
)
