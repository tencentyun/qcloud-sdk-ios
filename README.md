# 腾讯云对象存储（COS）iOS SDK

使用 Swift 或 Objective-C 在应用中上传、下载和管理 COS 对象。首次接入建议选择 `QCloudCOSXML`。如果只需要基础上传和下载功能，可以选择 `QCloudCOSXML_Transfer`。

[iOS 接口文档](https://cloud.tencent.com/document/product/436/11280) · [示例项目](https://github.com/tencentyun/qcloud-sdk-ios-samples) · [更新记录](https://github.com/tencentyun/qcloud-sdk-ios/blob/master/CHANGELOG.md)

从 6.5.10 起，SDK 仅通过 Swift Package Manager（SPM）发布。使用 6.5.9 及更早版本的项目可参考[历史版本的 CocoaPods 集成](#历史版本的-cocoapods-集成)。

## 通过 Swift Package Manager 集成

### 在 Xcode 中添加依赖

1. 使用支持 Swift tools 5.9 或更高版本的 Xcode，选择 **File → Add Package Dependencies**。
2. 输入仓库地址 `https://github.com/tencentyun/qcloud-sdk-ios.git`。
3. 在 **Dependency Rule** 中选择 **Branch**，填写 `master`。如需固定到某次提交，可选择 **Commit** 并填写提交哈希。
4. 点击 **Add Package**，选择所需产品并添加到 App 目标。默认的 `QCloudCOSXML` 已包含 Core 和 iOS 灯塔上报。

### 在 Swift 包中添加依赖

如果你的应用模块本身是 Swift 包，可在 `Package.swift` 中声明远程依赖。将 `YourApp` 替换为实际的目标名称。

```swift
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "YourApp",
    platforms: [.iOS(.v15)],
    dependencies: [
        .package(url: "https://github.com/tencentyun/qcloud-sdk-ios.git", branch: "master")
    ],
    targets: [
        .target(name: "YourApp", dependencies: [
            .product(name: "QCloudCOSXML", package: "qcloud-sdk-ios")
        ])
    ]
)
```

## 选择产品

| SPM 产品 | 历史 CocoaPods 名称 | 能力 |
|---|---|---|
| `QCloudCOSXML` | `QCloudCOSXML` | 全量 COS 接口，iOS 默认集成灯塔 |
| `QCloudCOSXML_Slim` | `QCloudCOSXML/Slim` | 全量 COS 接口，不含灯塔 |
| `QCloudCOSXML_Transfer` | `QCloudCOSXML/Transfer` | 基础传输，不含灯塔 |
| `QCloudCore` | `QCloudCore` | 基础能力，iOS 默认集成灯塔 |
| `QCloudCore_WithoutMTA` | `QCloudCore/WithoutMTA` | 基础能力，不含灯塔 |
| `QCloudCore_DNSLoader` | `QCloudCore/DNSLoader` | Core 基础能力和 HTTPDNS |
| `QCloudTrack` | `QCloudTrack` | 上报基础能力 |
| `QCloudTrack_Beacon` | `QCloudTrack/Beacon` | 灯塔上报 |
| `QCloudTrack_Cls` | `QCloudTrack/Cls` | CLS 上报，包含腾讯云日志上报库和隐私清单 |
| `QCloudQuic` | `QCloudQuic` | 默认 Tquic 95.4624.0 |
| `QCloudQuic_v83` | `QCloudQuic/v83` | Tquic 83.4100.3 |

同一 App 目标请选择一种 COSXML 产品和至多一种 Quic 版本。HTTPDNS、CLS 和灯塔可以按需添加。例如，选择 `QCloudCOSXML_Slim` 和 `QCloudCore_DNSLoader`，即可使用完整 COS 接口及 HTTPDNS，同时不引入灯塔。

### 导入模块

| 能力 | Swift | Objective-C |
|---|---|---|
| 全量、Slim | `import QCloudCOSXML` | `#import <QCloudCOSXML/QCloudCOSXML.h>` |
| Transfer | `import QCloudCOSXML` | `#import <QCloudCOSXML/QCloudCOSXMLTransfer.h>` |
| Core | `import QCloudCore` | `#import <QCloudCore/QCloudCore.h>` |
| HTTPDNS | `import QCloudCore` | `#import <QCloudCore/QCloudHTTPDNSLoader.h>` |
| Track | `import QCloudTrack` | `#import <QCloudTrack/QCloudTrack.h>` |
| 灯塔 | `import QCloudTrack` | `#import <QCloudTrack/QCloudTrackBeacon.h>` |
| CLS | `import QCloudTrack` | `#import <QCloudTrack/QCloudTrackCLS.h>` |
| Quic | `import QCloudQuic` | `#import <QCloudQuic/QCloudQuic.h>` |

### 平台与架构

| 产品 | iOS 真机 arm64 | 模拟器 arm64 | 模拟器 x86_64 | 原生 macOS |
|---|---|---|---|---|
| 全量、Slim、Transfer、Core、Core WithoutMTA | 支持 | 支持 | 支持 | 支持 |
| HTTPDNS、Track、Beacon | 支持 | 支持 | 支持 | 不支持 |
| Quic、Quic v83、CLS | 支持 | 不支持 | 支持 | 不支持 |

- Core 和 COSXML 的最低部署版本为 iOS 9.0 或 macOS 10.12。原生 macOS 应用不包含灯塔和 iOS 网络探测。
- HTTPDNS 要求 iOS 11.0 及以上，默认 Quic 要求 iOS 10.0 及以上，Quic v83 要求 iOS 9.0 及以上。实际可用的最低版本还取决于所用 Xcode 和其他依赖。
- 在 arm64 模拟器上，即使应用能启动，Quic 和 CLS 也无法使用。请从该模拟器目标移除这两个可选组件，并在 arm64 真机或 x86_64 模拟器上验证相关功能。

## 历史版本的 CocoaPods 集成

已有项目可继续使用已发布的历史版本。请保留原有的 `Podfile.lock`，在 `Podfile` 中按需选择上表中的 Pod 或 subspec。各模块的版本号可能不同，具体以所选版本的 podspec 为准。

以下示例使用全量 COSXML 6.5.7。将 `YourApp` 替换为实际的 App 目标名。

```ruby
target 'YourApp' do
  pod 'QCloudCOSXML', '6.5.7'
end
```

如需去掉灯塔，将示例中的依赖替换为 `pod 'QCloudCOSXML/Slim', '6.5.7'`。仅使用基础传输时，改用 `pod 'QCloudCOSXML/Transfer', '6.5.7'`。

在 `Podfile` 所在目录执行 `pod install`，然后用 Xcode 打开生成的 `.xcworkspace`。迁移到 SPM 时，先移除同一 App 目标中对应的 QCloud Pods 并执行 `pod install`，再添加上表中对应的 SPM 产品，避免重复链接。历史版本 `QCloudNewCOSV4` 不在 SPM 包中。

## 开发与调试

### 离线文档和代码片段

- [离线文档](https://github.com/tencentyun/qcloud-sdk-ios/tree/master/Documents)可使用 Dash 打开。也可将 `.docset` 文件复制到 `~/Library/Developer/Shared/Documentation/DocSets/`，重启 Xcode 后查看。
- 将[代码片段](https://github.com/tencentyun/qcloud-sdk-ios/tree/master/CodeSnippets)中的 `.codesnippet` 文件复制到 `~/Library/Developer/Xcode/UserData/CodeSnippets/`，重启 Xcode 后输入 `cos` 即可查看补全选项。

### 日志

SDK 默认不在控制台输出日志。调试时可在 Xcode 的 **Edit Scheme → Run → Arguments → Environment Variables** 中添加 `QCloudLogLevel`，将值设为 `6` 可查看全部调试日志。

如果需要关闭日志查看弹窗，可以在应用启动时设置以下选项。

```objc
[QCloudLogManager sharedInstance].shouldShowLog = NO;
```

### HTTP 兼容配置

使用 HTTPS 的应用无需添加以下例外。历史应用如仍需通过 HTTP 访问 `myqcloud.com`，可在应用的 `Info.plist` 中配置相应域名的 App Transport Security 例外。

```xml
<key>NSAppTransportSecurity</key>
	<dict>
		<key>NSExceptionDomains</key>
		<dict>
			<key>myqcloud.com</key>
			<dict>
				<key>NSIncludesSubdomains</key>
				<true/>
				<key>NSTemporaryExceptionAllowsInsecureHTTPLoads</key>
				<true/>
			</dict>
		</dict>
	</dict>
```

## License
Tencent Cloud SDK for iOS and samples are released under the MIT license.
~~~
Copyright (c) 2017 腾讯云

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
~~~
