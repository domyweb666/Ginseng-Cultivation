// swift-tools-version: 5.10
import PackageDescription

// 只為了在 Linux 上測更新提示（ios/UpdateNotice/）裡不碰畫面、不連網的那三個檔：
// 版本號比較、三個判斷、App Store 回應怎麼讀。檢查線跑 `swift test --package-path ios`。
// app 本身不經過這個套件：Xcode 專案直接把 UpdateNotice 整個資料夾編進主 app。
let package = Package(
    name: "UpdateNoticeLogic",
    targets: [
        .target(
            name: "UpdateNoticeLogic",
            path: "UpdateNotice",
            sources: ["UpdateNoticeVersion.swift", "UpdateNoticeRules.swift", "UpdateNoticeLookup.swift"]
        ),
        .testTarget(
            name: "UpdateNoticeLogicTests",
            dependencies: ["UpdateNoticeLogic"],
            path: "UpdateNoticeTests"
        ),
    ]
)
