import ProjectDescription

let id = "tech.sesame.degurashi"
let base: SettingsDictionary = [
    "CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
    "CURRENT_PROJECT_VERSION": "1", "MARKETING_VERSION": "1.0",
]
let info: [String: Plist.Value] = [
    "CFBundleDevelopmentRegion": "ja",
    "CFBundleDisplayName": "でぐらし",
    "CFBundleShortVersionString": "$(MARKETING_VERSION)",
    "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
    "ITSAppUsesNonExemptEncryption": false,
    "UIUserInterfaceStyle": "Light",
    "UILaunchScreen": .dictionary([:]),
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
]

let project = Project(
    name: "Degurashi",
    settings: .settings(base: base),
    targets: [
        .target(name: "Degurashi", destinations: [.iPhone], product: .app, bundleId: id, deploymentTargets: .iOS("17.0"),
                infoPlist: .extendingDefault(with: info), buildableFolders: ["Main"]),
        .target(name: "LogicTests", destinations: [.iPhone], product: .unitTests, bundleId: id + ".logic", deploymentTargets: .iOS("17.0"),
                buildableFolders: ["LogicTests"], dependencies: [.target(name: "Degurashi")]),
        .target(name: "ScreenTests", destinations: [.iPhone], product: .uiTests, bundleId: id + ".screen", deploymentTargets: .iOS("17.0"),
                buildableFolders: ["ScreenTests"], dependencies: [.target(name: "Degurashi")]),
    ],
    schemes: [
        .scheme(name: "Degurashi", shared: true, buildAction: .buildAction(targets: ["Degurashi"]), testAction: .targets(["LogicTests"])),
        .scheme(name: "ScreenTests", shared: true, buildAction: .buildAction(targets: ["Degurashi", "ScreenTests"]), testAction: .targets(["ScreenTests"], configuration: .release)),
    ]
)
