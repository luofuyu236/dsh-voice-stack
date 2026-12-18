# dsh-voice-stack 安装断点（2026-10-22）

> 这份文件是**暂停时的手写记录**，不是项目自带文档。继续安装前先读这一页。

## 结论先说

**只装 TTS（说话），不装 ASR（听话）** —— 因为本机 GPU 是 RTX 4060 Laptop，
**8 GB 显存装不下两个模型**（官方文档：8 GB 只能常驻一个，推荐只跑 TTS ≈3 GB）。

## 环境事实（已实测）

| 项 | 值 |
| --- | --- |
| GPU | NVIDIA RTX 4060 Laptop，**8188 MiB** |
| 驱动 | 566.24，**支持 CUDA 12.7**（→ 最高可用 cu126 轮子，**不能用 cu128**） |
| CPU / RAM | i7-14650HX 16 核 / 15.8 GB |
| D 盘 | 126 GB 空闲 |
| Python | 3.12.5（`C:\Users\<user>\AppData\Local\Programs\Python\Python312\python.exe`） |
| ffmpeg | 9.0.2，已装（winget），位于 `...\WinGet\Packages\Gyan.FFmpeg...\bin` |
| 仓库位置 | `dsh-voice-stack` |
| **ASCII junction** | **`D:\dsh-voice` → `dsh-voice-stack`**（必须从这里跑，中文路径会炸依赖） |

## 已完成

- [x] ffmpeg 安装
- [x] ASCII junction 建立
- [x] `.venv-tts` 建好 + **全部 TTS 依赖装完**（1.5 GB）
- [x] CosyVoice v2.0 **源码已解压**（`third_party\CosyVoice-2.0\cosyvoice\cli\cosyvoice.py` 存在）
      - 唯一失败：`examples/libritts/cosyvoice/cosyvoice` 长路径，**不影响核心**

## 卡在哪

**当前 `.venv-tts` 里是 CPU 版 torch**：
```
torch 2.15.0+cpu  |  cuda False
```
原因：`install.ps1` 硬编码 `torch==2.11.0` + 默认 `cu128` 源，
而 **cu121 源最高只有 2.5.1**（所以第 1 步静默失败），第 2 步就从清华源拉了个 CPU 版。

## 下一步（按顺序）

### 1. 换 CUDA 版 torch（约 2.5 GB，慢）

```powershell
$py = 'D:\dsh-voice\.venv-tts\Scripts\python.exe'
& $py -m pip install --no-cache-dir "torch==2.9.1" "torchaudio==2.9.1" `
    --index-url https://download.pytorch.org/whl/cu126
```

> **为什么是 cu126 / 2.9.1**：驱动 12.7 支持到 cu126；cu128 需要驱动 ≥12.8（本机不够）。
> 各索引实测最高版本：cu121→2.5.1、cu124→2.6.0、**cu126→2.9.1**、cu128→2.11.0。

验证：
```powershell
& $py -c "import torch;print(torch.__version__, torch.cuda.is_available())"
# 期望：2.9.1+cu126 True
```

### 2. 下载 TTS 模型（约 4.4 GB）

```powershell
cd D:\dsh-voice
& '.venv-tts\Scripts\python.exe' scripts\download-models.py --only tts
```

**必须带 `--only tts`**，否则会连 ASR 的 4.4 GB 一起下。

### 3. 补 assets / config（install.ps1 的后半段没跑到）

`install.ps1` 会做这两件事，但它前面会重新触发 torch 安装/模型下载。
**最简单**：直接跑一次 `install.ps1`，它幂等——已完成的会跳过，缺的补上：

```powershell
# 先确保 ffmpeg 在 PATH（子进程继承的 PATH 可能没有）
$ff = 'C:\Users\<user>\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.0.2-full_build\bin'
$env:PATH = "$ff;$env:PATH"
powershell -NoProfile -ExecutionPolicy Bypass -File D:\dsh-voice\_run_install.ps1
```

它会补齐：`assets\prompt.wav`（SAPI 生成的 3 秒参考音）+ `config\config.json`。

### 4. 启动服务并自检

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File D:\dsh-voice\scripts\restart-guards.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File D:\dsh-voice\scripts\verify.ps1
```
> `verify.ps1` 里 **asr 那两项会 FAIL**（没装 ASR），属预期。看 tts 部分 PASS 即可。

### 5. 装插件 + 技能

- 插件：`D:\dsh-voice\plugin\` 作为 bundle 装进 DSH profile（工具名 `voice_say`）
- 技能：`D:\dsh-voice\skill\speak\` 复制到 `C:\Users\<user>\.dsh\skills\speak\`
- 然后**完全重启 DSH**

## 已修改的文件（相对原版）

| 文件 | 改动 | 原版备份 |
| --- | --- | --- |
| `scripts\install.ps1` | ① 只建 `.venv-tts`（`$asrPy` 指向 tts 环境）② 模型下载加 `--only tts` | `install.ps1.orig` |
| `runtime.json`(无关) | — | — |

> `scripts\download-models.py` **未改**，它原生支持 `--only tts`。

## 辅助文件（可删）

- `D:\dsh-voice\_run_install.ps1` —— 注入 ffmpeg PATH 的包装脚本，第 3 步要用，**暂留**
- `D:\dsh-voice\install.log` / `.err` —— 上次安装日志
- `D:\dsh-voice\torch-fix.log` / `.err` —— torch 替换日志

## 坑（都已踩过）

1. **中文路径会炸依赖** → 必须从 `D:\dsh-voice` junction 跑，不能从 `dsh-voice-stack` 直接跑
2. **别用 `Set-Content -Encoding UTF8` 写配置**（加 BOM，DSH 客户端起不来）
3. **`torch==2.11.0` 只有 cu128 有**，而 cu128 要驱动 12.8 —— 本机 12.7 装不了
4. **子进程继承的 PATH 是旧的** —— winget 装完 ffmpeg 后当前会话仍看不到，必须显式注入
5. **8 GB 显存只能跑一个模型** —— ASR 那 6.5 GB 别想和 TTS 共处
