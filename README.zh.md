# Anchor 1 文档

[English](README.md) · [中文](README.zh.md) · [文档源码](docs/index.zh.md)

本仓库使用 Sphinx 构建 Anchor 1 的完整中英文公开文档。
同步来源为 [Anchor1-temp 的 release/anchor_1_release_v0 分支](https://github.com/lzpyx/Anchor1-temp/tree/98d94cf4df16f546a1e46b2cdc98929ed408975e/docs)，
对应源码提交 `98d94cf4df16f546a1e46b2cdc98929ed408975e`。
代码、配置及模型链接固定到该源码版本。两份动作库 README 用于构建文档，不包含模型权重或录制数据。

## 本地预览

使用 Python 3.11 或更新版本，在仓库根目录执行：

```bash
python3.11 -m venv .venv-docs
.venv-docs/bin/python -m pip install -r docs/requirements.txt
.venv-docs/bin/python -m sphinx -W --keep-going -b html -d docs/build/doctrees docs docs/build/html
.venv-docs/bin/python scripts/check_docs_site.py docs/build/html
.venv-docs/bin/python -m http.server 8321 --bind 127.0.0.1 --directory docs/build/html
```

打开 http://127.0.0.1:8321/ 。默认英文，每页提供中文切换。

## 发布到 GitHub Pages

1. 打开 **Settings → Pages → Build and deployment**，Source 选择 **GitHub Actions**。
2. 打开 **Actions → documentation → Run workflow**，选择 `main`，勾选
   **Publish reviewed documentation to GitHub Pages**。
3. 运行工作流；`publish` 成功后会显示网站地址。
4. 如果环境规则阻止部署，在 `github-pages` 环境中允许 `main` 分支。

普通 push 和 pull request 只构建、检查并保存 `documentation-preview` 预览产物。
勾选发布参数并手动运行才会发布，部署内容仅为生成的 `docs/build/html/`。

## 后续同步

从选定的源码版本同步公开文档和素材，同时更新 README 中的源码提交和
`docs/conf.py` 的 `SOURCE_REF`。代码链接应使用源码仓库的提交，不能使用本文档仓库的提交。
代码、配置和模型文件仍链接到源码仓库；动作库说明变化时也同步两份 README。
发布前运行构建和链接检查。内部检查报告与交付记录不放入本文档仓库。

## 协议

Archon 文档采用 [Apache-2.0](LICENSE)，来源声明见 [NOTICE](NOTICE) 和
[素材说明](docs/_static/ASSET_CREDITS.txt)。模型、资产和 SDK 适用源码仓库及各自交付物中的许可。
