import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "EraFusa",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "EraFusa",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.erafusa",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "えらふさ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["EraFusa/Sources", "EraFusa/Resources"]
        ),
        .target(
            name: "EraFusaTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.erafusa.tests",
            infoPlist: .default,
            buildableFolders: ["EraFusa/Tests"],
            dependencies: [.target(name: "EraFusa")]
        ),
        .target(
            name: "EraFusaUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.erafusa.uitests",
            infoPlist: .default,
            buildableFolders: ["EraFusa/UITests"],
            dependencies: [.target(name: "EraFusa")]
        ),
    ],
    schemes: [
        .scheme(
            name: "EraFusa",
            shared: true,
            buildAction: .buildAction(targets: ["EraFusa"]),
            testAction: .targets(["EraFusaTests"])
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "EraFusaWalk",
            shared: true,
            buildAction: .buildAction(targets: ["EraFusa", "EraFusaUITests"]),
            testAction: .targets(["EraFusaUITests"], configuration: .release)
        ),
    ]
)
