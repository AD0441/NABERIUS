// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "Naberius", defaultLocalization: "es", platforms: [.macOS(.v14)], products: [.library(name: "NaberiusCore", targets: ["NaberiusCore"]), .executable(name: "Naberius", targets: ["Naberius"])], dependencies:[.package(url:"https://github.com/mgriebling/SwiftMath.git",revision:"dc079d84dfdc2f782a124c1506d025ed15967f4e")], targets: [
    .target(name: "CSyncTeX", cSettings: [.define("SYNCTEX_USE_LOCAL_HEADER")], linkerSettings: [.linkedLibrary("z")]),
    .target(name: "NaberiusCore", dependencies: ["CSyncTeX"], resources: [.copy("Resources"), .process("Localization")], swiftSettings: [.swiftLanguageMode(.v6), .enableUpcomingFeature("NonisolatedNonsendingByDefault")]),
    .executableTarget(name: "Naberius", dependencies: ["NaberiusCore",.product(name:"SwiftMath",package:"SwiftMath")], swiftSettings: [.swiftLanguageMode(.v6), .defaultIsolation(MainActor.self), .enableUpcomingFeature("NonisolatedNonsendingByDefault")]),
    .testTarget(name: "NaberiusCoreTests", dependencies: ["NaberiusCore"], swiftSettings: [.swiftLanguageMode(.v6)]),
    .testTarget(name: "NaberiusAppTests", dependencies: ["Naberius", "NaberiusCore"], swiftSettings: [.swiftLanguageMode(.v6), .defaultIsolation(MainActor.self)])
])
