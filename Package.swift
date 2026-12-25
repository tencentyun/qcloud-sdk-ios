// swift-tools-version:5.9
import PackageDescription

// Only the default iOS products depend on Beacon. Keeping that edge conditional
// allows the same Core and COSXML products to be used by native macOS apps.
let beacon: [Target.Dependency] = ["QCloudTrack", "QCloudTrackBeacon", "COSBeaconAPI_Base"].map {
    .target(name: $0, condition: .when(platforms: [.iOS]))
}
let shim = "QCloudSPMLinkShim"
let package = Package(
    name: "qcloud-sdk-ios",
    platforms: [.iOS("9.0"), .macOS("10.12")],
    products: [
        .library(name: "QCloudCore_WithoutMTA", targets: ["QCloudCore", shim]),
        .library(name: "QCloudCore", targets: ["QCloudCore", "QCloudSPMBeacon", shim]),
        .library(name: "QCloudCOSXML_Slim", targets: ["QCloudCOSXML", "QCloudCore", shim]),
        .library(name: "QCloudCOSXML", targets: ["QCloudCOSXML", "QCloudCore", "QCloudSPMBeacon", shim]),
        .library(name: "QCloudCOSXML_Transfer", targets: ["QCloudCOSXMLTransfer", "QCloudCore", shim]),
        .library(name: "QCloudTrack", targets: ["QCloudTrack", shim]),
        .library(name: "QCloudTrack_Beacon", targets: ["QCloudSPMBeacon", shim]),
        .library(name: "QCloudTrack_Cls", targets: ["QCloudSPMCLS", shim]),
        .library(name: "QCloudCore_DNSLoader", targets: ["QCloudSPMDNS", shim]),
        .library(name: "QCloudQuic", targets: ["QCloudQuic", "Tquic", shim]),
        .library(name: "QCloudQuic_v83", targets: ["QCloudQuicV83", "TquicV83", shim])
    ],
    targets: [
        .binaryTarget(name: "QCloudCore", path: "XCFrameworks/QCloudCore.xcframework"),
        .binaryTarget(name: "QCloudCOSXML", path: "XCFrameworks/QCloudCOSXML.xcframework"),
        .binaryTarget(name: "QCloudCOSXMLTransfer", path: "XCFrameworks/QCloudCOSXMLTransfer.xcframework"),
        .binaryTarget(name: "QCloudTrack", path: "XCFrameworks/QCloudTrack.xcframework"),
        .binaryTarget(name: "QCloudTrackBeacon", path: "XCFrameworks/QCloudTrackBeacon.xcframework"),
        .binaryTarget(name: "COSBeaconAPI_Base", path: "XCFrameworks/COSBeaconAPI_Base.xcframework"),
        .binaryTarget(name: "QCloudHTTPDNSLoader", path: "XCFrameworks/QCloudHTTPDNSLoader.xcframework"),
        .binaryTarget(name: "MSDKDns_C11", path: "Vendor/MSDKDns_C11.xcframework"),
        .binaryTarget(name: "TencentCloudLogProducer", path: "Vendor/TencentCloudLogProducer.xcframework"),
        .binaryTarget(name: "QCloudTrackCLS", path: "XCFrameworks/QCloudTrackCLS.xcframework"),
        .binaryTarget(name: "QCloudQuic", path: "XCFrameworks/QCloudQuic.xcframework"),
        .binaryTarget(name: "Tquic", path: "XCFrameworks/Tquic.xcframework"),
        .binaryTarget(name: "QCloudQuicV83", path: "XCFrameworks/QCloudQuicV83.xcframework"),
        .binaryTarget(name: "TquicV83", path: "XCFrameworks/TquicV83.xcframework"),
        .target(name: "QCloudSPMBeacon", dependencies: beacon, path: "SPMAdapters/Beacon"),
        .target(name: "QCloudSPMCLS", dependencies: ["QCloudTrack", "QCloudTrackCLS", "TencentCloudLogProducer"],
                path: "SPMAdapters/CLS"),
        .target(name: "QCloudSPMDNS", dependencies: ["QCloudCore", "QCloudHTTPDNSLoader", "MSDKDns_C11"],
                path: "SPMAdapters/DNS"),
        .target(
            name: "QCloudSPMLinkShim",
            path: "SPMLinkShim",
            cSettings: [.define("QCLOUD_SPM_DEBUG", .when(configuration: .debug))],
            linkerSettings: [
                .linkedLibrary("c++"),
                .linkedLibrary("z"),
                .linkedLibrary("sqlite3"),
                .linkedFramework("Accelerate"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("SystemConfiguration"),
                .linkedFramework("Foundation"),
                .linkedFramework("Security"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("CoreTelephony", .when(platforms: [.iOS]))
            ]
        )
    ]
)
