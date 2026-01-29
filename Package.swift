// swift-tools-version:6.0
import PackageDescription

let package = Package(
	name: "z3r0",
	platforms: [
		.macOS(.v14)
	],
	products: [
		.library(
			name: "Z3r0",
			targets: ["Z3r0"]
		),
	],
	dependencies: [ ],
	targets: [
		.target(
			name: "Z3r0",
			swiftSettings: swiftSettings
		),
		.testTarget(
			name: "Z3r0Tests",
			dependencies: [
				.target(name: "Z3r0"),
			],
			swiftSettings: swiftSettings
		),
	]
)

var swiftSettings: [SwiftSetting] {
	[
		.enableUpcomingFeature("ExistentialAny")
	]
}
