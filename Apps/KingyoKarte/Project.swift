import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "KingyoKarte",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "KingyoKarte",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.kingyokarte",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "金魚カルテ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["KingyoKarte/Sources", "KingyoKarte/Resources"]
        ),
        .target(
            name: "KingyoKarteTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.kingyokarte.tests",
            infoPlist: .default,
            buildableFolders: ["KingyoKarte/Tests"],
            dependencies: [.target(name: "KingyoKarte")]
        ),
        .target(
            name: "KingyoKarteUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.kingyokarte.uitests",
            infoPlist: .default,
            buildableFolders: ["KingyoKarte/UITests"],
            dependencies: [.target(name: "KingyoKarte")]
        ),
    ],
    schemes: [
        .scheme(
            name: "KingyoKarte",
            shared: true,
            buildAction: .buildAction(targets: ["KingyoKarte"]),
            testAction: .targets(["KingyoKarteTests"])
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "KingyoKarteReviewRun",
            shared: true,
            buildAction: .buildAction(targets: ["KingyoKarte", "KingyoKarteUITests"]),
            testAction: .targets(["KingyoKarteUITests"], configuration: .release)
        ),
    ]
)
