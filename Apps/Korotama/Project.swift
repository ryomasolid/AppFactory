import ProjectDescription

/// ころたま — うずらのたまごと暮らしの記録
let settings: SettingsDictionary = [
    "CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
    "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1",
]

func bundle(_ name: String, _ kind: Product, _ suffix: String = "", plist: InfoPlist = .default, needs: [TargetDependency] = []) -> Target {
    .target(name: name, destinations: [.iPhone], product: kind, bundleId: "tech.sesame.korotama" + suffix, deploymentTargets: .iOS("17.0"),
            infoPlist: plist, buildableFolders: [.folder("\(kind == .app ? "Coop" : name)")], dependencies: needs)
}

let project = Project(
    name: "Korotama",
    settings: .settings(base: settings),
    targets: [
        bundle("Korotama", .app, plist: .extendingDefault(with: [
            "CFBundleDisplayName": "ころたま", "CFBundleDevelopmentRegion": "ja",
            "CFBundleShortVersionString": "$(MARKETING_VERSION)", "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
            "UILaunchScreen": .dictionary([:]), "UIUserInterfaceStyle": "Light", "ITSAppUsesNonExemptEncryption": false,
            "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        ])),
        bundle("CoopTests", .unitTests, ".CoopTests", needs: [.target(name: "Korotama")]),
        bundle("CoopStroll", .uiTests, ".CoopStroll", needs: [.target(name: "Korotama")]),
    ],
    schemes: [
        .scheme(name: "Korotama", shared: true, buildAction: .buildAction(targets: ["Korotama"]), testAction: .targets(["CoopTests"])),
        .scheme(name: "CoopStroll", shared: true, buildAction: .buildAction(targets: ["Korotama", "CoopStroll"]), testAction: .targets(["CoopStroll"], configuration: .release)),
    ]
)
