# Anchor 1 文档

[English](README.md) · [中文](README.zh.md)

面向 Unitree G1 的 Anchor 1 使用指南，涵盖安装、仿真、遥操作和 LeRobot 数采。

**[阅读文档](docs/index.zh.md)**

| 任务 | 指南 |
| --- | --- |
| 安装环境和下载模型 | [安装](docs/installation.zh.md) · [资源下载](docs/resources.zh.md) |
| 运行第一个仿真动作 | [快速开始](docs/quickstart.zh.md) |
| 使用 Pico 或 PNL 遥操作 | [Pico](docs/pico.zh.md) · [PNL](docs/pnl.zh.md) |
| 录制示范或适配数采 API | [数据采集](docs/data_collection.zh.md) · [API 接入](docs/integration.zh.md) |
| 准备真机操作 | [真机准备](docs/hardware.zh.md) |

部署命令在[代码仓库](https://github.com/lzpyx/Anchor1-temp/tree/release/anchor_1_release_v0)中执行，
本仓库用于维护和发布文档站。

## 本地预览

使用 Python 3.11 或更新版本：

```bash
python3.11 -m venv .venv-docs
.venv-docs/bin/python -m pip install -r docs/requirements.txt
.venv-docs/bin/python -m sphinx -W --keep-going -b html -d docs/build/doctrees docs docs/build/html
.venv-docs/bin/python scripts/check_docs_site.py docs/build/html
.venv-docs/bin/python -m http.server 8321 --bind 127.0.0.1 --directory docs/build/html
```

打开 http://127.0.0.1:8321/ 。

## 发布

在 **Settings → Pages → Source** 选择 **GitHub Actions**。打开
**Actions → documentation → Run workflow**，选择 `main`，勾选
**Publish reviewed documentation to GitHub Pages** 后运行。
普通 push 只构建和检查，手动发布才会更新网站。

## 协议

[Apache-2.0](LICENSE)。署名及来源见 [NOTICE](NOTICE) 和[素材说明](docs/_static/ASSET_CREDITS.txt)。
