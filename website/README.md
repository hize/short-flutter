# ShortFlick 本地官网

在 Finder 中打开本目录的 `index.html`，或在项目根目录启动本地预览。

```sh
cd /Users/admin/Desktop/short-flutter
python3 -m http.server 8765 --bind 127.0.0.1
```

在浏览器访问 [本地官网](http://127.0.0.1:8765/website/)。下载链接指向项目根目录的 `dist/`，因此请从根目录启动服务器。预览结束后按 Ctrl+C 停止服务。

## 静态文件

- `index.html` 提供页面结构和下载入口。
- `styles.css` 提供页面样式，`site.js` 处理语言切换。
- `assets/` 存放官网使用的图片资源。

## 安装下载包

- **Android** 使用 [ShortFlick-Android.apk](../dist/ShortFlick-Android.apk)，支持 Android 7.0 及以上。通过 ADB 安装时，先连接已启用 USB 调试的设备，再从项目根目录执行 `adb install -r dist/ShortFlick-Android.apk`。
- **iOS 模拟器** 使用 [ShortFlick-iOS-Simulator.zip](../dist/ShortFlick-iOS-Simulator.zip)。在 Mac 上使用 Xcode 启动 iOS 模拟器，解压后执行 `xcrun simctl install <设备 ID> Runner.app`，再执行 `xcrun simctl launch <设备 ID> com.shortflick.playlets`。iPhone Duo 需要 Xcode 27.1 及对应的 iOS 27.1 模拟器。iPhone 真机安装另需配置签名。
