import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "PythonGohan",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "PythonGohan",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.pythongohan",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "パイソンごはん",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["PythonGohan/Sources", "PythonGohan/Resources"]
        ),
        .target(
            name: "PythonGohanTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.pythongohan.tests",
            infoPlist: .default,
            buildableFolders: ["PythonGohan/Tests"],
            dependencies: [.target(name: "PythonGohan")]
        ),
        .target(
            name: "PythonGohanUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.pythongohan.uitests",
            infoPlist: .default,
            buildableFolders: ["PythonGohan/UITests"],
            dependencies: [.target(name: "PythonGohan")]
        ),
    ],
    schemes: [
        .scheme(
            name: "PythonGohan",
            shared: true,
            buildAction: .buildAction(targets: ["PythonGohan"]),
            testAction: .targets(["PythonGohanTests"])
        ),
        // 審査に添える画面収録用（Release）。
        .scheme(
            name: "PythonGohanReviewWalk",
            shared: true,
            buildAction: .buildAction(targets: ["PythonGohan", "PythonGohanUITests"]),
            testAction: .targets(["PythonGohanUITests"], configuration: .release)
        ),
    ]
)
