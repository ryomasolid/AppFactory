import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "YoruMomo",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "YoruMomo",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.yorumomo",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "よるモモ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["YoruMomo/Sources", "YoruMomo/Resources"]
        ),
        .target(
            name: "YoruMomoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.yorumomo.tests",
            infoPlist: .default,
            buildableFolders: ["YoruMomo/Tests"],
            dependencies: [.target(name: "YoruMomo")]
        ),
        .target(
            name: "YoruMomoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.yorumomo.uitests",
            infoPlist: .default,
            buildableFolders: ["YoruMomo/UITests"],
            dependencies: [.target(name: "YoruMomo")]
        ),
    ],
    schemes: [
        .scheme(
            name: "YoruMomo",
            shared: true,
            buildAction: .buildAction(targets: ["YoruMomo"]),
            testAction: .targets(["YoruMomoTests"])
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "YoruMomoWalk",
            shared: true,
            buildAction: .buildAction(targets: ["YoruMomo", "YoruMomoUITests"]),
            testAction: .targets(["YoruMomoUITests"], configuration: .release)
        ),
    ]
)
