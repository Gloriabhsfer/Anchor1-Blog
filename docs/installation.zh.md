# 安装

[English](installation.md) · [中文](installation.zh.md) · [文档首页](index.zh.md)

## 获取源码

```bash
git clone https://github.com/ArchonRobotics/anchor.git
cd anchor
```

后续部署命令均在克隆的代码仓库根目录执行，默认模型为 `anchor_1_release_v0`。

## 准备资源与平台依赖

```{warning}
**G1 真机部署前，必须先将机器人机载 Orin 刷机到 JetPack 6.2，再准备运行环境依赖。**

**请先完成 [NVIDIA G1 JetPack 6.2 刷机教程](https://nvlabs.github.io/GR00T-WholeBodyControl/references/jetpack6.html)。** 教程包含 NVMe 镜像写入和 Orin 模块刷写两个部分。刷机前请备份机器人数据并确认目标 SSD，镜像写入会覆盖其内容。此要求针对 G1 机载 Orin，x86 仿真电脑不需要刷 JetPack。
```

**前置要求（Prerequisites）**

运行机器人前，完成以下引用的安装前置要求：

> 1. **已完成 [Installation Guide](https://nvlabs.github.io/GR00T-WholeBodyControl/getting_started/installation_deploy.html)** —— 已安装 TensorRT、克隆仓库并完成 C++ 部署程序构建。

NVIDIA 指南用于参考平台环境准备；Anchor 的仓库和构建命令以本页为准，版本要求见[依赖说明](dependencies.zh.md)。

```{warning} 安全警告（Safety Warning）
机器人可能造成危险。请确保周围有清晰的安全区域，并安排安全操作员在键盘前随时准备触发急停。使用本软件的风险由使用者自行承担；作者和贡献者不对使用或误用本项目造成的任何损坏、伤害或损失负责。
```

1. 安装 [Policy、Planner 和 Assets](resources.zh.md)。该页提供一键下载、SHA256 校验和离线安装说明。
2. 按[依赖](dependencies.zh.md)及 [`config/runtime_resources.json`](https://github.com/ArchonRobotics/anchor/blob/main/config/runtime_resources.json)准备 SDK／原生库。三个 HF 包**不包含完整平台工具链**；setup 需要匹配的 CycloneDDS、Unitree SDK 和 XRoboToolkit binding 源码／库。
3. 按[官方说明](https://docs.astral.sh/uv/getting-started/installation/)安装 `uv`，准备与目标运行时兼容的 NVIDIA 驱动；`scripts/setup.sh` 创建 Python 3.10 环境。

缺少 SDK 时先补齐，再执行 setup。模型和 assets 下载完成不等于全新机器已能部署。

## 构建并检查

在已准备上述资源的 Debian/Ubuntu 主机执行：

```bash
sudo apt-get install build-essential cmake pkg-config libeigen3-dev libzmq3-dev   cppzmq-dev libmsgpack-dev nlohmann-json3-dev zlib1g-dev libgoogle-glog-dev
bash scripts/setup.sh
./run.sh scripts/install_tensorrt_sdk.py
bash scripts/build_cpp.sh production
./run.sh scripts/verify_environment.py --backend tensorrt --output reports/environment_trt.json
```

`./run.sh` 自动使用当前仓库的部署解释器，无需手工激活其他环境。首次 GPU 验收可能编译引擎，失败时保留阶段日志和回执；`nvidia-smi` 正常不能代替推理检查。

## 按输入方式准备

默认仿真和离线回放使用 **MuJoCo**，已包含在部署环境依赖中。构建完成后即可按照[快速开始](quickstart.zh.md)操作，无需安装 Isaac Sim 或数采环境。使用其他输入时，按下表准备对应资源。

| 任务 | 额外准备 |
| --- | --- |
| 已准备的 offline replay | 部署环境即可；无需人体标定 |
| Planner | Planner 包与目标机引擎验收；无需人体标定 |
| PN-Link | [Noitom SDK](noitom_sdk.zh.md)、Axis Studio 和[实时标定](pnl.zh.md) |
| Pico | 平台匹配的 XRoboToolkit 接收服务与 bindings、头显设置和[实时标定](pico.zh.md) |

## 可选功能

仅在需要对应功能时安装：

| 功能 | 适用场景 | 额外准备 |
| --- | --- | --- |
| Isaac Sim | 在 PhysX 仿真后端运行回放或遥操 | [独立 Isaac 环境与资源](isaac_sim2sim.zh.md) |
| 数据采集 | 将机器人状态、参考目标和策略输入输出保存为 LeRobot 数据集 | [独立数采环境](data_collection.zh.md) |

MuJoCo 回放和普通真机 Planner／遥操均不需要安装这两项。

下一步阅读[快速开始](quickstart.zh.md)。真机前完成[目标机验收](hardware.zh.md)及对应输入指南；环境安装和离线验收不会启动实时控制会话。
