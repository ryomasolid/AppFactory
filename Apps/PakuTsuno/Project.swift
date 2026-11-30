import ProjectDescription

let marketingVersion = "1.0"
let buildNumber = "1"

let project = Project(
    name: "PakuTsuno",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "PakuTsuno",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.pakutsuno",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "ぱくつの",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(marketingVersion),
                    "CFBundleVersion": .string(buildNumber),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["PakuTsuno/Sources", "PakuTsuno/Resources"]
        ),
        .target(
            name: "PakuTsunoTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.pakutsuno.tests",
            infoPlist: .default,
            buildableFolders: ["PakuTsuno/Tests"],
            dependencies: [.target(name: "PakuTsuno")]
        ),
        .target(
            name: "PakuTsunoUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.pakutsuno.uitests",
            infoPlist: .default,
            buildableFolders: ["PakuTsuno/UITests"],
            dependencies: [.target(name: "PakuTsuno")]
        ),
    ],
    schemes: [
        .scheme(
            name: "PakuTsuno",
            shared: true,
            buildAction: .buildAction(targets: ["PakuTsuno"]),
            testAction: .targets(["PakuTsunoTests"])
        ),
        // 審査に添える画面収録（Release で UI テストを流す）。
        .scheme(
            name: "PakuTsunoWalk",
            shared: true,
            buildAction: .buildAction(targets: ["PakuTsuno", "PakuTsunoUITests"]),
            testAction: .targets(["PakuTsunoUITests"], configuration: .release)
        ),
    ]
)
