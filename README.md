# ShortFlick

ShortFlick 是面向海外用户的 Flutter 短剧应用，支持 iOS 和 Android。当前 Android 包名与 iOS Bundle ID 均为 `com.shortflick.playlets`。

## 运行与构建

使用 Flutter 3.50.1 及对应平台工具链。先在项目目录执行 `flutter pub get`。

| 用途 | 命令 |
| --- | --- |
| 运行到已启动的模拟器或已连接的设备 | `flutter run -d <device-id>` |
| 构建 Android 调试 APK | `flutter build apk --debug` |
| 构建 iOS 模拟器 App | `flutter build ios --simulator` |
| 静态分析与回归测试 | `flutter analyze && flutter test` |

iOS 真机安装需要配置开发团队和签名。在 Xcode 27.1 Device Hub 中可折叠与打开 iPhone Duo，检查两种屏幕布局。

## 剧目与本地记录

- **Discover** 通过 `GET /overseas/dramas/listhwapp/public` 加载与分页。首页顶部的 Search 入口按剧名、类型搜索已加载的剧目，支持深色模式。从播放页返回会保留查询和结果。
- **Recommend** 通过 `GET /overseas/dramas/feed/public` 独立加载。上滑、点 Next 或当前视频播完都会切到下一条，到达列表末尾时会请求下一页。进入详情时会暂停推荐页播放。
- **剧集播放** 通过 `GET /overseas/timer/rl_dramas_feed/public` 获取当前剧集的 HTTPS 播放地址，请求参数为 `dramaId`、`offset=集数−1` 和 `limit=1`。未解锁集数在获得广告激励后才请求。播放地址会在切集或重试时重新取得。
- App 接口使用 `https://api.shortplaylets.com`。NDP 默认开启，可以通过构建参数 `--dart-define=STORYFRAME_ENABLE_NDP=false` 切换。两端请求的 `x-mygold-trace.pkg` 都是 `com.shortflick.playlets`。调试版的 `channel` 为 `dev`，正式版 iOS 为 `apple`、Android 为 `google`。应用会为每次安装生成并持久保存一个随机标识。
- 观看历史、My list、最后选中的集数和已解锁剧集保存在本地。新安装从空列表开始。更改应用标识会创建新的系统存储空间。

## 广告与内购

打开详情页以及每次选集时，先调用 `GET /overseas/timer/try-unlock-drama/public`，按返回结果直接提交、展示广告、打开广告解锁弹窗或打开奖励弹窗。广告关闭、加载失败或展示失败后继续调用 `POST /overseas/timer/unlock-drama`。广告信息以 JSON 字符串放在同级 `ad` 字段，奖励弹窗的两个按钮均提交解锁。应用按服务端返回的 `unlockCount` 保存解锁结果。广告仍使用 TopOn 海外版混竞。

在 TopOn 后台为 iOS 和 Android 分别配置激励广告位与用于解锁的插屏广告位，并将对应的 Pangle Global App ID 与 Slot ID 加到广告源。将各平台的 App ID、App Key 和广告位 ID 保存到已忽略的本地 `topon.local.json`，运行或构建时传入 `--dart-define-from-file=topon.local.json`。

| iOS | Android |
| --- | --- |
| `STORYFRAME_TOPON_IOS_APP_ID` | `STORYFRAME_TOPON_ANDROID_APP_ID` |
| `STORYFRAME_TOPON_IOS_APP_KEY` | `STORYFRAME_TOPON_ANDROID_APP_KEY` |
| `STORYFRAME_TOPON_IOS_REWARDED_PLACEMENT_ID` | `STORYFRAME_TOPON_ANDROID_REWARDED_PLACEMENT_ID` |
| `STORYFRAME_TOPON_IOS_INTERSTITIAL_PLACEMENT_ID` | `STORYFRAME_TOPON_ANDROID_INTERSTITIAL_PLACEMENT_ID` |

Plus 套餐预览由构建参数 `STORYFRAME_ENABLE_PLUS` 控制，默认关闭。使用 `flutter run --dart-define=STORYFRAME_ENABLE_PLUS=true` 可以查看原有订阅预览。

个人中心可查看并清理应用的磁盘缓存和 Flutter 图片缓存，也可从 Help & feedback 提交意见。在「关于」中可直接打开 [用户协议](https://shortplaylets.com/terms.html) 和 [隐私政策](https://shortplaylets.com/privacy.html)。

## 事件上报

Feed 和详情页播完时立即调用 `GET /overseas/timer/drama-video-completed/public`，发送剧集信息和播放场景。Feed 会继续切换到下一条。

前台、后台、可捕获的退出事件、页面切换、混竞结果和插屏／激励视频的广告事件通过 NDP 批量发送至 `POST /reports/v3/public`。上报队列保存在设备上，暂时失败的事件可在回到前台或下次启动时重试。用户强制结束进程且系统未发出终止回调时，应用无法记录该次退出。开发调试可在启动环境中设置 `SHORTFLICK_DISABLE_REPORTS=1`，跳过线上写入。

提交意见反馈会加入同一个队列，事件为 `feedbackContent`，动作为 `click`，反馈分类、正文和用户选填的邮箱放在 `context` 中。

[短剧 App 2 原型](https://storyframe-global-prototype.xxq137048616.chatgpt.site/) · [TopOn Pangle Global 配置](https://help.toponad.net/docs/Pangle-integration-instructions)
