# 更新记录 / Changelog

本文件记录 LanHive 的主要版本更新。  
Notable changes to LanHive are recorded in this file.

## v1.1.1 — 2026-12-14

### 中文

- 项目品牌由 LanChat 更名为 LanHive；仓库名、文档与发行包文件名同步更新。
- 程序启动日志更新为 LanHive v1.1.1。

### English

- Renamed the project from LanChat to LanHive and updated the repository name, documentation and release package file names.
- Updated the startup banner to LanHive v1.1.1.

[v1.1.0...v1.1.1](https://github.com/moxiaodi12/LanHive/compare/v1.1.0...v1.1.1)

## v1.1.0 — 2026-12-14

### 中文

- 默认模型切换为 MiniCPM5-2B（Q4_K_M，约 1.5 GB）；模型权重不随仓库或发行包分发。
- 新增 `SystemPrompt` 系统提示词配置，支持单行 `\n` 与以 `|` 开头的多行续写。
- 重做上下文策略：不再自动压缩、裁剪或移动历史；提示词装不下时返回 `context_full`（HTTP 409），回复达到上限时截断并标记。
- 输出长度改由网页「输出」输入框按次设置（默认 2048 tokens），不再使用 `config.ini` 的 `MaxTokens`。
- 更新网页界面与状态显示：上下文占用、排队状态、生成速度、停止生成、新对话、导出、思考折叠与 Markdown/代码块渲染。
- 更新构建、打包与测试脚本；新增 `.gitignore`，排除 GGUF 模型和本地运行产物。
- 重写中文 README，新增英文 README、英文使用说明与双语更新记录。
- 发布 Windows x64 发行包（不含模型权重）。

### English

- Switched the default model to MiniCPM5-2B (Q4_K_M, about 1.5 GB); model weights are not distributed in the repository or release package.
- Added the `SystemPrompt` configuration option, with `\n` escapes and multiline continuation lines starting with `|`.
- Reworked context handling: history is no longer compressed, trimmed or shifted automatically; prompts that do not fit return `context_full` (HTTP 409), and replies reaching the limit are truncated and marked.
- Output length is now set per request in the web UI "Output" field (default 2048 tokens) instead of `MaxTokens` in `config.ini`.
- Updated the web UI and status display: context usage, queue status, generation speed, stop generation, new chat, export, collapsible thinking and Markdown/code-block rendering.
- Updated build, packaging and test scripts; added `.gitignore` to exclude GGUF models and local runtime output.
- Rewrote the Chinese README and added an English README, an English user guide and a bilingual changelog.
- Published a Windows x64 release package (model weights excluded).

## v1.0.0 — 2026-10-03

- 初始公开发布。 / Initial public release.

[v1.0.0...v1.1.1](https://github.com/moxiaodi12/LanHive/compare/v1.0.0...v1.1.1)
