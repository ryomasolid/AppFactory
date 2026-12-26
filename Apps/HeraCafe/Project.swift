import ProjectDescription

let shortVersion = "1.0"
let build = "1"

let project = Project(
    name: "HeraCafe",
    settings: .settings(
        base: [
            "DEVELOPMENT_TEAM": "ZP3T7MAT5U",
            "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
        ]
    ),
    targets: [
        .target(
            name: "HeraCafe",
            destinations: [.iPhone],
            product: .app,
            bundleId: "tech.sesame.heracafe",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "UILaunchScreen": .dictionary([:]),
                    "CFBundleDisplayName": "へらカフェ",
                    "CFBundleDevelopmentRegion": "ja",
                    "CFBundleShortVersionString": .string(shortVersion),
                    "CFBundleVersion": .string(build),
                    "ITSAppUsesNonExemptEncryption": false,
                    "UISupportedInterfaceOrientations": .array([.string("UIInterfaceOrientationPortrait")]),
                ]
            ),
            buildableFolders: ["HeraCafe/Sources", "HeraCafe/Resources"]
        ),
        .target(
            name: "HeraCafeTests",
            destinations: [.iPhone],
            product: .unitTests,
            bundleId: "tech.sesame.heracafe.tests",
            infoPlist: .default,
            buildableFolders: ["HeraCafe/Tests"],
            dependencies: [.target(name: "HeraCafe")]
        ),
        .target(
            name: "HeraCafeUITests",
            destinations: [.iPhone],
            product: .uiTests,
            bundleId: "tech.sesame.heracafe.uitests",
            infoPlist: .default,
            buildableFolders: ["HeraCafe/UITests"],
            dependencies: [.target(name: "HeraCafe")]
        ),
    ],
    schemes: [
        .scheme(
            name: "HeraCafe",
            shared: true,
            buildAction: .buildAction(targets: ["HeraCafe"]),
            testAction: .targets(["HeraCafeTests"])
        ),
        // 審査用の画面収録：Release の UI テストを流して撮る。
        .scheme(
            name: "HeraCafeSteps",
            shared: true,
            buildAction: .buildAction(targets: ["HeraCafe", "HeraCafeUITests"]),
            testAction: .targets(["HeraCafeUITests"], configuration: .release)
        ),
    ]
)
