// swift-tools-version:6.2
// Pacchetto con la logica dell'app indipendente da UI e piattaforma (abbinamenti, esclusioni,
// archivio dei gruppi). I sorgenti sono gli stessi compilati dall'app iOS: il pacchetto esiste
// per poterli testare con `swift test`, anche su Linux in CI.
import PackageDescription

let package = Package(
    name: "SecretSantaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SecretSantaCore", targets: ["SecretSantaCore"]),
    ],
    targets: [
        .target(
            name: "SecretSantaCore",
            path: "Untitled Project/Core",
            // Stesse impostazioni del target dell'app, così i test vedono gli stessi
            // avvisi di concorrenza che vede Xcode.
            swiftSettings: [
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
                .enableUpcomingFeature("MemberImportVisibility"),
            ]
        ),
        .testTarget(
            name: "SecretSantaCoreTests",
            dependencies: ["SecretSantaCore"],
            path: "Tests/SecretSantaCoreTests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
