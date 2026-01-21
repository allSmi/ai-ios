# iOS WebView App 开发计划

## 项目概述

创建一个通用iOS应用壳子，使用WKWebView承载所有页面，并提供完整的JavaScript Bridge功能。

## 项目结构

```
ai-ios/
├── ai-ios/
│   ├── App.swift                    # 应用入口
│   ├── WebView/
│   │   ├── WebViewContainer.swift   # WebView容器视图
│   │   ├── WebViewConfig.swift      # WebView配置
│   │   └── WebViewCoordinator.swift # WebView导航协调器
│   ├── Bridge/
│   │   ├── WebViewBridge.swift      # Bridge主类
│   │   ├── BridgeHandler.swift      # Bridge协议
│   │   └── Handlers/
│   │       ├── DeviceHandler.swift  # 设备信息
│   │       ├── NetworkHandler.swift # 网络状态
│   │       ├── StorageHandler.swift # 存储操作
│   │       ├── CameraHandler.swift  # 相机/相册
│   │       ├── LocationHandler.swift # 定位服务
│   │       ├── NotificationHandler.swift # 通知
│   │       ├── ShareHandler.swift   # 分享功能
│   │       └── SystemHandler.swift  # 系统设置
│   ├── Models/
│   │   └── BridgeMessage.swift      # Bridge消息模型
│   ├── Utils/
│   │   ├── Logger.swift             # 日志工具
│   │   └── Constants.swift          # 常量定义
│   └── Resources/
│       └── Info.plist               # 应用配置
└── README.md                        # 项目说明
```

## 核心功能实现

### 1. WebView容器 (WebViewContainer.swift)

* 使用WKWebView作为核心组件

* 配置完整的WKWebViewConfiguration

* 支持加载远程URL和本地HTML

* 实现进度条、加载状态

* 支持前进/后退/刷新

### 2. Bridge系统 (WebViewBridge.swift)

* 实现WKScriptMessageHandler

* 提供统一的JavaScript调用接口

* 支持异步回调

* 错误处理机制

### 3. Bridge功能模块

**DeviceHandler.swift**

* 获取设备信息（型号、系统版本、UUID等）

* 获取应用信息（版本号、包名等）

* 屏幕信息（尺寸、方向、分辨率）

**NetworkHandler.swift**

* 监听网络状态变化

* 获取当前网络类型

* 网络连接状态

**StorageHandler.swift**

* 本地存储（UserDefaults）

* 文件读写

* 清除缓存

**CameraHandler.swift**

* 打开相机拍照

* 从相册选择图片

* 图片压缩和上传

**LocationHandler.swift**

* 获取当前位置

* 持续定位

* 地理编码/逆地理编码

**NotificationHandler.swift**

* 本地通知

* 通知权限管理

* 推送通知

**ShareHandler.swift**

* 系统分享面板

* 分享文本/链接/图片

**SystemHandler.swift**

* 打开系统设置

* 剪贴板操作

* 震动反馈

## 技术要点

* 使用SwiftUI + UIKit混合开发（WKWebView需要UIViewRepresentable）

* WKScriptMessageHandler实现JS与Native通信

* Combine框架处理状态管理

* async/await处理异步操作

* 完善的权限处理（相机、定位、通知等）

## JavaScript调用示例

```javascript
// 调用Native方法
window.WebViewBridge.call('device.getInfo', {}, (result) => {
  console.log(result);
});

// 存储数据
window.WebViewBridge.call('storage.setItem', {
    key: 'username',
    value: 'John'
}, (result) => {
    console.log(result);
});

// 事件监听
window.WebViewBridge.on('networkChange', (status) => {
  console.log('Network:', status);
});
```

## 配置要求

* iOS 14.0+

* Xcode 15.0+

* Swift 5.9+

## 权限配置 (Info.plist)

* NSCameraUsageDescription

* NSPhotoLibraryUsageDescription

* NSLocationWhenInUseUsageDescription

* NSLocationAlwaysAndWhenInUseUsageDescription

* NSUserNotificationsUsageDescription

