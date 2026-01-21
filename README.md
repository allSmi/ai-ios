# AI iOS WebView App

一个通用的iOS应用壳子，使用WKWebView承载所有页面，并提供完整的JavaScript Bridge功能。

## 功能特性

### WebView功能
- 支持加载远程URL
- 支持加载本地HTML文件
- 完整的WebView配置
- 支持前进/后退/刷新
- 加载进度显示
- 支持JavaScript执行

### Bridge功能模块

#### 1. DeviceHandler - 设备信息
- `device.getInfo()` - 获取设备信息（型号、系统版本、UUID等）
- `device.getScreenInfo()` - 获取屏幕信息（尺寸、方向、分辨率）
- `device.getAppInfo()` - 获取应用信息（版本号、包名等）
- `device.getBatteryInfo()` - 获取电池信息

#### 2. NetworkHandler - 网络状态
- `network.getStatus()` - 获取当前网络状态
- `network.getNetworkType()` - 获取网络类型（WiFi/蜂窝网络等）
- `network.addEventListener({ event: 'networkChange' })` - 监听网络变化

#### 3. StorageHandler - 存储操作
- `storage.setItem({ key: 'name', value: 'value' })` - 存储数据
- `storage.getItem({ key: 'name' })` - 获取数据
- `storage.removeItem({ key: 'name' })` - 删除数据
- `storage.clear()` - 清除所有数据
- `storage.getAllKeys()` - 获取所有键
- `storage.getFileSize()` - 获取缓存大小
- `storage.clearCache()` - 清除缓存

#### 4. CameraHandler - 相机/相册
- `camera.takePhoto({ allowsEditing: false })` - 拍照
- `camera.pickImage()` - 从相册选择图片
- `camera.checkPermission()` - 检查权限
- `camera.requestPermission()` - 请求权限

#### 5. LocationHandler - 定位服务
- `location.getCurrentLocation()` - 获取当前位置
- `location.startWatching()` - 开始持续定位
- `location.stopWatching()` - 停止定位
- `location.checkPermission()` - 检查权限
- `location.requestPermission()` - 请求权限
- `location.geocode({ address: '北京市' })` - 地理编码
- `location.reverseGeocode({ latitude: 39.9, longitude: 116.4 })` - 逆地理编码

#### 6. NotificationHandler - 通知
- `notification.schedule({ title: '标题', body: '内容' })` - 发送通知
- `notification.cancel({ identifier: 'id' })` - 取消通知
- `notification.cancelAll()` - 取消所有通知
- `notification.getPending()` - 获取待发送通知
- `notification.getDelivered()` - 获取已发送通知
- `notification.checkPermission()` - 检查权限
- `notification.requestPermission()` - 请求权限

#### 7. ShareHandler - 分享功能
- `share.share({ text: '文本', url: 'https://example.com' })` - 分享内容
- `share.shareText({ text: '文本' })` - 分享文本
- `share.shareURL({ url: 'https://example.com' })` - 分享链接
- `share.shareImage({ image: 'base64data' })` - 分享图片

#### 8. SystemHandler - 系统设置
- `system.openSettings()` - 打开系统设置
- `system.setClipboard({ text: '内容' })` - 设置剪贴板
- `system.getClipboard()` - 获取剪贴板内容
- `system.vibrate({ style: 'light' })` - 震动反馈
- `system.getAppVersion()` - 获取应用版本
- `system.getSystemVersion()` - 获取系统版本
- `system.openURL({ url: 'https://example.com' })` - 打开URL
- `system.canOpenURL({ url: 'https://example.com' })` - 检查URL是否可打开
- `system.setSafeAreaInsets()` - 获取安全区域

## 使用方法

### TabView界面

应用现在包含两个Tab：
1. **远程URL** - 加载远程网页（默认：https://www.example.com）
2. **本地HTML** - 加载本地HTML Demo文件

### 加载远程URL

```swift
struct RemoteURLView: View {
    var body: some View {
        WebViewContainer(url: URL(string: "https://www.example.com")!)
            .navigationTitle("远程URL")
    }
}
```

### 加载本地HTML

```swift
struct LocalHTMLView: View {
    var body: some View {
        if let htmlPath = Bundle.main.path(forResource: "demo", ofType: "html"),
           let htmlContent = try? String(contentsOfFile: htmlPath, encoding: .utf8) {
            WebViewContainer(
                url: URL(string: "file:///")!,
                htmlContent: htmlContent
            )
            .navigationTitle("本地HTML Demo")
        }
    }
}
```

### 本地HTML Demo

项目包含一个完整的本地HTML Demo文件（`demo.html`），展示了所有Bridge功能的使用方法：

#### Demo功能模块

1. **设备信息演示**
   - 获取设备信息、屏幕信息、应用信息、电池信息

2. **网络状态演示**
   - 获取网络状态、网络类型
   - 实时监听网络变化

3. **存储操作演示**
   - 存储和获取数据
   - 查看所有存储的键
   - 清除存储数据

4. **相机/相册演示**
   - 拍照功能
   - 从相册选择图片
   - 检查相机权限

5. **定位服务演示**
   - 获取当前位置
   - 开始/停止持续定位
   - 实时位置更新

