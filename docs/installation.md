# Installation

[English](installation.md) · [中文](installation.zh.md) · [Documentation](index.md)

## Get the source

```bash
git clone https://github.com/ArchonRobotics/anchor.git
cd anchor
```

Run deployment commands from the cloned code repository. The default model is `anchor_1_release_v0`.

## Prepare resources and platform dependencies

```{warning}
**G1 onboard deployment requires flashing the robot's Orin to JetPack 6.2 before preparing the runtime dependencies.**

**Follow the [NVIDIA G1 JetPack 6.2 flashing tutorial](https://nvlabs.github.io/GR00T-WholeBodyControl/references/jetpack6.html).** It covers the NVMe image and Orin module flashing steps. Back up the robot's data and confirm the target SSD before flashing, because writing the image overwrites its contents. This requirement applies to the G1 onboard Orin, not an x86 simulation PC.
```

**Prerequisites**

Before running the robot, complete the installation prerequisites referenced below:

> 1. **Completed the [Installation Guide](https://nvlabs.github.io/GR00T-WholeBodyControl/getting_started/installation_deploy.html)** — TensorRT is installed, the repo is cloned, and the C++ deployment is built.

Use the NVIDIA guide as the platform-setup reference. For Anchor, use the repository and build commands on this page and the versions in [Dependencies](dependencies.md).

```{warning} Safety Warning
Robots can be dangerous. Ensure a clear safety zone, keep a safety operator ready to trigger an emergency stop in front of the keyboard, and use this software at your own risk. The authors and contributors are not responsible for any damage, injury, or loss caused by use or misuse of this project.
```

1. Install [Policy, Planner and Assets](resources.md). The resource guide covers one-command download, SHA256 verification and offline installation.
2. Prepare the native SDK/library files listed in [Dependencies](dependencies.md) and [`config/runtime_resources.json`](https://github.com/ArchonRobotics/anchor/blob/main/config/runtime_resources.json). The three HF archives do **not** contain the complete platform toolchain. In particular, setup expects the matching CycloneDDS, Unitree SDK and XRoboToolkit binding sources/libraries.
3. Install `uv` using its [official instructions](https://docs.astral.sh/uv/getting-started/installation/) and an NVIDIA driver compatible with the target runtime. `scripts/setup.sh` creates a Python 3.10 environment.

If a required SDK is missing, resolve it before setup. Models and assets alone do not make a clean machine deployment-ready.

## Build and check

On a Debian/Ubuntu host with the resources above prepared:

```bash
sudo apt-get install build-essential cmake pkg-config libeigen3-dev libzmq3-dev   cppzmq-dev libmsgpack-dev nlohmann-json3-dev zlib1g-dev libgoogle-glog-dev
bash scripts/setup.sh
./run.sh scripts/install_tensorrt_sdk.py
bash scripts/build_cpp.sh production
./run.sh scripts/verify_environment.py --backend tensorrt --output reports/environment_trt.json
```

`./run.sh` selects this checkout's deployment interpreter; no separate environment activation is needed. The first GPU acceptance can compile engines. Keep phase messages and receipts if a check fails. A successful `nvidia-smi` is not an inference check.

## Prepare your input

The default simulation and offline replay use **MuJoCo**, included in the deployment environment. Follow [Quick start](quickstart.md) after the build; Isaac Sim and the collection environment are not required. For other inputs, prepare the corresponding resources below.

| Task | Additional preparation |
| --- | --- |
| Prepared offline replay | None beyond the deployment environment; no operator calibration |
| Planner | Planner archive and target engine acceptance; no operator calibration |
| PN-Link | [Noitom SDK](noitom_sdk.md), Axis Studio and [live calibration](pnl.md) |
| Pico | Platform-matching XRoboToolkit receiver and bindings, headset setup and [live calibration](pico.md) |

## Optional features

Install these only when you need the corresponding feature:

| Feature | When to use it | Additional preparation |
| --- | --- | --- |
| Isaac Sim | Run replay or teleoperation in the PhysX simulation backend | [Separate Isaac environment and assets](isaac_sim2sim.md) |
| Data collection | Save robot state, reference targets and policy inputs/outputs as LeRobot datasets | [Separate collection environment](data_collection.md) |

Neither is required for MuJoCo replay or normal hardware Planner/teleoperation.

Continue to [Quick start](quickstart.md). Before hardware use, complete [target validation](hardware.md) and the selected input guide. Environment installation and offline acceptance do not start a live control session.
