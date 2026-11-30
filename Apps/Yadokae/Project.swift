import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "Yadokae",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "Yadokae",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.yadokae",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "やどかえ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["Yadokae/Sources", "Yadokae/Resources"]
        ),
        .target(
            name: "YadokaeTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.yadokae.tests",
            infoPlist: .default,
            buildableFolders: ["Yadokae/Tests"],
            dependencies: [.target(name: "Yadokae")]
        ),
        .target(
            name: "YadokaeUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.yadokae.uitests",
            infoPlist: .default,
            buildableFolders: ["Yadokae/UITests"],
            dependencies: [.target(name: "Yadokae")]
        ),
    ],
    schemes: [
        .scheme(
            name: "Yadokae",
            shared: true,
            buildAction: .buildAction(targets: ["Yadokae"]),
            testAction: .targets(["YadokaeTests"])
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "YadokaeWalk",
            shared: true,
            buildAction: .buildAction(targets: ["Yadokae", "YadokaeUITests"]),
            testAction: .targets(["YadokaeUITests"], configuration: .release)
        ),
    ]
)
