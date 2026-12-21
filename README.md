# DouSave MD3 UI

一个面向「无水印下载 1.3.3（DouSave）」的 **Material Design 3** 界面层重制项目。

原版的解析、下载、B站/腾讯元宝登录和相册写入逻辑是闭源且未授权的，因此
**本仓库不包含原版 APK、DEX、反编译源码或资源**。本仓库开源的是新写的
MD3 界面层、编译桩和构建脚本；构建时需要使用者自行提供原版 APK。

## 特性

- Material You 动态取色（Android 12+），低版本回退到固定绿色种子
- 跟随系统 / 浅色 / 深色主题
- 顶部应用栏、三项底部导航（下载 / 记录 / 账号）
- 圆角卡片、药丸按钮、Filter Chip、MD3 对话框、Snackbar
- 封面、标题、作者、画质 Chip、图集/分P选择
- 下载进度与取消，历史记录与 TXT 导出
- B站和腾讯元宝登录页的 MD3 WebView 外壳
- 不引入 AndroidX / Material Components，应用体积保持在约 130 KB

## 界面与原版业务层的关系

```text
classes.dex   -> 本仓库新写的 MD3 UI（src/）
classes2.dex  -> 构建时从用户提供的原版 APK 中提取的业务代码
```

运行时，UI 通过类名调用原版的 `VideoResolver`、`VideoInfo`、
`DownloadService`、`ShareLink` 等类。`stubs/` 只提供编译期 API 签名，
不会被放进最终 APK；真正的方法体会由 `classes2.dex` 提供。

## 构建

### 需要

- 你自行合法获取的原版 APK（`无水印下载-11-1.3.3.apk`）
- JDK 17
- Android SDK Platform 35
- Android SDK Build-Tools 35.0.0（`d8`）
- `zipalign`、`apksigner`、`aapt2`
- ARM64 环境提示：Android SDK 自带的是 x86_64 `aapt2`，在 ARM64/Android
  proot 中无法直接执行；可使用 Termux 提供的 aarch64 `aapt2`，脚本通过
  `TERMUX_PREFIX` 指定。

### 步骤

```bash
# 1. 放入原版 APK（这个文件不会提交到 Git）
cp /path/to/无水印下载-11-1.3.3.apk input/original.apk

# 2. 构建、对齐、签名
./build.sh
```

也可以用环境变量指定输入和签名密钥：

```bash
ORIGINAL_APK=/path/to/original.apk \
KEYSTORE=keys/my-release.keystore \
./build.sh
```

脚本会：

1. 从输入 APK 中取出 `classes.dex` 和 `assets/` 下的第三方许可证；
2. 编译 `stubs/`、资源、`src/`；
3. 用 `d8` 只把新 UI 编成 `classes.dex`；
4. 把原版业务 DEX 作为 `classes2.dex`；
5. 用 `zipalign` + `apksigner`（v2/v3）签名。

输出：

```text
无水印下载-MD3-1.0.apk
```

## 目录

```text
src/                  MD3 界面层（新写的）
stubs/                编译期 API 签名，不进入 APK
res/                  MD3 图标、颜色、主题
input/                放原版 APK 的目录（被 .gitignore 忽略）
build.sh              构建脚本
NOTICE.md             原版代码与许可范围说明
LICENSE               MIT 许可证（只覆盖本仓库新增代码）
```

## 合规说明

- 原版「无水印下载」及其业务代码版权归原作者所有；本仓库不包含、也不
  授权这些代码。
- `build.sh` 会从你提供的 APK 中提取原版代码。由原版业务代码生成的安装
  包能否分发，取决于你是否获得了原作者的许可。
- 原版 APK 中的 `THIRD_PARTY_NOTICES.txt` 及其许可证文本会原样带入构建
  产物。
- 本项目的 UI 代码以 MIT 许可证开源；详见 [LICENSE](LICENSE) 和
  [NOTICE.md](NOTICE.md)。
- 本项目与抖音、小红书、哔哩哔哩、快手、微信、腾讯元宝或任何上游开源
  项目均无隶属关系。
- 请只保存你有权保存的内容，遵守平台条款、版权法和当地法律。

## 逆向背景

原 APK 的包名为 `cn.dousave.app`，版本 1.3.3（versionCode 11），签名证书
内部名为 `DouSave Local`。本仓库的 MD3 界面是基于对该 APK 的逆向分析重写
的；原版未提供公开源码仓库。原版使用的第三方组件和参考项目见原 APK 的
`THIRD_PARTY_NOTICES.txt`。

## 状态

- 已通过 `aapt2`、`javac`、`d8`、`zipalign`、`apksigner verify` 构建检查。
- 未在真实设备上完成安装/运行测试。
- 原平台接口发生变化时，解析功能可能失效。
