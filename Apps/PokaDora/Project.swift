import ProjectDescription

/// ぽかドラ — フトアゴヒゲトカゲのひなたぼっこ帳
let settings: SettingsDictionary = [
    "CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
    "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1",
]

func bundle(_ name: String, _ kind: Product, _ suffix: String = "", plist: InfoPlist = .default, needs: [TargetDependency] = []) -> Target {
    .target(name: name, destinations: [.iPhone], product: kind, bundleId: "tech.sesame.pokadora" + suffix, deploymentTargets: .iOS("17.0"),
            infoPlist: plist, buildableFolders: [.folder("\(kind == .app ? "Cage" : name)")], dependencies: needs)
}

let project = Project(
    name: "PokaDora",
    settings: .settings(base: settings),
    targets: [
        bundle("PokaDora", .app, plist: .extendingDefault(with: [
            "CFBundleDisplayName": "ぽかドラ", "CFBundleDevelopmentRegion": "ja",
            "CFBundleShortVersionString": "$(MARKETING_VERSION)", "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
            "UILaunchScreen": .dictionary([:]), "UIUserInterfaceStyle": "Light", "ITSAppUsesNonExemptEncryption": false,
            "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        ])),
        bundle("CageTests", .unitTests, ".CageTests", needs: [.target(name: "PokaDora")]),
        bundle("CageStroll", .uiTests, ".CageStroll", needs: [.target(name: "PokaDora")]),
    ],
    schemes: [
        .scheme(name: "PokaDora", shared: true, buildAction: .buildAction(targets: ["PokaDora"]), testAction: .targets(["CageTests"])),
        .scheme(name: "CageStroll", shared: true, buildAction: .buildAction(targets: ["PokaDora", "CageStroll"]), testAction: .targets(["CageStroll"], configuration: .release)),
    ]
)
