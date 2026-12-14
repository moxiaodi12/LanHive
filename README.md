# LanChat · 局域网离线 AI 助手

**简体中文** | [English](./README.en.md)

LanChat 是一个可在 Windows 电脑上完全离线运行的局域网 AI 聊天服务：只需在一台主机上启动，局域网内其他设备用浏览器打开地址即可对话，无需安装客户端，也无需连接互联网。

> 本仓库是源码仓库：大型 GGUF 模型文件和编译产物 `server.exe` 不纳入 Git，请按下文「快速开始」准备模型并构建。

最新 Windows x64 发行包见 [GitHub Releases](https://github.com/moxiaodi12/LanChat/releases/latest)，版本变更见 [CHANGELOG.md](./CHANGELOG.md)。

## 功能特性

- **完全离线**：网页资源、HTTP 服务与 llama.cpp 推理都在本机运行，不依赖云端 API。
- **浏览器访问**：其他设备只需现代浏览器，无需安装任何软件。
- **单队列轮流生成**：同一时间只生成一个回答，其他用户自动排队；页面实时显示队列位置与生成速度。
- **连续对话与上下文监控**：保留对话历史，左侧实时显示本轮上下文占用与剩余 token。
- **不静默裁剪历史**：不会自动压缩、裁剪或移动上下文；上下文放不下时拒绝发送，生成达到窗口上限时截断并提示。
- **可调输出长度**：网页输入框右侧的「输出」决定单次回答上限，默认 2048 tokens。
- **Markdown / 代码块 / 思考过程**：支持代码块一键复制，思考内容可折叠展开。
- **本地记录**：聊天记录保存在各自浏览器的 `localStorage` 中，可导出为 `.txt`，可随时开始新对话。
- **灵活配置**：端口、上下文窗口、模型、系统提示词与 MTP 投机解码均可在 `config.ini` 中调整。

## 快速开始

### 环境要求

- Windows 64 位（Windows 7 及以上）
- 建议至少 3 GB 空闲内存（纯 CPU 推理，无需独立显卡）
- Chrome / Edge 等现代浏览器
- 从源码构建需要 MinGW-w64 `g++`（见下文）

> 不想从源码构建？可直接从 [GitHub Releases](https://github.com/moxiaodi12/LanChat/releases/latest) 下载 Windows x64 发行包，解压并把模型放入 `models\` 后双击 `start.bat`。发行包不包含模型权重。

### 1. 获取源码

```powershell
git clone https://github.com/moxiaodi12/LanChat.git
cd LanChat
```

### 2. 准备模型

模型权重因体积较大不随仓库分发，请从模型发布方获取 GGUF 文件，然后放到 `models\` 目录。默认配置需要：

```text
models\MiniCPM5-2B-Q4_K_M.gguf    # Q4_K_M 量化，约 1.5 GB
```

使用其他模型时，请修改 `config.ini` 中的 `Model`。更多说明见 [models/README.md](./models/README.md)。

### 3. 构建

安装 MinGW-w64（推荐 [WinLibs](https://winlibs.com/) UCRT runtime x86_64 版本，GCC 13+），并确保 `g++` 在 `PATH` 中，或者用 `GXX_OVERRIDE` 指定完整路径。

在仓库根目录运行：

```bat
build.bat
```

脚本会编译 `server.cpp` 并调用 `pack.ps1`，在源码目录的上一级生成可直接运行的 `..\Web_AI\` 文件夹：

```text
Web_AI\
├─ server.exe
├─ start.bat
├─ config.ini
├─ web\index.html
├─ llama\
├─ models\README.md
├─ 使用说明.txt
└─ 使用说明.en.txt
```

- 只编译不组装：`build.bat compile`
- 组装会增量复制 `web\`、`llama\`、`models\` 等，不会删除产物目录中已有文件（特别是模型）
- 更详细的编译环境、参数和报错排查见 [编译说明.txt](./编译说明.txt)

### 4. 启动

双击 `..\Web_AI\start.bat`（或直接运行 `server.exe`）。控制台会显示访问地址：

```text
本机访问:    http://127.0.0.1:9090
局域网访问:  http://192.168.x.x:9090
```

把「局域网访问」地址发给同一局域网内的其他设备，用浏览器打开即可。默认端口 9090，被占用时会自动以 +5 递增寻找空闲端口（9095、9100……）。首次启动若弹出 Windows 防火墙提示，请允许专用网络访问。

控制台命令：`quit` / `q` 退出，`status` 查看队列状态，`help` 查看帮助。

## 配置说明

编辑 `config.ini` 后需重启服务器生效。

| 配置项 | 默认值 | 说明 |
| --- | --- | --- |
| `Port` | `9090` | HTTP 端口；被占用时自动每次 +5 寻找空闲端口 |
| `CtxSize` | `4096` | 上下文窗口（tokens），最小 512；越大内存占用越高 |
| `Model` | `MiniCPM5-2B-Q4_K_M.gguf` | 模型文件名（放在 `models\` 内） |
| `SystemPrompt` | 见文件 | 系统提示词；多行内容可在下一行以 `\|` 开头续写 |
| `Mtp` | `0` | MTP 投机解码开关；仅对带 `mtp.*` 张量的模型有效 |
| `MtpDraft` | `3` | 每轮草稿预测 token 数（`Mtp=1` 时生效，范围 1–8） |

单次回答最大长度不在 `config.ini` 中配置，而由网页的「输出」输入框决定（默认 2048 tokens，上限 1,000,000）。

### 上下文策略

- 提示词可用 token 上限等于 `CtxSize`，不会为回答预留空间。
- 回答写到上限时会直接截断，并在界面上标注「已达上限」。
- 历史不会被静默压缩或裁剪；上下文不足以容纳本次请求时，服务器返回 `context_full` 并提示开启新对话。

## HTTP API

Web 界面通过以下本地接口与服务器通信（默认 `http://127.0.0.1:9090`）：

| 方法与路径 | 作用 |
| --- | --- |
| `GET /api/ping` | 存活检查 |
| `GET /api/status?client=<id>` | 引擎状态、上下文占用、队列状态 |
| `GET /api/config` | 当前系统提示词、上下文大小与模型 |
| `POST /api/chat` | 提交对话（`client`、`messages`、`max_tokens`），返回 `ticket` |
| `GET /api/result?ticket=<ticket>` | 轮询结果：`queued` / `generating` / `done` / `error` / `cancelled` |
| `POST /api/cancel` | 按 `ticket` 或 `client` 取消排队或生成 |

## 项目结构

```text
LanChat/
├─ server.cpp          C++17 单文件主程序：HTTP 服务、队列、配置、llama-server 进程管理
├─ json.hpp            nlohmann/json 单头文件库
├─ web/index.html      网页界面（HTML/CSS/JS，单文件）
├─ llama/              随附的 llama.cpp 引擎与运行库 DLL
├─ models/             本地模型目录（GGUF 已被 .gitignore 排除）
├─ config.ini          配置模板
├─ start.bat           启动脚本
├─ build.bat           一键编译 + 组装
├─ pack.ps1            产物组装脚本
├─ 使用说明.txt         最终用户使用说明
├─ 使用说明.en.txt      英文使用说明
├─ 编译说明.txt         详细编译说明
├─ e2e_test.ps1        HTTP 接口测试（需先启动服务器）
├─ cdp_test.ps1        浏览器界面调试（需 Edge 与已启动的服务器）
├─ CHANGELOG.md        中英文更新记录
├─ README.md           中文说明
└─ README.en.md        英文说明
```

## 开发与测试

启动服务器后，在仓库根目录运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\e2e_test.ps1
powershell -ExecutionPolicy Bypass -File .\cdp_test.ps1
```

`e2e_test.ps1` 验证接口与上下文策略；`cdp_test.ps1` 使用 Edge 的无头模式验证页面渲染，要求本机已安装 Edge。

## 常见问题

1. **其他电脑打不开网页？** 确认两台设备在同一局域网；确认 Windows 防火墙放行了 `server.exe`；使用控制台显示的「局域网访问」地址。
2. **启动失败？** 查看控制台日志：通常是 `models\` 下缺少 `config.ini` 指定的模型、`llama\` 不完整，或内存不足。建议至少保留 3 GB 空闲内存。
3. **回复很慢？** 纯 CPU 推理，速度取决于 CPU；首次请求需要加载模型；可减少输出长度或换用更小的模型。
4. **提示上下文已满？** 这是设计行为：不会自动压缩或裁剪历史。点击「＋ 新对话」清空当前上下文后重新提问。
5. **MTP 不生效？** 默认模型不带 MTP 头；需换用带 `mtp.*` 张量的 GGUF 模型，并把 `Mtp` 设为 `1`。
6. **换电脑使用？** 把整个 `Web_AI` 文件夹（或解压后的发行包文件夹）复制到另一台 64 位 Windows 电脑，双击 `start.bat` 即可，无需安装运行库。

## 安全提示

- 服务器没有内置账号或权限验证，也不提供 HTTPS；请只在可信的局域网中使用，不要直接暴露到公网。
- 聊天记录保存在浏览器 `localStorage`，清除浏览器数据会丢失。
- 运行日志写入 `server.log`，请注意不要泄露该文件。

## 其他

- 作者早前的介绍文章（部分内容可能已过期）：[CSDN 博客](https://blog.csdn.net/2401_84336995/article/details/164121068?fromshare=blogdetail&sharetype=blogdetail&sharerId=164121068&sharerefer=PC&sharesource=2401_84336995&sharefrom=from_link)
- 版本变更：[CHANGELOG.md](./CHANGELOG.md)
- 许可证：当前仓库未指定开源许可证。
