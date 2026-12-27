import ProjectDescription

// ありべや — アリの巣の観察帳
let shared: SettingsDictionary = ["DEVELOPMENT_TEAM": "ZP3T7MAT5U", "CODE_SIGN_STYLE": "Automatic"]

var info: [String: Plist.Value] = [
    "CFBundleDisplayName": "ありべや", "CFBundleDevelopmentRegion": "ja",
    "CFBundleShortVersionString": "1.0", "CFBundleVersion": "1",
    "UILaunchScreen": [:], "UIUserInterfaceStyle": "Dark",
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
    "ITSAppUsesNonExemptEncryption": false,
]
info["GADApplicationIdentifier"] = "ca-app-pub-6105029932689433~3433458756"
info["NSUserTrackingUsageDescription"] = "広告の内容を、興味に近いものにするために使います。断っても、観察帳はそのまま使えます。"
info["SKAdNetworkItems"] = .array(["cstr6suwn9", "4fzdc2evr5", "2u9pt9hc89", "8s468mfl3y", "klf5c3l5u5", "ppxm28t8ap", "424m5254lk", "uw77j35x4d", "578prtvx9j", "4dzt52r2t5", "gta9lk7p23", "e5fvkxwrpn", "zq492l623r", "3qcr597p9d", "3rd42ekr43"].map { .dictionary(["SKAdNetworkIdentifier": "\($0).skadnetwork"]) })

let project = Project(
    name: "Aribeya",
    settings: .settings(base: shared),
    targets: [
        .target(name: "Aribeya", destinations: .init([.iPhone]), product: .app, bundleId: "tech.sesame.aribeya", deploymentTargets: .iOS("17.0"),
                infoPlist: .extendingDefault(with: info), buildableFolders: ["Nest"], dependencies: [.external(name: "GoogleMobileAds")]),
        .target(name: "NestTests", destinations: .init([.iPhone]), product: .unitTests, bundleId: "tech.sesame.aribeya.nesttests", deploymentTargets: .iOS("17.0"),
                buildableFolders: ["NestTests"], dependencies: [.target(name: "Aribeya")]),
        .target(name: "NestDig", destinations: .init([.iPhone]), product: .uiTests, bundleId: "tech.sesame.aribeya.nestdig", deploymentTargets: .iOS("17.0"),
                buildableFolders: ["NestDig"], dependencies: [.target(name: "Aribeya")]),
    ],
    schemes: [
        .scheme(name: "Aribeya", shared: true, buildAction: .buildAction(targets: ["Aribeya"]), testAction: .targets(["NestTests"], arguments: .arguments(launchArguments: [.launchArgument(name: "-plain", isEnabled: true)]))),
        .scheme(name: "NestDig", shared: true, buildAction: .buildAction(targets: ["Aribeya", "NestDig"]), testAction: .targets(["NestDig"], configuration: .release)),
    ]
)
