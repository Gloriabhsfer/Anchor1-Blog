# Pico 本体与策略数据采集

[English](data_collection.md) · [中文](data_collection.zh.md) · [文档首页](index.zh.md)

数据采集是可选功能。仅在需要保存 LeRobot 数据集时安装数采环境；普通遥操和离线回放不需要它。

要接入自己的数值传感器、采集循环或存储系统，先看 [API 接入指南](integration.zh.md)和 [AGENTS.md 数采规则](https://github.com/ArchonRobotics/anchor/blob/main/AGENTS.md)。指南包含可运行的 writer 回读与扩展工厂示例，以及用户需要实现的设备读取和时钟对齐边界。


Isaac/MuJoCo 离线回放的新旧模型数采请使用 [sim2sim 的 LeRobot 入口](isaac_sim2sim.zh.md#采集为-lerobot)。
它保存仿真实际状态和策略数据，使用独立的 `anchor_sim2sim_collection_v1` schema；本文的 Pico 同拍反馈合同保持不变。

`scripts/record_pico.py` 是独立、只订阅数据的采集器。它不启动控制器、不发送机器人命令，也不依赖 WebUI、相机服务、灵巧手 SDK 或外部训练仓。数据为本地 LeRobot **v2.1**；代码固定在原仓库指定的官方 commit `a445d9c9da6bea99a8972daa4fe1fdd053d711d2`，使用独立 `.venv_collect`。随包仅保留15个官方 Python 模块、完整 LICENSE 与数据卡模板，共17个上游文件，不包含策略模型或训练器。

当前示例保存机器人本体状态和同一次推理的 64维 token、decoder 输入与输出。Pico 的贡献保存在实际使用的 sparse 参考与 token 中；**不保存原始 Pico 24关节骨架，也不保存可独立重新编码的完整 H′ 轨迹**。`observation.sparse` 是组装后的模型观测，不能直接当作 `hprime.npz`；本版本仅支持数值向量，不提供相机、图像、视频或灵巧手采集功能。本文描述接口与操作方式，不表示真实 Pico、DDS/GPU 闭环或新增硬件已验收。

**反馈模式由控制器启动命令选择。** 使用 [Pico 指南](pico.zh.md)中的 `_reference_`（默认）或 `_reconstruct_` 入口；采集器保存控制器实际使用的 `error_source`，自身不切换反馈模式。离线数值回放使用 `--error-source reference` 或 `--error-source reconstructed`，再由采集器读取生成的数据。

## 安装与运行

所有命令从仓库根目录运行：

```bash
bash scripts/setup_collection.sh
./run_collection.sh scripts/record_pico.py --help
# 单独重跑依赖、官方 writer/reader 和数值回读检查。
./run_collection.sh scripts/verify_collection.py --report reports/collection_environment.json
```

部署环境仍使用 `scripts/setup.sh` 和 `run.sh`。采集环境负责数据写入，不在其中安装或运行机器人推理。数采锁面向 Linux x86_64 / CPython 3.10.19；固定依赖与官方源码来源见[数采依赖锁](https://github.com/ArchonRobotics/anchor/blob/main/requirements-collection.md)。

先按[部署说明](installation.zh.md)启动 Pico 输入、MuJoCo bridge 与生产控制器。控制器使用当前 `anchor_1_release_v0` feedback 模型和 `--publish-sparse-diagnostics`（统一启动器自动传入）；其他模型需提供匹配的诊断合同。在控制器中启动策略并启用输入 streaming 后，另开终端：

```bash
./run_collection.sh scripts/record_pico.py \
  --host 127.0.0.1 --port 5557 \
  --output data/demos/pico_take_001 \
  --task "Raise both arms, then lower them" \
  --duration 60 --episode-seconds 60
```

这是订阅端命令，不会连接机器人 DDS 或启动 Pico SDK。跨机采集时将 `--host` 指向运行控制器的主机；生产者与采集者的 monotonic 时钟不可直接跨主机相减。

| 参数 | 默认值 | 含义 |
| --- | --- | --- |
| `--output` | 必填 | 全新的本地数据集目录；已有目录不覆盖、不续写 |
| `--task` | 必填 | 每个 episode 的任务描述 |
| `--host` / `--port` | `127.0.0.1` / `5557` | 控制器 ZMQ PUB 地址 |
| `--duration` | `0` | 第一条有效记录之后的采集端实际秒数；0 表示直到 Ctrl+C/EOF |
| `--episode-seconds` | `60` | 按 50 Hz 折算的每段最大有效行数；60 对应 3000行 |
| `--startup-timeout` | `60` | 等待第一条有效推理的超时秒数 |
| `--idle-timeout` | `5` | 开始后控制数据停止到达的超时秒数 |
| `--include-hold` | 关闭 | 显式允许保存 `live_window=0` 的启动/退出 hold |
| `--replay` | 无 | 离线读取模拟器输出的 JSONL，不建立 ZMQ 连接 |
| `--extension` | 无 | 可重复的本地数值向量 `MODULE:FACTORY` 扩展，见[接入说明](integration.zh.md) |

Ctrl+C（SIGINT）或 SIGTERM 请求正常退出；正在进行的保存不会被信号打断，程序会等其完成并保存当前有效片段后退出。发生错误时尽量保存此前已验证的行，进程返回非零；已保存片段不等于整次运行通过。未收到任何有效行时也返回非零。检查 `meta/collection_report.json` 中的 `passed`、`termination`、`rejected` 和 episode 结束原因。

## 示例一：采集控制拍快照（现有脚本）

从发布包的验证 H′ 轨迹生成模拟器采集流，再用独立采集环境转为数据集。若使用自己的轨迹，按[离线回放指南](offline_replay.zh.md)准备 H′ 文件并替换输入。每次运行使用新的输出目录及 JSONL 文件：

```bash
./run.sh scripts/sim2sim.py data/offline/anchor_1_release_v0/04_squat/hprime.npz \
  --error-source reference \
  --output reports/runs/collection_source \
  --collection-stream reports/runs/collection_source/collection_stream.jsonl

./run_collection.sh scripts/record_pico.py \
  --replay reports/runs/collection_source/collection_stream.jsonl \
  --output data/demos/offline_take_001 --task "Offline Pico replay"
```

JSONL 每行是 `{"topic":"robot_config|g1_debug","data":{...}}`，包含配置和原控制拍快照。离线回放尽快处理所有行，不按录制时间实时等待；因此通常不设置 `--duration`，以 EOF 结束。`collection_report.json` 将输入标为 `offline_mujoco_replay`，不能当作实机采集证据。JSONL 中的实测量来自 MuJoCo。

官方检查器可对上一步数据集和原 JSONL 做逐拍、逐字段对照。个人数据和报告不随源码包默认分发；以下命令生成本次回执，不引用旧包的验收结论。

```bash
./run_collection.sh scripts/verify_collection.py \
  --dataset data/demos/offline_take_001 \
  --source-stream reports/runs/collection_source/collection_stream.jsonl \
  --report reports/pico_collection.json
```

## 示例二：回放录制输入并校验模型（现有脚本）

采集完整数据并通过上述检查后，可以逐行回放已保存的模型输入：

```bash
./run.sh examples/replay_lerobot.py data/demos/offline_take_001 \
  --output reports/lerobot_model_replay
```

默认使用 `policy/anchor_1_release_v0`，其他 checkpoint 用 `--model` 指定。
示例通过独立数采环境中的官方 reader 读取数据，在部署环境中运行 CPU ONNX 推理，无需混装两套依赖。
它核对模型和 contract SHA、64维 action/token、完整1319维输入、29维动作及三个反馈输出，
结果写入 `replay.json` 和 `predictions.npz`。输出目录必须不存在，校验失败返回非零。
这是复用录制本体状态的逐拍推理回放，不启动控制器，也不代表重新闭环仿真或硬件验证。
下面仅含两列的合成格式例子缺少完整 decoder 上下文，不能用于该回放。

这个 replay **同时执行两项检查**：先将录制 token 与其余录制输入送入 Decoder，再用 `[0, 0, 0] + observation.sparse` 运行 Encoder，比较重新编码的 token 与录制 token，容差为 `atol=1e-4, rtol=0`。它没有从 H′ 重新组装观测，也没有纯 token 回放开关；即使录制时选择 `reconstructed`，仍会执行 Encoder 一致性检查。由其他策略生成、不能被所存 sparse 重新编码得到的 token，不适用这个原样示例。

`record_pico.py --replay` 只是把 JSONL 转成 LeRobot；`examples/replay_lerobot.py` 才会运行模型。后者只接受完整的 `anchor_pico_collection_v1`，不直接接受另一套 `anchor_sim2sim_collection_v1` 数据。

## 两条数采与 replay 适配路线

**下面是用户或 agent 的适配建议，不是现有脚本已经实现的两种新选项。** 建议以回放需要的动作表示来选择保存内容，并保留上面完整的控制拍快照用于诊断。

| 路线 | 采集时保留的动作表示 | 回放数据流 | 反馈选择 |
| --- | --- | --- | --- |
| 输入路线：重新运行 Encoder | 标定、缩放和映射后的 H′ 目标轨迹；token 可作为对照 | H′ → 观测组装 → Encoder → token → Decoder | 按输入目标跟踪时用 `reference=1`；也可显式选择重建反馈 |
| 重建路线：复用 token | 实际送入 Decoder 的 64维 token | 录制 token → Decoder 内部重建目标 → 动作 | `reconstructed=0` |

`reference/reconstructed` 是 **Decoder 的反馈目标来源**，与“是否运行 Encoder”不是同一个开关。当前 `_reconstruct_` 遥操入口仍从 Pico/PN-Link/H′ 运行 Encoder 得到 token；仅切换入口不会自动变成纯 token 数据集或 token 播放器。

### 输入路线：采集 H′，回放时重新编码

1. **采集点放在人体标定、缩放和映射之后，模型观测组装之前。** 保留连续 H′ 目标轨迹、原始采样时间和与控制拍的对应关系。五点顺序为骨盆、左手、右手、左脚、右脚；至少保存位置（每帧 5×3，米）与归一化 WXYZ 四元数（每帧 5×4）。归档坐标定义、`global/relocate`、标定与映射配置及其身份，避免回放时再次缩放。需要完整 H′ 骨架供其他任务使用时，另存骨架与关节定义。
2. **LeRobot 的新增 H′ 列需要自行适配。** 可通过数值扩展保存五点向量，或同步保存 H′ 侧车文件；当前 `SampleContext` 不携带 H′，适配器需要从输入生产者取得同次录制的目标与时间映射。不要从 `observation.sparse` 的 324维或 `reconstructed_near` 的 180维直接改名、reshape 得到 H′。
3. **回放时重新组装四帧目标窗口和 327维 Encoder 输入。** H′ 本身不是 Encoder 的直接张量输入。使用对应版本的坐标变换、窗口采样、边界处理和 term-major 布局，生成新 token；在 `reference` 模式下，同次组装的参考块也传给 Decoder。若复现原拍，使用录制机器人状态与历史；若进行新的闭环仿真，使用新仿真的状态与动作历史。
4. **现有 H′ 播放入口可复用，但 LeRobot → H′ 转换器尚需自行实现。** 转换后的 `hprime.npz` 必须包含 `position[N,5,3]`、`quaternion[N,5,4]`（WXYZ）和 `fps=50`，且符合[离线回放](offline_replay.zh.md)的坐标约定。按 episode 导出，不跨缺失段拼接；非 50 Hz 源数据须有明确的重采样策略及记录。可替换示例一的 H′ 输入运行仿真，但这不是现有 LeRobot replay 自动完成的功能。

### 重建路线：采集 token，回放时使用重建目标

1. **采集实际 decoder 输入的 token64。** 现有 `action` 与 `action.motion_token` 已保存此值；它不是29维电机动作，也不是180维重建目标。保留对应模型与合同 SHA、控制拍、时间和 episode 信息。
2. **编写独立的 token replay 适配器，跳过重新编码。** 将录制 token 放入 Decoder 输入 `[0:64]`，将反馈来源设为 `reconstructed=0`；仍须提供正确的930维机器人状态／动作历史，并满足完整1319维输入合同。当前接口保留324维 sparse 槽；复现录制输入时保留原值，不要未经合同与模型验证就删除它或假定可任意填零。只有 token 的文件不是可直接调用 Decoder 的完整输入。
3. **区分数值复现与闭环回放。** 复现同一拍使用录制 raw930，并与同为 `reconstructed` 的录制输出比较；新的仿真或控制必须使用当前机器人状态和已执行动作更新历史。把 `reference` 录制的来源位改为0，是一次新的重建模式推理，不能再要求输出与原 `reference` 动作一致。
4. **验证独立记录结果。** 对照 token、来源位和张量布局，再比较重建目标、反馈误差和29维动作。当前 `examples/replay_lerobot.py` 的 Encoder 校验不能用于验收任意外部 token 策略；该适配器需要自己的数值检查与闭环验证。

如果后续既要训练 token 策略，又要更换 Encoder 重新编码，建议**同时保存 H′ 与 token，并保留同拍本体和诊断数据**。token 与模型绑定，不能当作跨 Encoder/Decoder 版本通用的动作表示；H′ 也需要携带标定、坐标与时间定义。


## 无设备的数值格式示例

```bash
./run_collection.sh examples/lerobot_body_example.py \
  --output data/demos/body_format_001 --frames 5
```

该目录同样必须不存在。例子只写29维本体状态与64维 token 的合成值，元数据为 `synthetic=true`，不是正式采集或策略输出。writer/reader接口和外部后训练消费约束见[数值接入说明](integration.zh.md)。

## 字段与单位

核心 schema 名为 `anchor_pico_collection_v1`。向量字段在 Parquet 中保留固定宽度，字段定义与完整生产配置保存在元数据中。

| 数据列 | 宽度 / 类型 | 含义 |
| --- | --- | --- |
| `action`、`action.motion_token` | 64 / float32 | 同一个实际 decoder 输入 token，两列内容相同；不是29维电机动作 |
| `observation.state` | 29 / float32 | 实测绝对关节角，rad，hardware/MuJoCo 顺序 |
| `observation.velocity` | 29 / float32 | 实测关节速度，rad/s，同上顺序 |
| `observation.effort` | 29 / float32 | LowState 电机估计力矩；离线 MuJoCo 为 actuator force，N·m，同上顺序 |
| `observation.motor_error` | 29 / int64 | 电机错误码，同上顺序；离线 MuJoCo 没有电机错误，填0 |
| `observation.imu_quaternion` | 4 / float32 | 浮基 IMU 姿态，WXYZ |
| `observation.imu_angular_velocity` | 3 / float32 | 浮基 IMU 局部轴角速度，rad/s |
| `observation.imu_acceleration` | 3 / float32 | 基座加速度，m/s²；物理含义和坐标系依生产来源而定，见下表 |
| `observation.torso_imu_quaternion` | 4 / float32 | 躯干 IMU 姿态，WXYZ |
| `observation.torso_imu_angular_velocity`、`observation.torso_imu_acceleration` | 各3 / float32 | 躯干角速度与加速度；加速度语义依生产来源而定 |
| `observation.sparse` | 324 / float32 | 同拍 decoder 的 term-major sparse 参考块 |
| `observation.raw_proprio` | 930 / float32 | 同拍 decoder 使用的10帧本体历史 |
| `observation.feedback_v1.decoder_input` | 1319 / float32 | 完整实际输入：token64 + sparse324 + raw930 + source1 |
| `observation.feedback_v1.reconstructed_near`、`observation.feedback_v1.selected_near` | 各180 / float32 | 同次前向的重建/选用 near 目标 |
| `observation.feedback_v1.error` | 144 / float32 | 同次前向的四末端反馈误差 |
| `action.feedback_v1.raw_action` | 29 / float32 | 本拍未裁剪网络动作，IsaacLab 顺序 |
| `action.feedback_v1.clipped_action` | 29 / float32 | 本拍裁剪至 ±20、尚未做 scale/offset 的动作，IsaacLab 顺序 |
| `action.feedback_v1.q_target` | 29 / float32 | 最终电机角度目标，包含控制器过渡处理，hardware/MuJoCo 顺序 |

`observation.feedback_v1.*` 还包含 `schema_version`、`valid`、`control_tick`、`error_source`、`inference_time_s`、`receive_age_ms`、`status`。来源位严格为 reference=1、reconstructed=0。实时流的 `inference_time_s` 是生产者 monotonic 推理完成时刻，**不是推理耗时**；离线流使用该拍虚拟仿真时间。`receive_age_ms` 只衡量采集端 `recv` 之后到校验时的处理延迟，不含网络传输和 socket 排队，不能用来证明设备同步或网络实时性。最终入库的核心行必须有效，不用零 token 或前一拍动作填补缺失数据。

关节名称、两种顺序之间的映射、默认角、action scale、PD 参数与模型/FK/config SHA 均随 `robot_config` 归档。不要按列号猜关节，也不要将旧消息的 `last_action` 当作本拍 raw action。

**必须按来源解释加速度，不能把不同生产者的数据直接混用。**  `robot_config.producer_kind` 与 `policy_state_acceleration_semantics` 一同保存，后者记录实际定义：

| `producer_kind` | 加速度与时钟语义 |
| --- | --- |
| `unitree_dds` | 真实 IMU 的 proper acceleration，在各自传感器局部轴表达，包含重力影响 |
| `mujoco_dds_bridge` | 现有实时 MuJoCo DDS bridge 的基座字段是世界系 `qacc`，不含重力项；躯干加速度默认0。本轮不修改该 bridge，0不能解释为真实静止 IMU 测量 |
| `isaacsim_dds_bridge` | PhysX 的 pelvis/torso link 原点世界线速度按5 ms差分，经 `Rᵀ(a−g)` 得到各自局部 proper acceleration。力矩字段是上个物理子步的 PD 指令；硬件故障不模拟。采集时间是控制器主机时钟，实际物理推进速率另看 Isaac runtime 回执 |
| `offline_mujoco` | 基座使用 `Rᵀ × (qacc_world − gravity_world)`，躯干使用模型命名的 `imu_acc` 传感器；两者为各自局部轴的 proper acceleration。使用虚拟仿真时钟，Unix时间0表示不存在真实 Unix 采样时刻 |

训练时应按来源分组或显式转换到统一定义，并保留转换记录。仅字段名相同或单位同为 m/s²，不代表物理量等价。

raw930 的布局如下，每个字段的10帧都由旧到新排列：

| 半开区间 | 内容 |
| --- | --- |
| `[0:30]` | BODY 角速度 |
| `[30:320]` | `q − q_default`，IsaacLab 顺序 |
| `[320:610]` | 关节速度，IsaacLab 顺序 |
| `[610:900]` | 已裁剪、尚未 scale/offset 的上一已执行策略动作 |
| `[900:930]` | BODY 单位重力方向 |

## 时间、同拍与分段

控制器通过 `policy_state_same_tick` 验证状态 index 与 `feedback_state_index` 相等，且 token64 与 decoder 输入前64维一致。采集器还检查 schema、模型/会话身份、向量宽度、有限数值、姿态范数与 producer state→publish 间隔不超过100 ms。浮基 IMU 和电机数据来自同一 LowState 快照；躯干 IMU 是该控制拍读取的另一 DDS 快照，不能宣称所有传感器硬件同时采样。

以下字段均位于 `observation.collection.*`，为宽度1的 int64：

- `state_index`、`live_window`。
- `state_time_unix_ns`、`state_time_monotonic_ns`：生产者记录状态的时刻。
- `publish_time_unix_ns`、`publish_time_monotonic_ns`：生产者序列化本次发布的时刻。
- `receive_time_unix_ns`、`receive_time_monotonic_ns`：采集端收到消息的时刻。

实时流的 `policy_state_clock_id` 记录生产者 boot/time namespace 身份；离线流标记虚拟仿真时钟。monotonic 只在同一时钟域内比较，不能把离线虚拟时间减去采集端主机时间；真实 Unix 时钟可能受校时影响，离线生产者 Unix时间0表示无该时钟。LeRobot 默认 `timestamp` 为该 episode 的 `frame_index/50`，用于固定频率训练索引；原始时刻由上面独立列保留。不要把标称时间轴当作无抖动的传感器时间。

采集器不开启 ZMQ CONFLATE，逐消息消费；PUB/SUB 仍可能丢包，不保证无损。重复/乱序/无效快照结束当前片段。控制 tick 不连续，或相邻生产者状态时间间隔不在 `(0,40 ms]` 内，也会另起片段。默认剔除 hold；`--include-hold` 保留时必须按 `live_window` 区分。程序不插值、不重复旧行凑足50 Hz。

生产配置约每2秒重播。启动阶段可能只有 `robot_config`，还没有合法控制数据；应先启动策略和输入 streaming。配置或部署 session 改变时停止并要求新数据集，不将不同模型或会话混写。

## 文件与检查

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

LeRobot 还写入 `index`、`episode_index`、`frame_index`、`timestamp` 和 `task_index`。`meta/data_collection.json` 保存本采集 schema、生产配置、单位与扩展元数据；`collection_events.jsonl` 记录分段事件。数据仅保存在指定本地目录，不自动上传。

用同一环境的官方 reader 检查已保存数据集：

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

`run_collection.sh` 固定使用随包提供的官方 dataset 源码及 Hugging Face 离线模式。writer 只接收有限的固定宽度数值向量。官方 API 会硬导入媒体辅助库，因此依赖锁中仍有 PyAV、Pillow 和 torchvision；这不开放图像或视频采集。

遇到“无同拍快照”，确认 controller 来自当前 release 并启用了 `--publish-sparse-diagnostics`。一直没有行时检查策略、streaming 和 Pico 输入是否真的启用；hold 默认不入库。出现大量短 episode 时查看拒绝原因和 tick/clock gap，排查网络或采集端负载；不要通过补零或重复行掩盖间断。
