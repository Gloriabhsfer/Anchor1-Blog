# Anchor 1 — Whole-Body Manipulation 文档站（Blog）

仿照 [NVIDIA GR00T-WholeBodyControl](https://nvlabs.github.io/GR00T-WholeBodyControl/) 结构的 Anchor 1 开源模型文档站。**纯静态 HTML / CSS / JS，零构建依赖**——不需要 npm install、不需要框架，clone 下来即可渲染。

## 页面结构

```
index.html              首页 · News + 模型架构图（内嵌 SVG 动画，可点击链路高亮）
model-card.html         Model Card 模卡（Archon Robotics License）
installation.html       Installation 安装指南（含 G1 JetPack 6 刷机教程，英文）
checkpoints.html        Hugging Face 模型下载（motion bricks / ckpt）
quickstart.html         Quick Start（离线验证重放 + 实时仿真窗口）
tutorials/
├── sim2sim.html        教程 1：离线重放 / Planner / Sim2Sim 遥操验证（Isaac + MuJoCo）
├── teleop-data.html    教程 2：遥操数据组织 + LeRobot v2.1 数采
└── real-robot.html     教程 3：真机部署五要点 + Motion Token（global / relocate / reference / reconstruct）
assets/                 logo（黑/白）、favicon、架构图素材、JetPack 与 PICO 配图
css/ js/                主题（含暗色模式）与交互脚本
serve.mjs               带访问口令的静态服务器（Node ≥ 18，无依赖）
docs-server.sh          macOS 常驻内网服务脚本（launchd）
```

## 如何渲染 / 预览（三种方式）

### 方式 1：直接打开（最简单）

双击 `index.html` 即可。纯静态页面，无构建步骤，所有样式脚本均为本地相对路径引用。

### 方式 2：本地静态服务器（推荐）

```bash
# Python（无需任何安装）
python3 -m http.server 8321
# 打开 http://localhost:8321/

# 或 Node（带访问口令，适合共享）
node serve.mjs --port 8321
# 打开 http://localhost:8321/?token=<口令>
# 口令通过环境变量 AWBM_TOKEN 设置，未设置时自动生成并打印在终端
```

### 方式 3：内网常驻共享（macOS）

```bash
./docs-server.sh install   # 注册 launchd 常驻服务，开机自启
./docs-server.sh url       # 打印稳定的 .local 内网地址（含 token）
./docs-server.sh status    # 查看运行状态
./docs-server.sh stop      # 停止
```

同事访问 `./docs-server.sh url` 打印的地址即可（mDNS 主机名，不随 DHCP 漂移）。

## 部署到 GitHub Pages

仓库已带 `.github/workflows/pages.yml`：push 到 `main` 后，在仓库 **Settings → Pages → Source 选 GitHub Actions** 即自动发布。`.nojekyll` 已就位，无需其他配置。

## 素材再生成

- `assets/logo-*.png`、`favicon.png`：由原始 logo 经 `make_logo.py`（另存于工作区）重着色生成；
- `assets/arch-skel.png`、`arch-robot.png`：从 `assets/anchor1-arch.png`（技术报告架构图）裁剪、抠白底得到；
- `assets/jetpack-*.jpg`：引自 NVIDIA GR00T-WholeBodyControl 文档站（刷机教程配图）；
- `assets/pico-tracker-*.jpg`：PICO 体感追踪器 App 配置截图。

## 发布前待替换的占位符

- `your-org/anchor-whole-body-manipulation` → 真实代码仓库地址
- `your-org/anchor-wbm` → 真实 Hugging Face 仓库 ID
- 模卡中的评测数字、Checkpoint 文件大小、下载链接

## License

站点与文档：Apache-2.0；模型权重：Archon Robotics License（详见 Model Card 页）。

> 内部审阅用，公测确认前请勿外发。
