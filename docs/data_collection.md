# Recording Pico-driven body and policy data

[English](data_collection.md) · [中文](data_collection.zh.md) · [Documentation](index.md)

Data collection is optional. Install its environment only when saving LeRobot datasets; normal teleoperation and offline replay do not require it.

To adapt your own numeric sensors, collection loop or storage, start with the
[API integration guide](integration.md) and [AGENTS.md collection rules](https://github.com/ArchonRobotics/anchor/blob/main/AGENTS.md).
They include runnable writer round-trip and extension examples, and identify the
device input and clock alignment that your adapter must implement.


For offline Isaac/MuJoCo collection with legacy or feedback models, use the
[sim2sim LeRobot interface](isaac_sim2sim.md#export-to-lerobot).
It records actual simulation state and policy data under `anchor_sim2sim_collection_v1`;
the Pico contract described below remains separate.

`scripts/record_pico.py` is a standalone subscriber. It does not start the controller or send robot commands, and requires no WebUI, camera service, hand SDK, or external training repository. Datasets are local LeRobot **v2.1**, using the original repository's pinned official commit `a445d9c9da6bea99a8972daa4fe1fdd053d711d2` in a separate `.venv_collect` environment. Only 15 official Python modules, the complete LICENSE, and the dataset-card template are bundled: 17 upstream files without policy implementations or trainers.

This release records robot proprioception and the 64D token, decoder input, and outputs from the same inference. Pico input is represented by the sparse reference and token actually used. **Neither raw Pico 24-joint skeletons nor a complete H′ trajectory for independent re-encoding are saved.** `observation.sparse` is an assembled model observation, not an interchangeable `hprime.npz` recording. This release accepts numeric vectors only and provides no camera, image, video, or dexterous-hand collection features. This document defines operation and interfaces; it does not establish live Pico, DDS/GPU closed-loop, or new hardware acceptance.

**Select feedback in the controller launch command.** Use the `_reference_` (default) or `_reconstruct_` entry in the [Pico guide](pico.md). The recorder stores the actual `error_source` used by the controller; it does not switch feedback modes. For offline numerical replay, choose `--error-source reference` or `--error-source reconstructed` when producing the stream, then let the recorder read it.

## Install and record

Run all commands from the repository root:

```bash
bash scripts/setup_collection.sh
./run_collection.sh scripts/record_pico.py --help
# Rerun dependency and official numeric writer/reader checks.
./run_collection.sh scripts/verify_collection.py --report reports/collection_environment.json
```

Deployment still uses `scripts/setup.sh` and `run.sh`. The collection environment writes datasets; it does not run robot inference. Its lock targets Linux x86_64 / CPython 3.10.19. See the [collection dependency lock](https://github.com/ArchonRobotics/anchor/blob/main/requirements-collection.md) for pinned dependencies and official source provenance.

Follow the [deployment instructions](installation.md) to start Pico input, the MuJoCo bridge, and the production controller. Use the current `anchor_1_release_v0` feedback model with `--publish-sparse-diagnostics` (passed by the managed launcher); other models need a matching diagnostic contract. After starting the policy and enabling input streaming, use another terminal:

```bash
./run_collection.sh scripts/record_pico.py \
  --host 127.0.0.1 --port 5557 \
  --output data/demos/pico_take_001 \
  --task "Raise both arms, then lower them" \
  --duration 60 --episode-seconds 60
```

This command subscribes to controller output. It does not connect to robot DDS or initialize the Pico SDK. For collection on another machine, point `--host` to the controller host. Producer and collector monotonic clocks cannot be subtracted across machines.

| Option | Default | Meaning |
| --- | --- | --- |
| `--output` | Required | A new local dataset directory; existing directories are neither overwritten nor resumed |
| `--task` | Required | Task description for every episode |
| `--host` / `--port` | `127.0.0.1` / `5557` | Controller ZMQ PUB endpoint |
| `--duration` | `0` | Collector wall seconds after the first accepted row; 0 runs until Ctrl+C/EOF |
| `--episode-seconds` | `60` | Maximum accepted rows per segment, converted at 50 Hz; 60 means 3,000 rows |
| `--startup-timeout` | `60` | Seconds allowed for the first valid inference |
| `--idle-timeout` | `5` | Timeout after controller data stops arriving once recording has begun |
| `--include-hold` | Off | Explicitly include startup/exit hold ticks with `live_window=0` |
| `--replay` | None | Read simulator JSONL offline without connecting to ZMQ |
| `--extension` | None | Repeatable local numeric-vector `MODULE:FACTORY` adapters; see [integration](integration.md) |

Ctrl+C (SIGINT) or SIGTERM requests a clean exit. These signals do not interrupt a save already in progress: it finishes, and the current valid segment is saved before exit. On error, the recorder attempts to save previously validated rows and exits nonzero. Saved episodes do not imply the entire run passed. A run with no accepted rows also exits nonzero. Inspect `passed`, `termination`, `rejected`, and episode end reasons in `meta/collection_report.json`.

## Example 1: collect policy-tick snapshots (existing script)

Generate a simulator collection stream from the included Squat (04) H′ example, then convert it using the collection environment. You can substitute another prepared H′ recording. Use new output directories and JSONL files for every run:

```bash
./run.sh scripts/sim2sim.py data/offline/anchor_1_release_v0/04_squat/hprime.npz \
  --error-source reference \
  --output reports/runs/collection_source \
  --collection-stream reports/runs/collection_source/collection_stream.jsonl

./run_collection.sh scripts/record_pico.py \
  --replay reports/runs/collection_source/collection_stream.jsonl \
  --output data/demos/offline_take_001 --task "Offline Pico replay"
```

Each JSONL row has the form `{"topic":"robot_config|g1_debug","data":{...}}`, containing configuration or an original policy-tick snapshot. Offline replay processes rows as quickly as possible rather than waiting for their original timing. Usually omit `--duration` and stop at EOF. The receipt labels this input `offline_mujoco_replay`; it is not real-hardware collection evidence. Measurements in this stream come from MuJoCo.

The official-dataset checker compares the preceding dataset with its source JSONL tick by tick and field by field. Personal data and reports are excluded from source archives by default. This command creates a receipt for the current run rather than inheriting an older package's acceptance result.

```bash
./run_collection.sh scripts/verify_collection.py \
  --dataset data/demos/offline_take_001 \
  --source-stream reports/runs/collection_source/collection_stream.jsonl \
  --report reports/pico_collection.json
```

## Example 2: replay recorded inputs and check inference (existing script)

After recording and verifying a full dataset, replay each saved model input:

```bash
./run.sh examples/replay_lerobot.py data/demos/offline_take_001 \
  --output reports/lerobot_model_replay
```

The default model is `policy/anchor_1_release_v0`; use `--model` for another checkpoint.
The official reader runs in the collection environment and CPU ONNX inference runs in
the deployment environment, without mixing dependencies. The example checks model and
contract hashes, the 64D action/token, full 1319D input, 29D action and all three feedback
outputs. It writes `replay.json` and `predictions.npz` to a new directory and exits nonzero
on failure. This reuses recorded proprioception; it does not start a controller or prove
a new closed-loop physics rollout or hardware acceptance. The two-column synthetic
example below lacks the full decoder context and cannot be used for this replay.

This replay **performs both checks**: it passes the recorded token and remaining recorded inputs to the Decoder, then runs the Encoder on `[0, 0, 0] + observation.sparse` and compares the resulting token with the recording, using `atol=1e-4, rtol=0`. It does not rebuild observations from H′ and has no token-only replay switch. The Encoder check also runs for recordings made with `reconstructed` feedback. Tokens produced by another policy that cannot be reproduced from the saved sparse block are outside this example's supported workflow.

`record_pico.py --replay` only converts JSONL into LeRobot; `examples/replay_lerobot.py` runs the models. The latter requires the full `anchor_pico_collection_v1` schema and does not directly accept `anchor_sim2sim_collection_v1` datasets.

## Two collection and replay integration routes

**These are recommendations for users or agents implementing adapters, not two new options already implemented by the scripts.** Choose the recorded motion representation according to the replay you need, and retain the full policy-tick snapshots above for diagnostics.

| Route | Motion representation to record | Replay flow | Feedback selection |
| --- | --- | --- | --- |
| Input route: run the Encoder again | Calibrated, scaled and mapped H′ target trajectories; optionally tokens for comparison | H′ → observation assembly → Encoder → token → Decoder | `reference=1` to track input targets; reconstructed feedback can also be selected explicitly |
| Reconstruction route: reuse tokens | The actual 64D token supplied to the Decoder | Recorded token → target reconstruction inside Decoder → action | `reconstructed=0` |

`reference/reconstructed` selects the **Decoder's feedback targets**, independently of whether the Encoder runs. The existing `_reconstruct_` teleoperation entry still encodes Pico/PN-Link/H′ input into tokens. Changing that entry alone does not create a token-only dataset or player.

### Input route: record H′ and re-encode during replay

1. **Capture after human calibration, scaling and mapping, before model observation assembly.** Keep a continuous H′ target track, original sample times and their mapping to policy ticks. The five-point order is pelvis, left hand, right hand, left foot, right foot. At minimum, save positions (5×3 per frame, metres) and normalized WXYZ quaternions (5×4 per frame). Archive coordinate definitions, `global/relocate`, calibration and mapping configuration and their identities; do not scale prepared H′ again. If other tasks need the full H′ skeleton, save it separately with joint definitions.
2. **Adding H′ columns to LeRobot requires an adapter.** Use numeric extensions for five-point vectors, or a synchronized H′ sidecar. The current `SampleContext` does not contain H′: obtain targets and time mappings from the input producer for the same recording. Neither the 324D `observation.sparse` nor the 180D `reconstructed_near` can simply be renamed or reshaped into H′.
3. **Rebuild the four-frame target window and 327D Encoder input during replay.** H′ is not the Encoder's direct tensor input. Use the matching coordinate transforms, window sampling, boundary handling and term-major layout to produce new tokens. With `reference` feedback, pass the reference block from the same assembly to the Decoder. Use recorded robot state/history to reproduce a recorded tick, or fresh simulator state/action history for a new closed-loop rollout.
4. **Reuse the existing H′ player after implementing a LeRobot → H′ converter.** Its `hprime.npz` output must contain `position[N,5,3]`, `quaternion[N,5,4]` (WXYZ) and `fps=50`, following the [offline playback](offline_replay.md) coordinate conventions. Export per episode without joining across gaps. Non-50 Hz sources need an explicit, recorded resampling policy. The exported H′ can replace Example 1's simulation input; the current LeRobot replay does not perform this conversion automatically.

### Reconstruction route: record tokens and replay reconstructed targets

1. **Record the actual decoder-input token64.** Existing `action` and `action.motion_token` already contain it. This is neither the 29D motor action nor the 180D reconstructed targets. Retain model and contract hashes, policy ticks, timestamps and episode boundaries.
2. **Implement a separate token replay adapter that skips re-encoding.** Insert recorded tokens into Decoder input `[0:64]` and select `reconstructed=0`. Supply the correct 930D robot state/action history and satisfy the complete 1319D input contract. The interface still contains a 324D sparse slot: retain its recorded values when reproducing recorded inputs. Do not remove it or assume arbitrary zeros are valid without checking the contract and model. A token-only file is not a complete Decoder input.
3. **Separate numerical reproduction from closed-loop replay.** Reproducing a tick uses recorded raw930 and compares against outputs recorded with the same `reconstructed` source. A new simulation or controller must update history from current robot state and executed actions. Changing a `reference` recording's source bit to 0 is a new reconstructed-feedback inference; its outputs need not equal the original `reference` actions.
4. **Validate the adapter separately.** Check tokens, source bits and tensor layout, then reconstructed targets, feedback errors and 29D actions. The Encoder check in the current `examples/replay_lerobot.py` cannot validate arbitrary externally generated tokens. A custom token adapter needs its own numerical checks and closed-loop validation.

If you need both token-policy training and future re-encoding with another Encoder, **save H′ and tokens together with same-tick proprioception and diagnostics**. Tokens are tied to the model, not a universal motion representation across Encoder/Decoder versions. H′ also needs calibration, coordinate and timing metadata.


## Numeric format example without devices

```bash
./run_collection.sh examples/lerobot_body_example.py \
  --output data/demos/body_format_001 --frames 5
```

This directory must also be new. The example writes synthetic 29D body state and 64D token values with `synthetic=true` metadata. These are not recorded measurements or policy output. See [numeric integration](integration.md) for writer/reader APIs and external post-training data constraints.

## Fields and units

The core schema is `anchor_pico_collection_v1`. Parquet columns retain fixed vector widths. Feature definitions and complete producer configuration are stored in metadata.

| Column | Width / dtype | Meaning |
| --- | --- | --- |
| `action`, `action.motion_token` | 64 / float32 | Identical copies of the actual decoder input token; not the 29D motor action |
| `observation.state` | 29 / float32 | Measured absolute joint angles, rad, hardware/MuJoCo order |
| `observation.velocity` | 29 / float32 | Measured joint velocity, rad/s, same order |
| `observation.effort` | 29 / float32 | LowState estimated motor torque; offline MuJoCo actuator force, N·m, same order |
| `observation.motor_error` | 29 / int64 | Motor error codes, same order; offline MuJoCo has no motor errors and writes zero |
| `observation.imu_quaternion` | 4 / float32 | Floating-base IMU orientation, WXYZ |
| `observation.imu_angular_velocity` | 3 / float32 | Floating-base IMU local-axis angular velocity, rad/s |
| `observation.imu_acceleration` | 3 / float32 | Base acceleration, m/s²; its physical meaning and frame depend on the producer, as detailed below |
| `observation.torso_imu_quaternion` | 4 / float32 | Torso IMU orientation, WXYZ |
| `observation.torso_imu_angular_velocity`, `observation.torso_imu_acceleration` | 3 each / float32 | Torso angular velocity and acceleration; acceleration semantics depend on the producer |
| `observation.sparse` | 324 / float32 | The same tick's term-major sparse reference block |
| `observation.raw_proprio` | 930 / float32 | The ten-frame proprioceptive history actually passed to the decoder |
| `observation.feedback_v1.decoder_input` | 1319 / float32 | Full actual input: token64 + sparse324 + raw930 + source1 |
| `observation.feedback_v1.reconstructed_near`, `observation.feedback_v1.selected_near` | 180 each / float32 | Reconstructed and selected near targets from the same forward pass |
| `observation.feedback_v1.error` | 144 / float32 | Four-end-effector feedback errors from that forward pass |
| `action.feedback_v1.raw_action` | 29 / float32 | Current raw network action, IsaacLab order |
| `action.feedback_v1.clipped_action` | 29 / float32 | Current action clamped to ±20 before scale/offset, IsaacLab order |
| `action.feedback_v1.q_target` | 29 / float32 | Final motor angle targets, including controller transitions, hardware/MuJoCo order |

`observation.feedback_v1.*` also includes `schema_version`, `valid`, `control_tick`, `error_source`, `inference_time_s`, `receive_age_ms`, and `status`. The source bit is strictly reference=1 or reconstructed=0. For live streams, `inference_time_s` is the producer's monotonic inference-completion time, **not inference duration**. Offline streams use virtual simulation time for that tick. `receive_age_ms` measures collector processing delay from `recv` to validation, excluding network transport and socket queues; it cannot establish device synchronization or network latency. Every stored core row must be valid; missing data is not replaced by zero tokens or previous actions.

The archived `robot_config` includes joint names, mappings between the two orders, default angles, action scales, PD parameters, and model/FK/config hashes. Do not infer joint identity from column number or treat the legacy `last_action` field as the current raw action.

**Interpret acceleration by producer; do not mix these sources without conversion.** The archived `robot_config.producer_kind` and `policy_state_acceleration_semantics` identify the actual definition:

| `producer_kind` | Acceleration and clock semantics |
| --- | --- |
| `unitree_dds` | Real IMU proper acceleration in each sensor's local axes, including the effect of gravity |
| `mujoco_dds_bridge` | The existing live MuJoCo DDS bridge publishes world-frame base `qacc` without a gravity term; torso acceleration defaults to zero. This release does not change that bridge. Zero is not a measured stationary IMU sample |
| `isaacsim_dds_bridge` | PhysX pelvis/torso link-origin world velocities are differenced every 5 ms, then converted to local proper acceleration with `Rᵀ(a−g)`. Torque is the previous physics substep's PD command; hardware faults are not simulated. Collection uses controller host timestamps; consult the Isaac runtime receipt for actual physics throughput |
| `offline_mujoco` | Base acceleration is `Rᵀ × (qacc_world − gravity_world)`; torso acceleration comes from the model's named `imu_acc` sensor. Both are proper accelerations in their respective local axes. This stream uses a virtual simulation clock; producer Unix time zero means that no actual Unix sampling time exists |

Group training data by source or explicitly convert to a common physical definition and record that conversion. Matching column names and m/s² units do not make the quantities equivalent.

The raw930 layout contains ten frames per term, ordered oldest to newest:

| Half-open range | Content |
| --- | --- |
| `[0:30]` | BODY angular velocity |
| `[30:320]` | `q − q_default`, IsaacLab order |
| `[320:610]` | Joint velocity, IsaacLab order |
| `[610:900]` | Previously executed policy actions, clipped but not scaled or offset |
| `[900:930]` | BODY unit gravity direction |

## Timing, same-tick checks, and segmentation

The controller's `policy_state_same_tick` verifies that the state index matches `feedback_state_index` and that token64 matches the decoder input's first 64 values. The recorder additionally checks schema, model/session identity, vector widths, finite values, quaternion norms, and a producer state-to-publication interval no greater than 100 ms. Base IMU and motor data come from one LowState snapshot. The torso IMU is a separate DDS snapshot read on that policy tick; this does not establish simultaneous hardware sampling across sensors.

These scalar int64 fields have width 1 under `observation.collection.*`:

- `state_index`, `live_window`.
- `state_time_unix_ns`, `state_time_monotonic_ns`: producer state-recording time.
- `publish_time_unix_ns`, `publish_time_monotonic_ns`: producer serialization time for this publication.
- `receive_time_unix_ns`, `receive_time_monotonic_ns`: collector receipt time.

For live streams, `policy_state_clock_id` identifies the producer's boot/time namespace; offline streams identify their virtual simulation clock. Compare monotonic timestamps only within the same domain. Do not subtract virtual simulation time from collector-host time. Real Unix time can change through clock correction; offline producer Unix time zero denotes an absent clock. LeRobot's default `timestamp` is `frame_index/50` within an episode, serving a fixed-frequency training index. The separate columns above preserve original timing. Do not interpret the nominal timeline as jitter-free sensor time.

The subscriber disables ZMQ CONFLATE and consumes individual messages. PUB/SUB can still lose packets; lossless capture is not guaranteed. Duplicate, reordered, or invalid snapshots end the current segment. A nonconsecutive control tick or adjacent producer state timestamps outside `(0,40 ms]` also starts a new segment. Holds are excluded by default. If enabled with `--include-hold`, use `live_window` to distinguish them. The recorder does not interpolate or duplicate rows to manufacture 50 Hz data.

The producer republishes configuration approximately every two seconds. During startup it may publish only `robot_config`, without valid control data; activate the policy and input streaming first. A changed configuration or deployment session stops collection and requires a new dataset, preventing different models or sessions from being mixed.

## Files and troubleshooting

```text
dataset/
  data/chunk-000/episode_000000.parquet
  meta/info.json
  meta/tasks.jsonl
  meta/episodes.jsonl
  meta/episodes_stats.jsonl
  meta/data_collection.json
  meta/collection_events.jsonl
  meta/collection_report.json
```

LeRobot also writes `index`, `episode_index`, `frame_index`, `timestamp`, and `task_index`. `meta/data_collection.json` records the collection schema, producer configuration, units, and extension metadata. `collection_events.jsonl` records segmentation events. Data remains in the specified local directory and is not uploaded automatically.

Inspect a saved dataset with the official reader in the same environment:

```bash
./run_collection.sh - <<'PY'
from pathlib import Path
from lerobot.common.datasets.lerobot_dataset import LeRobotDataset

root = Path("data/demos/offline_take_001")
dataset = LeRobotDataset("local/" + root.name, root=root,
                        download_videos=False, video_backend="pyav")
row = dataset[0]
assert row["action"].shape == (64,)
assert (row["action"] == row["observation.feedback_v1.decoder_input"][:64]).all()
print(len(dataset), dataset.num_episodes, row["observation.state"].shape)
PY
```

`run_collection.sh` selects the bundled official dataset source and offline Hugging Face mode. The writer accepts only finite numeric vectors with fixed widths. The official API unconditionally imports media helpers, so PyAV, Pillow, and torchvision remain locked dependencies; this does not expose image or video collection.

If the recorder reports no same-tick snapshot, use the current release controller with `--publish-sparse-diagnostics`. If no rows arrive, check policy activation, input streaming, and Pico input; hold ticks are excluded by default. For many short episodes, inspect rejection reasons and tick/clock gaps, then check the network or collector load. Do not hide discontinuities with zeros or repeated rows.
