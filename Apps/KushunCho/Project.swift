import ProjectDescription

let shortVersion = "1.0"
let build = "1"

let project = Project(
    name: "KushunCho",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "KushunCho",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.kushuncho",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "くしゅん帳",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["KushunCho/Sources", "KushunCho/Resources"]
        ),
        .target(
            name: "KushunChoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.kushuncho.tests",
            infoPlist: .default,
            buildableFolders: ["KushunCho/Tests"],
            dependencies: [.target(name: "KushunCho")]
        ),
        .target(
            name: "KushunChoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.kushuncho.uitests",
            infoPlist: .default,
            buildableFolders: ["KushunCho/UITests"],
            dependencies: [.target(name: "KushunCho")]
        ),
    ],
    schemes: [
        .scheme(
            name: "KushunCho",
            shared: true,
            buildAction: .buildAction(targets: ["KushunCho"]),
            testAction: .targets(["KushunChoTests"])
        ),
        // 審査用の画面収録：Release の UI テストを流して撮る。
        .scheme(
            name: "KushunChoWalk",
            shared: true,
            buildAction: .buildAction(targets: ["KushunCho", "KushunChoUITests"]),
            testAction: .targets(["KushunChoUITests"], configuration: .release)
        ),
    ]
)
