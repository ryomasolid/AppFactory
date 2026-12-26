import ProjectDescription

let phone: Destinations = [.iPhone]
let ios17: DeploymentTargets = .iOS("17.0")

let app = Target.target(
    name: "TosakaDiary",
    destinations: phone,
    product: .app,
    bundleId: "tech.sesame.tosakadiary",
    deploymentTargets: ios17,
    infoPlist: .extendingDefault(with: [
        "CFBundleDisplayName": "とさか日記",
        "CFBundleDevelopmentRegion": "ja",
        "CFBundleShortVersionString": "$(MARKETING_VERSION)",
        "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
        "UILaunchScreen": .dictionary([:]),
        "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
        "ITSAppUsesNonExemptEncryption": false,
    ]),
    buildableFolders: ["App"]
)

let checks = Target.target(
    name: "TosakaChecks", destinations: phone, product: .unitTests, bundleId: "tech.sesame.tosakadiary.checks",
    deploymentTargets: ios17, infoPlist: .default, buildableFolders: ["Checks"], dependencies: [.target(name: "TosakaDiary")]
)

let walk = Target.target(
    name: "TosakaWalk", destinations: phone, product: .uiTests, bundleId: "tech.sesame.tosakadiary.walk",
    deploymentTargets: ios17, infoPlist: .default, buildableFolders: ["Walk"], dependencies: [.target(name: "TosakaDiary")]
)

let project = Project(
    name: "TosakaDiary",
    settings: .settings(base: [
        "MARKETING_VERSION": "1.0",
        "CURRENT_PROJECT_VERSION": "1",
        "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
        "CODE_SIGN_STYLE": "Automatic",
    ]),
    targets: [app, checks, walk],
    schemes: [
        .scheme(name: "TosakaDiary", shared: true, buildAction: .buildAction(targets: ["TosakaDiary"]), testAction: .targets(["TosakaChecks"])),
        .scheme(name: "TosakaWalk", shared: true, buildAction: .buildAction(targets: ["TosakaDiary", "TosakaWalk"]), testAction: .targets(["TosakaWalk"], configuration: .release)),
    ]
)
