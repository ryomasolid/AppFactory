import ProjectDescription

/// つぶえび — ビーシュリンプの抱卵と水の記録
let settings: SettingsDictionary = [
    "CODE_SIGN_STYLE": "Automatic", "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
    "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1",
]

func bundle(_ name: String, _ kind: Product, _ suffix: String = "", plist: InfoPlist = .default, needs: [TargetDependency] = []) -> Target {
    .target(name: name, destinations: [.iPhone], product: kind, bundleId: "tech.sesame.tsubuebi" + suffix, deploymentTargets: .iOS("17.0"),
            infoPlist: plist, buildableFolders: [.folder("\(kind == .app ? "Tank" : name)")], dependencies: needs)
}

let project = Project(
    name: "TsubuEbi",
    settings: .settings(base: settings),
    targets: [
        bundle("TsubuEbi", .app, plist: .extendingDefault(with: [
            "CFBundleDisplayName": "つぶえび", "CFBundleDevelopmentRegion": "ja",
            "CFBundleShortVersionString": "$(MARKETING_VERSION)", "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
            "UILaunchScreen": .dictionary([:]), "UIUserInterfaceStyle": "Dark", "ITSAppUsesNonExemptEncryption": false,
            "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        ])),
        bundle("TankTests", .unitTests, ".TankTests", needs: [.target(name: "TsubuEbi")]),
        bundle("TankStroll", .uiTests, ".TankStroll", needs: [.target(name: "TsubuEbi")]),
    ],
    schemes: [
        .scheme(name: "TsubuEbi", shared: true, buildAction: .buildAction(targets: ["TsubuEbi"]), testAction: .targets(["TankTests"])),
        .scheme(name: "TankStroll", shared: true, buildAction: .buildAction(targets: ["TsubuEbi", "TankStroll"]), testAction: .targets(["TankStroll"], configuration: .release)),
    ]
)
