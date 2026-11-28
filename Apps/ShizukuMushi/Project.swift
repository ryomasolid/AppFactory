import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "ShizukuMushi",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "ShizukuMushi",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.shizukumushi",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "しずくとむし",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["ShizukuMushi/Sources", "ShizukuMushi/Resources"]
        ),
        .target(
            name: "ShizukuMushiTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.shizukumushi.tests",
            infoPlist: .default,
            buildableFolders: ["ShizukuMushi/Tests"],
            dependencies: [.target(name: "ShizukuMushi")]
        ),
        .target(
            name: "ShizukuMushiUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.shizukumushi.uitests",
            infoPlist: .default,
            buildableFolders: ["ShizukuMushi/UITests"],
            dependencies: [.target(name: "ShizukuMushi")]
        ),
    ],
    schemes: [
        .scheme(
            name: "ShizukuMushi",
            shared: true,
            buildAction: .buildAction(targets: ["ShizukuMushi"]),
            testAction: .targets(["ShizukuMushiTests"])
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "ShizukuMushiTour",
            shared: true,
            buildAction: .buildAction(targets: ["ShizukuMushi", "ShizukuMushiUITests"]),
            testAction: .targets(["ShizukuMushiUITests"], configuration: .release)
        ),
    ]
)
