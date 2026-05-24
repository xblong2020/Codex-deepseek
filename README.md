# Codex-deepseek

在 Windows 上为 Codex 桌面端接入 DeepSeek 模型，一键切换 OpenAI / DeepSeek，无需修改 Codex 源码。

## 工作原理

Codex 默认使用 OpenAI Responses API，DeepSeek 提供的是 Chat Completions API。本项目用两层本地服务做适配：

```
Codex Desktop
  → model-proxy.py       http://127.0.0.1:4445/v1  （模型名映射）
  → codex-relay          http://127.0.0.1:4446/v1  （Responses → Chat Completions）
  → DeepSeek API         https://api.deepseek.com/v1
```

## 文件说明

| 路径 | 说明 |
| --- | --- |
| `model-proxy.py` | 本地 HTTP 代理，处理模型名映射并转发请求 |
| `start-deepseek.ps1` | 一键启动 DeepSeek 本地 relay 和模型名代理 |
| `stop-deepseek.ps1` | 停止本地代理服务 |
| `switch-codex-provider.ps1` | 修改 Codex 配置，在 OpenAI 和 DeepSeek 之间切换 |

## 前置条件

- Windows 10/11
- PowerShell
- Python 3.x（确保 `python` 命令可用）
- DeepSeek API Key

## 首次安装

### 1. 设置 DeepSeek API Key

打开 PowerShell，执行：

```powershell
[Environment]::SetEnvironmentVariable("DEEPSEEK_API_KEY", "你的DeepSeek-API-Key", "User")
```

设置后**重启 PowerShell** 或重新登录系统让环境变量生效。

### 2. 安装 codex-relay

```powershell
pip install codex-relay --target .\deepseek-codex\pydeps
```

> 如果你已经安装过且 `pydeps\bin\codex-relay.exe` 存在，可跳过此步。

### 3. 切换到 DeepSeek

```powershell
cd "你的项目路径"
powershell -ExecutionPolicy Bypass -File .\deepseek-codex\switch-codex-provider.ps1 -Provider deepseek
```

## 开机后如何启动和使用

**⚠️ 重要：全程不要开 VPN / 代理 / 加速器！** DeepSeek API 从国内直连访问即可，开 VPN 反而会导致连接失败或 500 错误。

### 步骤一：启动本地代理

打开 PowerShell，进入项目目录后执行：

```powershell
cd "你的项目路径"
powershell -ExecutionPolicy Bypass -File .\deepseek-codex\start-deepseek.ps1
```

看到 `Ready. Keep this PowerShell window open while using Codex with DeepSeek.` 即表示启动成功。

**保持这个 PowerShell 窗口打开，不要关闭！**

### 步骤二：打开 Codex Desktop

启动 Codex 桌面端即可使用 DeepSeek 模型。Codex 中的所有对话都会通过本地代理走 DeepSeek API。

### 步骤三：使用完毕后停止

在启动代理的那个 PowerShell 窗口按任意键即可自动停止所有服务。

也可以另外打开 PowerShell 执行：

```powershell
cd "你的项目路径"
powershell -ExecutionPolicy Bypass -File .\deepseek-codex\stop-deepseek.ps1
```

### 日常使用总结

每次开机后只需两步：

1. 运行 `start-deepseek.ps1`，保持窗口打开
2. 打开 Codex Desktop

只要不关闭代理窗口，下次打开 Codex 无需重新启动代理。

## 切换回 OpenAI

关闭 DeepSeek 代理窗口，然后执行：

```powershell
cd "你的项目路径"
powershell -ExecutionPolicy Bypass -File .\deepseek-codex\switch-codex-provider.ps1 -Provider openai
```

重启 Codex Desktop。

## 再次切回 DeepSeek

```powershell
cd "你的项目路径"
powershell -ExecutionPolicy Bypass -File .\deepseek-codex\switch-codex-provider.ps1 -Provider deepseek
powershell -ExecutionPolicy Bypass -File .\deepseek-codex\start-deepseek.ps1
```

保持代理窗口打开，重启 Codex Desktop。

## 检查当前模式

```powershell
Select-String -Path "$env:USERPROFILE\.codex\config.toml" -Pattern "model_provider|^model\s*=|review_model"
```

DeepSeek 模式应看到 `model_provider = "deepseek-relay"`，OpenAI 模式应看到 `model_provider = "openai"`。

## 模型名映射

| Codex 请求模型 | 转发给 DeepSeek 的模型 |
| --- | --- |
| `gpt-5.4-mini` | `deepseek-v4-flash` |
| `gpt-5.4` | `deepseek-v4-flash` |
| `gpt-5.5` | `deepseek-v4-pro` |
| `gpt-5` | `deepseek-v4-pro` |

## PowerShell 无法运行脚本

首次运行可能需要允许当前用户执行本地脚本：

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

## 常见问题

### 提示找不到 DEEPSEEK_API_KEY

说明用户环境变量未设置或当前终端还没读到新变量。重新设置后重启 PowerShell：

```powershell
[Environment]::SetEnvironmentVariable("DEEPSEEK_API_KEY", "你的DeepSeek-API-Key", "User")
```

### 出现 401 Unauthorized

检查 API Key 是否正确、账户余额是否充足。

### 出现 500 或连接失败

检查是否开了 VPN / 代理。**关闭 VPN，直连即可。**

### 插件不可用

实测发现：如果一开始直接用中转站 API，Codex 中的插件功能可能不可用。解决方案是先切换到 OpenAI 账号登录模式，让 Codex 完成账号状态初始化后，再通过 `switch-codex-provider.ps1` 切换到 DeepSeek 模式。

## 安全说明

- **不要**把 API Key 写入 `config.toml` 或脚本
- 本项目通过 `DEEPSEEK_API_KEY` 环境变量读取密钥
- `.gitignore` 已排除 `__pycache__`、`pydeps/`、日志文件

---

## ☕ 请作者喝杯咖啡

如果这个项目帮到了你，欢迎打赏支持！

<div align="center">

| 微信 | 支付宝 |
|:---:|:---:|
| ![微信收款码](wechat-donate.jpg) | ![支付宝收款码](alipay-donate.jpg) |
| 微信扫码 | 支付宝扫码 |

</div>

---

## License

本项目脚本按项目用途发布。