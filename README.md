<div align="center">

<img src="media/logo.png" alt="托着脸发呆的 Yana" width="96" height="96" />

# Yana · macOS 桌宠

**一只住在 Mac 桌面上的卷发小姑娘。她会散步、喝咖啡、抱着枕头午睡，也会在你点她时比个心。**

<p>
  <a href="https://github.com/zhaipan0211-droid/Yana/releases/latest"><img src="https://img.shields.io/badge/release-v0.3.5-C65E4F" alt="版本 v0.3.5" /></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-555555?logo=apple&amp;logoColor=white" alt="macOS 13 及以上" />
  <img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&amp;logoColor=white" alt="Swift 与 SwiftUI" />
  <img src="https://img.shields.io/badge/AppKit-Core%20Graphics-367DBA" alt="AppKit 与 Core Graphics" />
  <img src="https://img.shields.io/badge/Apple%20Silicon-Intel-418477" alt="Apple 芯片与 Intel" />
  <img src="https://img.shields.io/badge/DeepSeek-optional-5369CD" alt="可选 DeepSeek 聊天" />
</p>

**[下载 Mac 版和中文教程](https://github.com/zhaipan0211-droid/Yana/releases/download/v0.3.5/Yana-Mac-0.3.5-Guide.zip)**　·　[在线阅读教程](output/pdf/Yana-Mac使用教程.pdf)　·　[版本说明](https://github.com/zhaipan0211-droid/Yana/releases/latest)

</div>

---

Yana 是一款 **Mac 原生桌面宠物**。打开后，她会沿着桌面散步，偶尔停下来做瑜伽、办公或发呆。右键可以从 **15 个动作和表情** 里挑一个，让她陪你做同一件事。

**单击比心，双击聊天，拖动换位置。** 聊天默认使用离线短句，也可以在设置里接入自己的 DeepSeek API Key。

> 💡 **下载就能用。** 桌宠动作和离线聊天都不需要 API Key，也不用安装开发工具。支持 macOS 13 及以上版本。

## 🎬 操作演示

![Yana 的动作菜单及对应动画，依次展示散步、午休、喝咖啡和比心](media/demo.gif)

右键点 Yana，选「桌面 → 午休」，她会蜷在粉色枕头上，随着呼吸轻轻起伏。点「自由活动」，她就会自己换动作。

## 📊 交互流程

```mermaid
flowchart LR
    A["启动 Yana"] --> B["自由活动"]
    B --> C["右键选动作"]
    C --> D["日常 · 桌面 · 表情包"]
    D -->|点自由活动| B
    B --> E["双击聊天"]
    E --> F["离线短句 · 默认"]
    E -->|手动开启| G["DeepSeek 聊天"]
```

## ✨ 功能特性

| 功能 | 怎么用 |
| --- | --- |
| 🖥️ 桌面陪伴 | 散步、跑步、瑜伽、办公、发呆、午休。自由活动时，中午 12 点至下午 2 点有机会自动午休。 |
| ☕ 日常动作 | 吃饭、看 iPad、喝咖啡。喝咖啡时，Yana 会举杯、用吸管抿一口，再把杯子放下。 |
| 💗 六种表情 | 开心、伤心、生气、爱你哦（比心）、惊讶、无语。单击人物也能触发比心。 |
| 🖱️ 桌面控制 | 拖动定位，右键切换小、中、大三档尺寸，也可以暂停、隐藏或归位。 |
| 💬 聊一会儿 | 双击打开聊天窗口。输入一句话，按回车发送。 |
| 🔐 换一台 Mac | 密钥可保存在本机钥匙串，也可用迁移口令加密导出。两台 Mac 可以使用不同的 Apple 账户。 |

<details>
<summary><strong>查看更多动作动图</strong> · 散步、跑步、瑜伽、办公和午休</summary>

<p align="center">
  <img src="Yana.gif" width="49%" alt="散步、跑步、瑜伽和办公" />
  <img src="Yana-Nap.gif" width="49%" alt="蜷在粉色枕头上午休" />
</p>

</details>

## 🚀 快速开始

1. **下载** [Yana-Mac-0.3.5-Guide.zip](https://github.com/zhaipan0211-droid/Yana/releases/download/v0.3.5/Yana-Mac-0.3.5-Guide.zip)（约 13 MB），解压后会看到中文教程和 `Yana-Mac.zip`。
2. **安装** 再解压 `Yana-Mac.zip`，将 `Yana.app` 拖到「应用程序」文件夹。
3. **启动** 双击 Yana。她会出现在桌面右下角，屏幕顶部菜单栏也会多出一颗爱心。

> ⚠️ 当前版本采用本地临时签名，尚未经过 Apple 公证。如果提示「无法验证开发者」，请先核实下载来源，再参考 [Apple 官方说明](https://support.apple.com/zh-cn/102445)。如果系统提示文件损坏或有害，请停止打开。

## ⚙️ 聊天设置与隐私

**双击 Yana → 点聊天窗口右上角的滑杆图标 → 填写自己的 API Key → 打开 DeepSeek 开关。** 想在下次启动时继续使用，可点「存入本机钥匙串」。

| 项目 | 数据如何处理 |
| --- | --- |
| 离线聊天 | 由本地预设短句回复。离线记录不会发给 DeepSeek。 |
| 云端聊天 | 开启后将当前消息和本次云端对话最近 10 轮发送给 DeepSeek，使用你的 API 额度。 |
| 聊天记录 | 保存在本机 `~/Library/Application Support/Yana/history.json`。打开聊天和使用时清理超过 7 天的消息。清空后 8 秒内可撤销。 |
| API Key | 未保存的密钥会在关闭联网或退出时清除。已保存的密钥可在设置中点「移除本机密钥」删除。 |

<details>
<summary><strong>如何把密钥带到另一台 Mac？</strong></summary>

1. 在原电脑的聊天设置里点「加密导出…」，设置至少 12 个字符的独立口令，保存 `Yana.yanakey`。
2. 将迁移文件传到另一台 Mac，单独保管口令。不要把真实密钥、迁移文件或口令上传到 GitHub。
3. 新电脑安装 Yana 后，进入聊天设置，点「导入密钥…」，选择文件并输入口令。确认保存后，手动打开 DeepSeek。
4. 两台 Mac 共用同一份 API 额度，聊天记录各自保留。换密钥后需重新导入。忘记口令时，可在原电脑重新导出。

[查看图文教程第 4 页](output/pdf/Yana-Mac使用教程.pdf#page=4)

</details>

<details>
<summary><strong>看不到 Yana，或者她一直停在同一个动作？</strong></summary>

- 点菜单栏爱心，选择「显示 Yana」或「回到桌面右下角」。如果爱心也消失了，请从「应用程序」重新启动 Yana。
- 手动选定动作后，Yana 会一直保持该动作。点「自由活动」恢复自动切换。
- 打开聊天或动作菜单时，桌宠动画会暂停。关闭窗口后，若仍处于暂停状态，请点「继续」。

</details>

## 🧱 技术栈

| 模块 | 实现 |
| --- | --- |
| 🖥️ 桌面窗口 | Swift · AppKit，透明浮窗、菜单栏入口、拖动与屏幕边界检测 |
| 🎨 动作渲染 | Core Graphics · ImageIO，角色分层、步态、卷发与挎包摆动、午休呼吸 |
| 🎛️ 交互界面 | SwiftUI，动作选择、聊天窗口与密钥设置 |
| 💬 聊天 | 本地规则回复 · 可选 [DeepSeek API](https://api-docs.deepseek.com/zh-cn/) |
| 🔒 本机存储 | JSON 聊天记录 · macOS 钥匙串 · CryptoKit 加密迁移 |

## 📁 目录结构

```text
Assets/           应用图标、角色设定卡、原始插画和制作说明
Sources/          桌宠窗口、动画、聊天和密钥管理
Tools/            预览生成、动画检查与密钥测试
media/            项目首页图标和菜单演示动图
output/pdf/       Mac 中文图文教程
Info.plist        应用标识、版本和最低系统要求
build.sh          构建通用 Mac 应用和 ZIP 安装包
```

## 🛠️ 从源码构建

在装有 Swift 和 Xcode Command Line Tools 的 Mac 上执行以下命令。

```bash
git clone https://github.com/zhaipan0211-droid/Yana.git
cd Yana
./build.sh
open dist/Yana.app
```

构建脚本分别编译 `arm64` 和 `x86_64`，再合并为通用应用，输出 `dist/Yana.app` 和 `dist/Yana-Mac.zip`。

## 🧪 测试与预览

在项目根目录完成构建后运行以下命令。生成 GIF 需要额外安装 FFmpeg。

```bash
# 检查三档尺寸下的动作边界、肢体连接、落脚位置、咖啡杯和吸管
bash Tools/verify.sh

# 生成动作预览和独立表情 GIF
bash Tools/preview.sh
```

密钥测试使用随机生成的临时数据，在本机钥匙串中创建并清理独立测试项，无需真实 API Key。

```bash
swiftc -O Sources/KeyTransfer.swift Tools/KeyChecks.swift -o .build/keychecks
.build/keychecks
```

---

## 📚 更多文档

| 文档 | 内容 |
| --- | --- |
| [Mac 使用教程 · PDF](output/pdf/Yana-Mac使用教程.pdf) | 安装、动作控制、聊天设置、跨 Mac 迁移密钥 |
| [角色素材制作说明](Assets/制作说明.md) | 角色参考图、午休插画与动画制作方式 |
| [版本发布记录](https://github.com/zhaipan0211-droid/Yana/releases) | 安装包、版本说明和更新内容 |
