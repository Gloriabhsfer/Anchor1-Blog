# Anchor 1 Documentation

[English](README.md) · [中文](README.zh.md)

Guides for deploying Anchor 1 on Unitree G1: installation, simulation, teleoperation,
and LeRobot data collection.

**[Read the documentation](docs/index.md)**

| Task | Guide |
| --- | --- |
| Install the runtime and download models | [Installation](docs/installation.md) · [Resources](docs/resources.md) |
| Run a first simulated motion | [Quick start](docs/quickstart.md) |
| Use Pico or PNL teleoperation | [Pico](docs/pico.md) · [PNL](docs/pnl.md) |
| Record demonstrations or adapt the collection API | [Data collection](docs/data_collection.md) · [Integration](docs/integration.md) |
| Prepare hardware operation | [Hardware](docs/hardware.md) |

Deployment commands run in the [code repository](https://github.com/lzpyx/Anchor1-temp/tree/release/anchor_1_release_v0).
This repository contains the documentation website.

## Preview locally

Use Python 3.11 or newer:

```bash
python3.11 -m venv .venv-docs
.venv-docs/bin/python -m pip install -r docs/requirements.txt
.venv-docs/bin/python -m sphinx -W --keep-going -b html -d docs/build/doctrees docs docs/build/html
.venv-docs/bin/python scripts/check_docs_site.py docs/build/html
.venv-docs/bin/python -m http.server 8321 --bind 127.0.0.1 --directory docs/build/html
```

Open http://127.0.0.1:8321/.

## Publish

Set **Settings → Pages → Source** to **GitHub Actions**. In **Actions → documentation**,
choose **Run workflow**, select `main`, and check **Publish reviewed documentation to GitHub Pages**.
Pushes build and check the documentation; only a manual publish deploys the website.

## License

[Apache-2.0](LICENSE). Attribution: [NOTICE](NOTICE) and [asset credits](docs/_static/ASSET_CREDITS.txt).
