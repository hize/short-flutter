# ShortFlick 本地官网

在 Finder 中打开本目录的 `index.html`，或在项目根目录启动本地预览。

```sh
cd /Users/admin/Desktop/short-flutter
python3 -m http.server 8765 --bind 127.0.0.1
```

在浏览器访问 [本地官网](http://127.0.0.1:8765/website/)。预览结束后按 Ctrl+C 停止服务。

## 静态文件

- `index.html` 提供页面结构和应用上线提示。
- `styles.css` 提供页面样式，`site.js` 处理语言选择，默认跟随浏览器的首选语言，其他语言回退到英文。
- `assets/preview/` 存放 iPhone Duo 应用预览图。土耳其语官网显示土耳其语截图，其他语言显示英文截图。
- 页脚提供当前语言的用户协议和隐私政策，以及官方联系邮箱。

ShortFlick 暂未上线。点击 Android、iOS 或获取应用入口会显示下载暂未开放的提示。
