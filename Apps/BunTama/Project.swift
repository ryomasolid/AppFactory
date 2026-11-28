import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "BunTama",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "BunTama",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.buntama",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ぶんたま",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["BunTama/Sources", "BunTama/Resources"]
        ),
        .target(
            name: "BunTamaTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.buntama.tests",
            infoPlist: .default,
            buildableFolders: ["BunTama/Tests"],
            dependencies: [.target(name: "BunTama")]
        ),
        .target(
            name: "BunTamaUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.buntama.uitests",
            infoPlist: .default,
            buildableFolders: ["BunTama/UITests"],
            dependencies: [.target(name: "BunTama")]
        ),
    ],
    schemes: [
        .scheme(
            name: "BunTama",
            shared: true,
            buildAction: .buildAction(targets: ["BunTama"]),
            testAction: .targets(["BunTamaTests"])
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "BunTamaWalkthrough",
            shared: true,
            buildAction: .buildAction(targets: ["BunTama", "BunTamaUITests"]),
            testAction: .targets(["BunTamaUITests"], configuration: .release)
        ),
    ]
)
