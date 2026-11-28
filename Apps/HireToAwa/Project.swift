import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "HireToAwa",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "HireToAwa",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.hiretoawa",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ひれとあわ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["HireToAwa/Sources", "HireToAwa/Resources"]
        ),
        .target(
            name: "HireToAwaTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.hiretoawa.tests",
            infoPlist: .default,
            buildableFolders: ["HireToAwa/Tests"],
            dependencies: [.target(name: "HireToAwa")]
        ),
        .target(
            name: "HireToAwaUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.hiretoawa.uitests",
            infoPlist: .default,
            buildableFolders: ["HireToAwa/UITests"],
            dependencies: [.target(name: "HireToAwa")]
        ),
    ],
    schemes: [
        .scheme(
            name: "HireToAwa",
            shared: true,
            buildAction: .buildAction(targets: ["HireToAwa"]),
            testAction: .targets(["HireToAwaTests"])
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "HireToAwaWalk",
            shared: true,
            buildAction: .buildAction(targets: ["HireToAwa", "HireToAwaUITests"]),
            testAction: .targets(["HireToAwaUITests"], configuration: .release)
        ),
    ]
)
