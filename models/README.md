# models

此目录用于存放本地 GGUF 模型文件。模型权重体积较大，不随仓库分发，并已被 `.gitignore` 排除。

This directory holds local GGUF model files. Model weights are not distributed with this repository and are excluded by `.gitignore`.

## Default model / 默认模型

`config.ini` 默认使用 `MiniCPM5-2B-Q4_K_M.gguf`（Q4_K_M 量化，约 1.5 GB）：

```text
models/
└─ MiniCPM5-2B-Q4_K_M.gguf
```

请从模型发布方获取对应的 GGUF 文件并放入本目录。如需改用其他模型，请修改 `config.ini` 中的 `Model = ...`，并确认该模型与随附的 llama.cpp 引擎兼容。

Download a compatible GGUF from the model publisher and place it here. To use another model, update `Model = ...` in `config.ini`. The model must be supported by the bundled llama.cpp engine.