6. **通知演示**
   - 发送本地通知
   - 查看待发送通知
   - 取消所有通知

7. **分享演示**
   - 分享文本
   - 分享链接

8. **系统设置演示**
   - 剪贴板操作
   - 震动反馈
   - 打开系统设置

#### 使用Demo

1. 在Xcode中打开项目
2. 确保 `demo.html` 文件已添加到项目资源中（Target Membership勾选）
3. 运行应用
4. 切换到"本地HTML"标签页
5. 点击各个功能按钮体验Bridge功能

### JavaScript调用示例

```javascript
// 获取设备信息
window.WebViewBridge.call('device.getInfo', {}, (result) => {
    console.log('Device Info:', result);
});

// 获取网络状态
window.WebViewBridge.call('network.getStatus', {}, (result) => {
    console.log('Network Status:', result);
});

// 存储数据
window.WebViewBridge.call('storage.setItem', {
    key: 'username',
    value: 'John'
}, (result) => {
    console.log('Saved:', result);
});

// 获取存储的数据
window.WebViewBridge.call('storage.getItem', {
    key: 'username'
}, (result) => {
    console.log('Retrieved:', result);
});

// 拍照
window.WebViewBridge.call('camera.takePhoto', {
    allowsEditing: true
}, (result) => {
    if (result.success) {
        console.log('Image data:', result.data);
    }
});

// 获取当前位置
window.WebViewBridge.call('location.getCurrentLocation', {}, (result) => {
    if (result.success) {
        console.log('Location:', result.data);
    }
});

// 发送通知
window.WebViewBridge.call('notification.schedule', {
    title: '通知标题',
    body: '通知内容',
    timeInterval: 5
}, (result) => {
    console.log('Notification scheduled:', result);
});

// 分享内容
window.WebViewBridge.call('share.shareText', {
    text: '要分享的文本'
}, (result) => {
    console.log('Share result:', result);
});

// 监听网络变化
window.WebViewBridge.on('networkChange', (data) => {
    console.log('Network changed:', data);
});

// 监听位置更新
window.WebViewBridge.on('locationUpdate', (data) => {
    console.log('Location updated:', data);
});
```

## 项目结构

```
ai-ios/
├── ai-ios/
│   ├── App.swift                        # 应用入口
│   ├── WebView/
│   │   ├── WebViewContainer.swift       # WebView容器视图
│   │   └── WebViewConfig.swift          # WebView配置
│   ├── Bridge/
│   │   ├── WebViewBridge.swift          # Bridge主类
│   │   ├── BridgeHandler.swift          # Bridge协议
│   │   └── Handlers/
│   │       ├── DeviceHandler.swift      # 设备信息
│   │       ├── NetworkHandler.swift     # 网络状态
│   │       ├── StorageHandler.swift     # 存储操作
│   │       ├── CameraHandler.swift      # 相机/相册
│   │       ├── LocationHandler.swift   # 定位服务
│   │       ├── NotificationHandler.swift # 通知
│   │       ├── ShareHandler.swift       # 分享功能
│   │       └── SystemHandler.swift      # 系统设置
│   ├── Models/
│   │   └── BridgeMessage.swift          # Bridge消息模型
│   ├── Utils/
│   │   ├── Logger.swift                 # 日志工具
│   │   └── Constants.swift             # 常量定义
│   └── Resources/
│       └── Info.plist                   # 应用配置
└── README.md                            # 项目说明
```

## 技术要求

- iOS 14.0+
- Xcode 15.0+
- Swift 5.9+

## 权限配置

应用已在Info.plist中配置了以下权限：

- 相机权限 (NSCameraUsageDescription)
- 相册权限 (NSPhotoLibraryUsageDescription)
- 定位权限 (NSLocationWhenInUseUsageDescription)
- 麦克风权限 (NSMicrophoneUsageDescription)
- 通知权限
- Face ID权限 (NSFaceIDUsageDescription)
- 蓝牙权限 (NSBluetoothAlwaysUsageDescription)
- 联系人权限 (NSContactsUsageDescription)
- 日历权限 (NSCalendarsUsageDescription)

## 注意事项

1. 在使用相机、相册、定位等功能前，需要先请求权限
2. 所有Bridge调用都是异步的，需要通过回调函数获取结果
3. 图片数据以Base64格式返回
4. 网络变化、位置更新等事件可以通过`on`方法监听
5. 本地HTML加载时，baseURL参数可以用于解析相对路径的资源

## 扩展开发

如需添加新的Bridge功能，请按照以下步骤：

1. 在`Bridge/Handlers/`目录下创建新的Handler类
2. 实现`BridgeHandler`协议
3. 在`WebViewContainer.swift`的`handleBridgeMessage`方法中注册新的Handler
4. 在JavaScript中通过`window.WebViewBridge.call()`调用新功能

## 使用方法
1. 在Xcode中打开项目
2. 将 demo.html 文件添加到项目资源中（确保Target Membership已勾选）
3. 运行应用
4. 切换到"本地HTML"标签页
5. 点击各个功能按钮体验Bridge功能
Demo页面提供了所有Bridge功能的交互式演示，可以直观地测试每个功能模块！

## 许可证

MIT License
