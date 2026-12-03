// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "xpromo",
  platforms: [
    .iOS("13.0")
  ],
  products: [
    .library(name: "xpromo", targets: ["xpromo"])
  ],
  dependencies: [],
  targets: [
    .target(
      name: "xpromo",
      dependencies: []
    )
  ]
)
