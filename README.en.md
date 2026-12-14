# LanChat — Offline LAN AI Assistant

**English** | [简体中文](./README.md)

LanChat is a fully offline AI chat server for Windows PCs. Start it on one host and let other devices on the same local network chat through a web browser — no client installation and no internet connection required. All inference runs on the host's CPU.

> This is a source repository. Large GGUF models and the compiled `server.exe` are not tracked by Git. Follow the Quick Start below to prepare a model and build the app.

The latest Windows x64 package is available on [GitHub Releases](https://github.com/moxiaodi12/LanChat/releases/latest); see [CHANGELOG.md](./CHANGELOG.md) for version history.

## Features

- **Fully offline**: the web assets, HTTP server and llama.cpp inference all run locally. No cloud API is required.
- **Browser access**: any modern browser on the same LAN can connect; nothing needs to be installed on client devices.
- **Single queue**: one reply is generated at a time, while other requests wait in order. The page shows queue position and generation speed.
- **Multi-turn chat with context monitoring**: conversation history is kept, and the sidebar shows current context usage and remaining tokens.
- **No silent history trimming**: history is never compressed, trimmed or shifted automatically. A request that does not fit is rejected; a reply that reaches the window limit is truncated and marked.
- **Adjustable output length**: the "Output" field controls the maximum reply length (default: 2048 tokens).
- **Markdown, code blocks and thinking**: code blocks have a one-click copy button, and model thinking sections can be expanded or collapsed.
- **Local history**: chats are stored in each browser's `localStorage`, can be exported as `.txt`, and can be cleared by starting a new conversation.
- **Configurable**: port, context window, model, system prompt and optional MTP speculative decoding are set in `config.ini`.

## Quick Start

### Requirements

- 64-bit Windows (Windows 7 or later)
- At least 3 GB of free memory is recommended (CPU inference; no discrete GPU required)
- A modern browser such as Chrome or Edge
- MinGW-w64 `g++` to build from source (see below)

> Prefer not to build? Download the Windows x64 release package from [GitHub Releases](https://github.com/moxiaodi12/LanChat/releases/latest), extract it, put a model in `models\`, and double-click `start.bat`. The release package does not include model weights.

### 1. Get the source

```powershell
git clone https://github.com/moxiaodi12/LanChat.git
cd LanChat
```

### 2. Prepare a model

Model weights are too large to be stored in this repository. Download a GGUF model from its publisher and place it in the `models\` directory. The default configuration expects:

```text
models\MiniCPM5-2B-Q4_K_M.gguf    # Q4_K_M quantization, about 1.5 GB
```

To use another model, update `Model` in `config.ini`. See [models/README.md](./models/README.md) for details.

### 3. Build

Install MinGW-w64 (the [WinLibs](https://winlibs.com/) UCRT runtime x86_64 build, GCC 13+, is recommended) and make sure `g++` is on `PATH`, or point to it with `GXX_OVERRIDE`.

From the repository root, run:

```bat
build.bat
```

The script compiles `server.cpp` and calls `pack.ps1` to create a ready-to-run `..\Web_AI\` folder next to the source directory:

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

- Compile only, without assembling: `build.bat compile`
- Assembly copies `web\`, `llama\`, `models\` and other files incrementally and never deletes existing files in the output folder (especially models)
- For build requirements, compiler flags and error troubleshooting, see [编译说明.txt](./编译说明.txt) (Chinese)

### 4. Run

Double-click `..\Web_AI\start.bat` (or run `server.exe` directly). The console prints the URLs:

```text
本机访问:    http://127.0.0.1:9090
局域网访问:  http://192.168.x.x:9090
```

Share the "局域网访问" (LAN access) URL with other devices on the same network and open it in a browser. The default HTTP port is 9090; if it is occupied, the server tries 9095, 9100, and so on. If Windows Firewall prompts on first launch, allow access on private networks.

Console commands: `quit` / `q` exits, `status` shows the queue, and `help` lists commands.

## Configuration

Edit `config.ini`, then restart the server for changes to take effect.

| Option | Default | Description |
| --- | --- | --- |
| `Port` | `9090` | HTTP port; tries +5 steps when occupied |
| `CtxSize` | `4096` | Context window in tokens (minimum 512); larger values use more memory |
| `Model` | `MiniCPM5-2B-Q4_K_M.gguf` | Model file name inside `models\` |
| `SystemPrompt` | see file | System prompt; continuation lines may start with `\|` |
| `Mtp` | `0` | Enables MTP speculative decoding; requires a model with `mtp.*` tensors |
| `MtpDraft` | `3` | Draft tokens per step when `Mtp=1` (range 1–8) |

The maximum reply length is not set in `config.ini`; it is controlled by the "Output" field in the web UI (default 2048 tokens, up to 1,000,000).

### Context policy

- The prompt budget equals the full `CtxSize`; no tokens are reserved for the reply.
- A reply that reaches the limit is truncated and marked in the UI.
- History is never silently compressed or trimmed. When the prompt no longer fits, the server returns `context_full` and asks you to start a new conversation.

## HTTP API

The web UI uses the following local endpoints (default `http://127.0.0.1:9090`):

| Method and path | Purpose |
| --- | --- |
| `GET /api/ping` | Liveness check |
| `GET /api/status?client=<id>` | Engine state, context usage and queue state |
| `GET /api/config` | Current system prompt, context size and model |
| `POST /api/chat` | Submit a chat request (`client`, `messages`, `max_tokens`); returns a `ticket` |
| `GET /api/result?ticket=<ticket>` | Poll a result: `queued`, `generating`, `done`, `error` or `cancelled` |
| `POST /api/cancel` | Cancel a queued or running request by `ticket` or `client` |

## Repository layout

```text
LanChat/
├─ server.cpp         C++17 single-file server: HTTP, queue, config, llama-server process control
├─ json.hpp           nlohmann/json single-header library
├─ web/index.html     Web UI (HTML/CSS/JS, single file)
├─ llama/             Bundled llama.cpp engine and runtime DLLs
├─ models/            Local models (GGUF files are excluded by .gitignore)
├─ config.ini         Configuration template
├─ start.bat          Launcher
├─ build.bat          One-step build and assembly
├─ pack.ps1           Product assembly script
├─ 使用说明.txt        End-user guide (Chinese)
├─ 使用说明.en.txt     End-user guide (English)
├─ 编译说明.txt        Detailed build guide (Chinese)
├─ e2e_test.ps1       HTTP API tests (server must be running)
├─ cdp_test.ps1       Browser UI checks via Edge (server must be running)
├─ CHANGELOG.md       Bilingual changelog
├─ README.md          Chinese README
└─ README.en.md       English README
```

## Development and testing

With the server running, execute from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\e2e_test.ps1
powershell -ExecutionPolicy Bypass -File .\cdp_test.ps1
```

`e2e_test.ps1` covers the API and context policy. `cdp_test.ps1` uses headless Edge to check the page and requires Edge to be installed.

## Troubleshooting

1. **Another device cannot open the page.** Confirm both devices are on the same LAN, allow `server.exe` through Windows Firewall, and use the "局域网访问" URL printed by the console.
2. **The server fails to start.** Check the console log: the usual causes are a missing model mentioned in `config.ini` under `models\`, an incomplete `llama\` folder, or insufficient memory. Keep at least 3 GB of free memory.
3. **Replies are slow.** Inference runs on the CPU, so speed depends on the processor. The first request also loads the model. Try a shorter output or a smaller model.
4. **The UI says the context is full.** This is intentional: history is not compressed automatically. Click "＋ 新对话" (New chat) to clear the context and continue.
5. **MTP is not taking effect.** The default model has no MTP tensors. Use a GGUF model with `mtp.*` tensors and set `Mtp` to `1`.
6. **Moving to another computer.** Copy the whole `Web_AI` folder (or the extracted release folder) to another 64-bit Windows PC and double-click `start.bat`; no runtime installation is needed.

## Security notes

- The server has no built-in authentication or HTTPS. Use it only on a trusted LAN and do not expose it directly to the internet.
- Chat history lives in browser `localStorage`; clearing browser data erases it.
- Runtime logs are written to `server.log`; handle that file with care.

## More

- The author's earlier introduction article (some details may be outdated; in Chinese): [CSDN blog](https://blog.csdn.net/2401_84336995/article/details/164121068?fromshare=blogdetail&sharetype=blogdetail&sharerId=164121068&sharerefer=PC&sharesource=2401_84336995&sharefrom=from_link)
- Version history: [CHANGELOG.md](./CHANGELOG.md)
- License: no open-source license has been specified for this repository yet.
