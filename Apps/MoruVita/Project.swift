import ProjectDescription

let shortVersion = "1.0"
let build = "1"

let project = Project(
    name: "MoruVita",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "MoruVita",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.moruvita",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "もるビタ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["MoruVita/Sources", "MoruVita/Resources"]
        ),
        .target(
            name: "MoruVitaTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.moruvita.tests",
            infoPlist: .default,
            buildableFolders: ["MoruVita/Tests"],
            dependencies: [.target(name: "MoruVita")]
        ),
        .target(
            name: "MoruVitaUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.moruvita.uitests",
            infoPlist: .default,
            buildableFolders: ["MoruVita/UITests"],
            dependencies: [.target(name: "MoruVita")]
        ),
    ],
    schemes: [
        .scheme(
            name: "MoruVita",
            shared: true,
            buildAction: .buildAction(targets: ["MoruVita"]),
            testAction: .targets(["MoruVitaTests"])
        ),
        // 審査用の画面収録：Release の UI テストを流して撮る。
        .scheme(
            name: "MoruVitaTour",
            shared: true,
            buildAction: .buildAction(targets: ["MoruVita", "MoruVitaUITests"]),
            testAction: .targets(["MoruVitaUITests"], configuration: .release)
        ),
    ]
)
