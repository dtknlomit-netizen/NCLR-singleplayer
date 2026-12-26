# NCLR 单人版本切换交接

目标是同一 iOS App 内免 JIT 单人原版 26.3 和 26.4.1，保留旧存档及账号。**尚无可用 IPA，尚未通过双版本游戏验收**。禁止上传输入截图、账号、客户端 JAR、资源树、存档。

## 检查点 1 · 恢复工作区

- 已完整阅读原始附件的 README、TECHNICAL、CONVERSATION，checks/verify.py 通过 14 个文件。主工作树 /workspace/app 基于 NativeCraftLauncherRust/NCLR c753b07872e9db323bcad01a10fc680bbd037eb0 的源码快照。原包在 /workspace/NCLR。git 仅为本地基线，没有远端。
- 旧引擎 /workspace/horizon 由 scripts/prepare-horizon.sh 从 2da1c007 准备。新引擎 /workspace/merged 以 c79112827764d3f24d0cad6f8c599ddd94981b5c 为基线做三方移植，原始源码 /workspace/{old,new}，初始 52 个冲突文件，已人工处理大部分。尚需导出新补丁并验证。
- 改动 ios/main_l1.m、ios/NCLRSingleEngine.h。按 identifier 选配置，按 gameVersion 和 Vanilla 决定支持，独立单人目录、资源、原子发布、异步验证，切引擎需重启。Rust FFI 和第二引擎链接尚未配齐。
- 改动 port/hzr-device、port/hzr-export*、scripts/check-single-resources.py。已核对两版正版 JAR 与资源索引。新版提取仍有注册表、声音、命令、实体模型等问题，见 /workspace/probe.log。该日志早于部分修复。
- 通过 scripts/check-launcher-source.sh ios/main_l1.m 和 26.3 cargo check/build -p horizon-world --lib。26.4.1 iOS cargo check 在本机缺 xcrun 暂停。独立鼠标测试 7 通过、4 失败（旧测试预期 grip 区域）。未测 Xcode、真机、离线生存。
- 下一步核实 GitHub 仓库权限、补齐 FFI/构建及工作流、继续真实资源导出和两个版本的存档探针。每个关键节点追加记录。

## 检查点 2 · GitHub 和实际资源

- GitHub 连接及 gh 登录可用。连接器和 gh repo list 均返回 0 个仓库。gh repo create NCLR-singleplayer --private 被 GitHub 拒绝 CreateRepository，已向用户请求授权专用仓库。无推送、无 Actions 运行、无 IPA。
- 在 /workspace/old-export.log 确认首次 26.3 正版客户端导出并验证成功，1286 方块、35727 状态、5 个表、11755 资源、2684 世界生成文件。未含全部音效。26.4.1 的 horizon-world 正在编译，日志 /workspace/buildworld264。
- 下一步补齐 Rust 接口、第二引擎补丁和 macOS 工作流，继续修复新版导出。

### 资源导出检查点 · 首个版本
- 已运行 Linux Rust 示例 `real_jar`，用官方 26.3 JAR、索引和资源对象生成私有目录 `/workspace/jars/26.3`。导出 24,144 个文件，导入 159 个对象，核对 1,286 个注册方块及 35,727 个模型状态（含仅客户端模型），五张 NBT 表均为 5023。未在 iOS 运行。
- 26.4.1 在首次提取时因新增 IceBlock 渲染规则停止。根据 Horizon 的 VanillaFaceVisibilityOracle 加入 ice 规则及 face_occluding_ice_blocks 标签，结构旋转/镜像新增 AbstractCrystalClusterBlock，碰撞表数量改为与当前 JAR 注册表核对。正在进行第二轮探针。

## 检查点 3 · 引擎调用和路径保护

- 已修改 port/horizon-ios/src/{lib,single}.rs、ios/main_l1.m 及新版引擎 crates/horizon-ios。资源组装显式传入期望版本，启动前 Rust 校验清单，入口再比对编译期游戏、协议和 DataVersion，拒绝错误目录、重定向的 saves。新版导出 nclr264_* 防止符号冲突，触控和键盘跟随引擎。
- 两个版本的 horizon-world --lib 都在 Linux 编译成功。重新运行 scripts/check-single-resources.py --jars ../jars，确认 5023/777、5141/779，分别校验 159 个导出对象，只有新版有方解石台阶配方和冰洞。启动器源码检查通过。
- iOS Rust 类型检查尝试用本地 /workspace/rust-only.toml 跳过依赖 Apple SDK 的 native C 构建，仅用于本机诊断，不随正式构建发布。下一步导出可复现补丁、接入内嵌 framework 和 CI。

## 26.4.1 方块行为 · 排查

- 对照两份已校验 JAR 及 Horizon 的 level/data.rs，确认 26.4.1 用 BlockSoundSets 资源键取代 SoundType，BlockSetType 构造器由 14 个参数变成 13 个。液体注册从 5 项合并成 3 项，启动时必须读取 fluid_state_definitions。将按实际注册表导出，保留 26.3 格式。

## 世界探针 · 原生模块

- 两套 horizon-world 已分别编译完成。26.4.1 的 horizon-mod-* 使用 c7911282 上游代码，crates/horizon-ios 只安装原版所需的平台服务和空代码包，未接入 26.3 的 WASM 模组。
- 新增 tools/singleplayer/check-worlds.sh、world_probe.rs，用临时目录测试两套引擎的区块读写、错误 DataVersion 拒绝、落水时跌落距离算法。另有独立 terrain_data.rs 只提取官方 JAR 的地形生成输入，避免渲染和声音表影响地形层测试。此子集没有启动清单，不得当作可玩的完整资源目录。

## 世界探针 · 跨进程区块存取通过

- 已在 Linux 运行 `tools/singleplayer/check-worlds.sh /workspace/horizon /workspace/merged`，日志 `/workspace/world.log`。使用单节空气区块测试夹具，每次读写都启动独立进程。26.3 在 (4,70,9) 写入金块，26.4.1 在另一个同名世界写入钻石块。重读分别吻合，MCA 文件散列不变，两个 ChunkData 解码器均拒绝对方 DataVersion。此步骤未使用世界生成。
- 真实 horizon-world 跌落累加函数在相同的起始距离 6、向下移动 0.1、接触水条件下输出 6（26.3）与 0（26.4.1），空中对照值为 6.100000001490116 与 6.1。仅测量这一物理步骤，不能推断后续受伤值。

## 26.4.1 网络与实体模型移植

- 在 /workspace/merged 手工消解协议、游戏网络、LAN、标题界面等冲突。新版保留 Horizon 上游的 779 协议及单人游戏内置服务端逻辑，保留 iOS 触控、账号和 DNS 接口。仅旧引擎沿用 NCLR 的实验性跨版本协议。这个步骤尚未验证完整 iOS 链接。
- 根据 26.4.1 的实际模型构建逻辑，在 port/hzr-export/src/models.rs 补充 EnumMap、HashSet 和小型盔甲架专用变换。对新版客户端类的独立 Rust 解析已得到 372 层模型，未跳过任何层。后续再核对两个完整客户端的实际文件。

## 检查点 4 · 复现第二引擎

- patches/single-264.patch、scripts/prepare-single-264.sh、scripts/single-abi.py 已从干净的 c7911282 压缩包重新生成 26.4.1 源码，cargo metadata 和 31 个入口签名核对通过（含 30 个运行/输入调用）。尚未链接二进制。
- 新版开发树在 /workspace/merged。若该树继续修复，运行 bash /workspace/savepatch 刷新补丁，重新做 git apply --check。下一步接入 iOS 框架、签名与 Actions。已收到专用仓库地址 dtknlomit-netizen/NCLR-singleplayer，正在复查权限。

## 检查点 5 · 新地址权限及原生测试

- GitHub 连接器和 gh 当前登录 （非仓库所有者账号），仓库列表为空。对 dtknlomit-netizen/NCLR-singleplayer 的 gh repo view、API 和 git ls-remote 都无法读取，API 返回 404。尚无云端运行。已通知用户授权。
- /workspace/world.log 记录两版本原生 horizon-world 在独立进程写入、读回金块和钻石块及拒绝对方 DataVersion 的测试通过，此次采用空气区块夹具。/workspace/world-263.log 又验证了旧版生成区块。下一步用两个实际地形数据目录再跑。
- 上一次云环境暂停时磁盘已满。只清理自己生成的可重建临时构建缓存，保留 shared 下文件及原件。续跑未完成的 iOS 类型检查和导出。

## 新版 mob-data 碰撞表

- /workspace/probe2.log 的高度缺口为 icicle 和 big_dripleaf。已对照 Horizon 26.4.1 dynamic_support.rs 及已校验官方客户端 BigDripleafBlock 的字节码。port/hzr-export/src/mob_height.rs 新增冰柱尖端与朝向处理，shape_maps.rs 为大型垂滴叶按倾斜状态导出碰撞形状，正常及不稳为 15/16，部分倾斜为 13/16，完全倾斜为空。保留遮挡计算及未识别状态报错。待重新跑新旧完整导出。

## 检查点 6 · 双引擎编译及打包

- .github/workflows/ios-build.yml 改用 GitHub 托管 macos-latest，支持手动或 singleplayer-ci 分支触发。各自编译两套 arm64 库。ios/build.sh 调用 scripts/embed-single-264.sh 链接仅导出 nclr264_* 的内嵌框架，先签框架再签应用。scripts/verify-launcher-ipa.sh 检查框架、入口符号、动态依赖及原有深度签名。
- 试验包选用独立的 dev.zrxmaxlnx.nclr.single，避免覆盖用户原 NCLR。shell 语法检查通过，GitHub 权限仍需确认，尚未在 Apple 工具链链接。下一步跑原生数据测试、单测和 iOS 目标类型检查。

## 检查点 7 · 两版真实地形及读写通过

- 命令 bash tools/singleplayer/check-worlds.sh /workspace/horizon /workspace/merged /workspace/jars/26.3 /workspace/terrain264。结果见 tests/singleplayer/world-both.log。
- 两版用种子 1234 各生成 (0,0) 的 24 段地形，区块状态表分别含 35723、37840 项。落水测试返回 6 和 0。两个独立 MCA 各写入金块或钻石块，跨进程再读哈希相同，并拒绝对方的 DataVersion。此时新版本仅使用已验证 JAR 提取的地形子集，不能推论已完成客户端生存、渲染或 iPhone 运行。
- 工作流 YAML 已解析。下一步修复全量导出和类型检查发现的问题。

### 碰撞表单元测试

- 新增两项回归用例。Linux 用 rustc --test 独立编译运行 shape_maps.rs（19/19 通过，含四种叶片倾斜态）和 mob_height.rs（1/1 通过，含向上和向下的冰柱尖端）。git diff --check 通过。尚需核对真 JAR 完整组装。

## 检查点 8 · 原生入口保护

- tools/singleplayer/world_probe.rs 现直接编译并调用两套引擎的 crates/horizon-ios/src/single.rs。实际运行通过，见 tests/singleplayer/gate.log。验证合法路径，拒绝缺失或错误的清单字段、旧 Documents 根路径、另一版路径和符号链接 saves。
- 启动器源文件、iOS 功能开关和 3 项 WASM 候选检查通过。GitHub 仓库权限再次读取仍返回 404。下一步整理可直接提交至专用仓库的精简构建包，并收集完整导出测试。

## 检查点 9 · 独立恢复包

- 已生成 /workspace/NCLR-singleplayer.zip，内含固定上游提交的恢复脚本、源码补丁、GitHub Actions 工作流、交接记录和安装/回退说明。新增 tools/singleplayer/check-releases.sh 覆盖资源组装及错配输入保护。已核对 ZIP 文件清单，没有 JAR 或用户输入。未推送。
- GitHub 精简工程在 source 下还原 NCLR，产物从 source/dist-nclr 上传。后续如代码变化需在 /workspace/app 执行 python3 ../bundle.py 重打包。

## 检查点 10 · 运行时分发

- scripts/test-single-routing.py 实际编译主程序使用的 C 函数分发表，在三个新进程内用替身验证 26.3 → 26.4.1 → 26.3，运行、触控、菜单都随选择切换，测试通过。已加入云工作流。它不验证 UIKit 事件或真实动态链接。
- 用新编译的 real_jar 实测五组错误输入。双方向错配的 JAR、双方向错配的索引和不支持的 1.21.1 均拒绝，原目录标记文件完好。见 tests/singleplayer/mismatch.log。完整新版导出仍在运行。

## 检查点 11 · 26.4.1 完整导出第一轮

- 当前真实 JAR 依次通过模型、命令、物品、结构、行为表、创造物品和 gameplay-compact。已生成 1311 个方块、37840 状态的行为数据，识别 3 个流体注册项和新版按钮声音集。原先的冰柱和大型垂滴叶高度障碍已消除。
- 下一处失败是 mob-data 解释 Heightmap$Types 的 ldc 类常量，详情 /workspace/full264.log。未发布不完整资源。新增 scripts/test-single-profiles.py 并加入 macOS CI。已在 Linux 生成测试源码，尚未运行 Foundation 测试。

### 26.4.1 高度图枚举

- 真实导出通过碰撞高度阶段，后续在 Heightmap$Types 的编解码器初始化遇到 Class 常量。对照两版字节码，所有枚举字段已在 $VALUES 之前注册。在 port/hzr-export/src/render.rs 读取到枚举数组即停止，避免无关的编解码器逻辑。当前用独立 mob-data 示例验证。

- 独立编译 render.rs，并运行两个官方 JAR 完整的 placements 与 animations 导出。26.3 为 161 项放置及 74 项动画，26.4.1 为 163 项放置及 74 项动画。两版猪的地面放置高度图均为 MOTION_BLOCKING_NO_LEAVES，已通过枚举初始化。

- 为避免与整包构建重复占用 Cargo，取消了排队中的独立 mob 示例，已移除临时入口。上述两版 render.rs 测试直接用 rustc 运行，未依赖该示例。完整 mob-data 结果以 real_jar 日志为准。

## 检查点 12 · 资源单测及生物数据

- cargo test --manifest-path port/hzr-device/Cargo.toml --lib 共 17 项全部通过，结果见 tests/singleplayer/device.log，含替换失败保留原目录、损坏表格和发行版识别。
- port/hzr-export/src/render.rs 现在读完 Heightmap 枚举后停止解析，避免把紧随的编码器初始化当作枚举。针对两份 JAR 的独立解析已通过。重新启动完整导出。世界探针改为直接调用 Horizon 的 load_registry 和 Behaviours::load，在 26.3 已验证空气、水、岩浆。

## 检查点 13 · 私有工程恢复测试

- 在干净目录 /workspace/verify-bootstrap 实际运行精简包 restore.sh，从 GitHub 拉取公开的 NCLR 固定提交并应用补丁，启动器源检查和双端版本固定值检查通过。嵌套 diff 空行触发 Git 空白提示，不影响补丁应用。用户目标仓库重试时仍不可读，未发起远程构建。

## 检查点 14 · 26.4.1 真实客户端首次整套导出通过

- 用修复后的 port/hzr-device、hzr-export 和 hzr-export-behaviour 对官方 26.4.1 JAR、索引及 159 项资源执行 real_jar。组装 24776 个派生文件，校验通过 1311 个方块、37844 项含模型状态、5 张 NBT 表、11937 项资源、2735 个世界生成文件。未下载全量音效，见 tests/singleplayer/real-clients.log。
- 再次核实目标仓库。当前 GitHub 登录 （非仓库所有者账号），连接器列出的 dtknlomit-netizen 仓库为空，gh repo view 无法解析 NCLR-singleplayer。未启动 macOS 任务。下一步用两套完整导出做世界回读，并复测原 26.3 导出。

## 检查点 15 · 首次完整载入拦截了新版遮挡缺项

- 26.3 完整资源经原生载入、地形生成和写入成功。26.4.1 完整资源通过原生方块及流体行为读取，随后 GeneratorData::load 报 missing block occlusion shape。仅检查表头和条目数量不足以发现缺失形状。下一步定位缺项，补齐后重跑原生双版探针。此前仅地形探针通过不能代表完整载入。
- 修改 patches/single-264.patch 中 inventory_slots.rs，补回触控物品栏高亮的光标读取。git apply --check 和 31 项接口清单通过。新版 iOS Rust 类型检查还在收集其他错误。修改 port/hzr-export-behaviour/examples/behaviour_probe.rs，使用和正式导出相同的单次会话缓存，重启独立测试。

### 2026-12-20 · macOS 构建预检及 SDK 兼容性

- 修改 ios/compile-app-icon.sh、ios/NCLRDownloadCenter.swift 和 scripts/ios-swift-support.sh。iOS SDK 26 用已有 1024 像素图标编译资源目录，27 起保留 Icon Composer。只有 SDK 和设备系统均达 27.1 才使用工具栏新接口。
- .github/workflows/ios-build.yml 在两版 Rust 编译前检查 Swift 和 Objective-C 编译与符号，禁用 checkout 凭据留存。Linux 上 bash 语法、启动器源码、YAML 和 7 组模拟 SDK 参数与图标输入检查均通过。下一步需在已授权的 macOS runner 上运行实际 actool、Swift/Clang 编译和 IPA 签名验证。

### 触控设置持久化

- 修改 ios/main_l1.m。核对两版 touch/touchpad.rs 的写入行为后，将版本目录的 keymap.json、touchpad.json 和 touchpad-backgrounds 接到文稿中的共享相对链接，游戏退出后重新加载按键配置。原有同名普通文件、异常链接保持原样，冲突时停止启动并提示。
- Linux 直接提取新 C 函数以 cc -Wall -Wextra -Werror 编译，双向写入、原子替换、同名文件、误指链接、源硬链接拒绝及背景目录通过。check-launcher-source.sh、test-single-routing.py、check-ios-features.py 和 git diff --check 通过。test-single-profiles.py --emit 成功，尚未用 Foundation 运行。
- 尚未验证 iOS 容器内的链接和游戏内改动，下一步在设备上调整灵敏度并切换版本后复查。材质包和光影包的启动器导入仍在 Documents 根目录，版本目录内的游戏可能看不到，需要单独处理。

## 检查点 16 · 大型垂滴叶形状、CI 和触控

- 原生报错定位到 minecraft:big_dripleaf 的全部 32 个状态，编号 35830 至 35861。两版 JAR 中该方块形状初始化从 Guava newEnumMap 改成 Java EnumMap(Map)。已在 port/hzr-export/src/shape_static.rs 增加构造和复制逻辑，保留叶片及定向茎计算。port/hzr-export-shapes/src/session.rs 在发布前拒绝任何未解出的遮挡形状。正在重跑 real_jar 和新版 iOS Rust 检查。
- 修正精简包工作流 checkout 的参数位置。新版独立行为测试已通过 1311 个方块、37840 个原生状态、3 种流体以及木门/铁门与石按钮属性断言。下一步对旧版也复验，并增加已缓存数据缺失形状的拒绝测试。

## 检查点 17 · 双版行为导出与缓存保护

- 两版 behaviour_probe 已跑完，见 tests/singleplayer/behaviour.log。26.3 为 1286 方块、35723 状态、5 种流体，26.4.1 为 1311 方块、37840 状态、3 种流体。两版木门/铁门、按钮、树苗、流体编号及新版流体默认属性断言均通过。
- 修改 port/hzr-device/src/{lib,release}.rs 及 examples/real_jar.rs。对已缓存的遮挡形状按真实状态数量和字典界限复核，并要求嵌入的 NBT 副本一致，添加 --verify 及缺失或越界形状单测。等待单测和完整导出复验。GitHub 连接器已安装账户列表仍为空，已向用户提供官方安装入口。

## 检查点 18 · 26.4.1 iOS Rust 类型检查通过

- 修复物品栏光标后，完整 horizon-ios、客户端、渲染、世界及依赖通过 aarch64-apple-ios Rust cargo check。Linux 诊断用配置跳过 ring 和 mimalloc 两个需要 Apple 工具链的本机构建脚本，未链接，不能当成 iOS 构建通过。见 tests/singleplayer/ios-rust-264.log。
- tests/singleplayer/device.log 更新为 18 通过、0 失败。新 --verify 对旧 26.3 树验证成功，对修复前新版树明确报 Invalid occlusion for state 35830。重用早期 26.3 工作树运行准备脚本时补丁检查失败，接下来用全新目录准备旧版并检查。

## 检查点 19 · 完整资源复验与环境恢复

- 26.4.1 修复后 real_jar 全部组装、校验完成，见 tests/singleplayer/real-clients.log。环境恢复后，对两份实际资源树重新执行带遮挡字典和嵌入副本检查的 --verify，均通过。26.3 使用先前导出的资源树，需要在最终代码上再全量导出一次。
- 从空目录重新执行 scripts/prepare-horizon.sh 成功，和旧工作树仅 Cargo.lock 有差异。26.3 iOS Rust 类型检查因本机环境重启中断，末行 Checking png，未达到检查结果。尚未构建 IPA。下一步核实双版完整世界探针最终结果，整理跨环境交接文件。

## 检查点 20 · 真实资源双版原生区块回读通过

- 重新运行两份独立编译的 horizon-world 探针。tests/singleplayer/world-full.log 为最终结果。两个目录均是完整的 horizon-resources.json 导出，载入原生注册表、Behaviours 及地形生成数据成功，已解决检查点 15 的 32 个遮挡形状缺口。均以种子 1234 生成坐标 (0,0) 的 24 段地形。
- 26.3 写金块，26.4.1 写钻石块。新进程回读各自标记及文件 SHA-256 一致，互读均拒绝异常 DataVersion。入水累计落距分别为 6 和 0。仅新版有冰晶与冰洞。此测试覆盖区块、MCA、落距和加载器，未覆盖完整生存世界、玩家状态、level.dat、实际启动器界面或 iPhone。
- 接下来按用户要求转交。保留未完成的 26.3 全量重新导出及 iOS 类型检查、4 项旧指针测试失败、macOS 双库链接和设备验收，不把这些记作已通过。

## 检查点 21 · 发给下一位 AI 的交接包

- 已整理 NCLR-AI-Handoff.zip。根目录 README.md 是接手入口，PROMPT.txt 是用户可复制的任务描述。context 保留开发前的三份文字材料，evidence 提供实际测试日志，code 为改动文件快照及许可证，build 提供可恢复的补丁、脚本与 macOS 工作流。未包含个人输入、游戏文件、构建缓存或签名材料。
- 在固定 NCLR 提交的临时 Git 索引中应用交接版补丁，全量比对 60 个改动文件。第二引擎补丁在干净基线上通过 git apply --check。压缩包自检、文件 SHA-256 与快照一致性检查均通过。交接包保留目标私有仓库地址，隐藏旧环境的登录名。
- 继续时先用 bash build/restore.sh，在 build/source 工作。先做 26.3 新代码全量导出和双版回归，复核旧指针测试与 26.3 iOS 类型检查，再做已授权 macOS 构建及 iPhone 验收。暂无可安装 IPA。新环境不需要原 /workspace 或原截图。

## 检查点 22 · 新环境恢复与双引擎准备（2026-12-21）

- 新环境解包交接 ZIP，SHA256SUMS 全部校验通过。运行 bash build/restore.sh 成功恢复 build/source，启动器源码检查通过、iOS 与 Rust 版本固定值一致。未改动源码。
- 安装 Rust 1.100.1（stable）及 aarch64-apple-ios target。HORIZON_DIR=.local/horizon 运行 prepare-horizon.sh 成功（2da1c007）；HORIZON_264_DIR=.local/horizon-264 运行 prepare-single-264.sh 成功（c7911282）。两套引擎均为全新目录。
- GitHub 已连接 dtknlomit-netizen 账号并授权仓库 dtknlomit-netizen/NCLR-singleplayer，验证可访问，仓库当前为空。尚未推送，未消耗 Actions 额度。
- 下一步：全新 .local/inputs 下载两版官方客户端并重导出（重点 26.3 最新代码全量导出），复跑 check-releases 与 check-worlds；补 26.3 iOS Rust 类型检查；排查 4 项旧指针测试。

## 检查点 23 · 双版全量重导出通过（2026-12-21）

- 全新 .local/inputs 运行 check-single-resources.py --download：两版官方客户端下载校验通过，26.3 world=5023/protocol=777、26.4.1 world=5141/protocol=779，各核对 159 个导出对象。
- 运行 tools/singleplayer/check-releases.sh 通过（退出码 0）：hzr-device 单测 18/18；26.3 用最新代码全量重导出 Assembled derived_files=24144、Verified blocks=1286/states=35727/tables=5/assets=11755/worldgen=2684；26.4.1 derived_files=24776、blocks=1311/states=37844/assets=11937/worldgen=2735。双向错配 JAR/索引均被拒绝且原目录标记完好（日志中的 Error 行即预期拒绝）。
- 上游 NCLR 今日发布 V2.0.5（提交 7358c0e，引擎 Horizon 2da1c007 与本工程 26.3 引擎一致）。本工程补丁基于 c753b078，待本地回归完成后评估迁移到 V2.0.5 基线的冲突。
- 下一步：check-worlds 双版原生区块回读；26.3 iOS Rust 类型检查；4 项旧指针测试排查。

## 检查点 24 · 双版世界回读复跑通过（2026-12-21）

- check-worlds 首次因 /tmp 512MB tmpfs 写满失败，改 TMPDIR 后通过。两版 gate 检查、种子 1234 地形、金块/钻石块跨进程回读哈希与检查点 20 一致，互读拒绝对方 DataVersion，落水落距 6 与 0。仍未覆盖完整生存、玩家状态、level.dat、启动器界面与 iPhone。

## 检查点 25 · 指针测试修复与 26.3 iOS Rust 检查（2026-12-21）

- 4 项旧指针测试根因：补丁 0034 有意移除 grip 拖动条但测试未更新。替换为无 grip 测试，新增 patches/nclr-pointer-no-grip-tests.patch 接入双引擎准备脚本，两引擎 9/9 通过。
- 26.3 iOS Rust 类型检查补齐（Linux 诊断配置跳过 ring/libmimalloc-sys/wasmtime 原生构建），Finished 通过；仅类型检查，不等于 Xcode 构建。

## 检查点 26 · 迁移 V2.0.5 决策（2026-12-21）

- Yan 选择先迁移上游 V2.0.5（7358c0e）再构建 IPA，并转达 ChatGPT 建议：备份已测双引擎与补丁、独立分支可回退、保留新版修复、完整移植双引擎单人功能、修复指针测试/Cargo.lock/重复准备引擎/补丁兼容、可扩展版本架构、迁移后全量回归、最后 macOS 构建。禁止丢失成果与静默回退旧引擎。
- 当前补丁已备份为 build/NCLR-singleplayer.patch（基于 c753b078，61 文件）；旧基线 source 保留不动，迁移在独立目录 .local/upstream/v205 进行。
- 补丁套 V2.0.5 初检：仅 3 文件冲突（.github/workflows/ios-build.yml、ios/main_l1.m、scripts/prepare-horizon.sh），其余干净。三方合并进行中。

## 检查点 27 · V2.0.5 冲突解决（2026-12-21）

- 三方合并完成，4 处冲突全部解决：workflow 保留单人版独立 bundle id dev.zrxmaxlnx.nclr.single 与实验 IPA 名；prepare-horizon.sh 保留上游 V2.0.5 新增补丁链（terrain/controls/placement/tags/recovery/compat/menu-pointer/chat/stack/switcher/budget），无 grip 测试补丁改名 NOGRIP_PATCH 并在链尾应用（可重复运行）；main_l1.m 后台通知合并上游 NCLRBeginGameBackground/前台恢复与 26.3 direct_background。
- V2.0.5 树全新 prepare-horizon 成功；指针测试 12/12（上游新增测试一并通过），grip 仍为空矩形。
- 下一步：26.4.1 引擎在新树准备、全量回归、Cargo.lock/重复准备核查、再生基于 V2.0.5 的补丁与 restore.sh 基线、推送构建。

## 检查点 28 · V2.0.5 回归与补丁再生（2026-12-21）

- V2.0.5 新增 horizon_ios_set_keyboard_overlap 入口：路由表补齐至 31 条，26.4.1 侧在 single.rs 提供接受并忽略的 stub（聊天框保持旧位置，已知降级），single-abi.py 同步校验 single.rs；prepare-single-264.sh 改为以 port/single.rs 为准复制。
- V2.0.5 树 26.4.1 引擎准备成功；check-worlds 全量回归 PASS，金块/钻石块哈希与旧基线一致，互读拒绝。
- 补丁已基于 7358c0e 再生（61 文件），restore.sh 基线更新为 V2.0.5，瘦身仓库 workflow 同步。下一步推送私有仓库 singleplayer-ci 触发 macOS 构建。

## 检查点 29 · 推送构建受阻（2026-12-21）

- 瘦身仓库 5 文件已备好（workflow/restore.sh/补丁/README/HANDOFF，约 1.1MB）。
- 首次 push-files 到空仓库 singleplayer-ci 分支返回 403 Resource not accessible by integration；仓库已被初始化空 README 提交 06b714e，singleplayer-ci 分支已存在（create_branch 返回 Reference already exists）。下一步重试 push-files 到已存在分支；若仍 403，检查 GitHub App 对该仓库的 Contents 写权限与 Actions 权限。
- IPA 尚未构建，真机未验收。

## 检查点 30 · 已推送并触发构建（2026-12-21）

- 403 根因：GitHub App 无 Workflows 权限，.github/workflows 文件无法经 API 推送。其余 4 文件 push-files 成功（5843a0d），Yan 手动在网页提交 ios-build.yml（07bec0c）到 singleplayer-ci 分支，应已触发 Actions macOS 构建。
- 下一步：确认 Actions 运行状态；成功后下载 artifact IPA 验证 bundle id/framework/符号/哈希并交付；失败则看日志修复后重推（workflow 文件改动需 Yan 手动同步）。

## 检查点 31 · 首次 Actions 构建 54 秒失败（2026-12-21 23:44 CST）

- Yan 收到 GitHub 邮件截图：07bec0c 触发的 "NCLR singleplayer iOS" 运行在 54 秒内失败，3 条 annotations，尚未进入 Rust 双引擎编译阶段。失败步骤与日志未确认，已请 Yan 展开红色步骤截图。
- 本地复核：V2.0.5 迁移树上 scripts/check-ios-features.py 与 scripts/check-launcher-source.sh 均通过；失败更可能在 macOS 专属预检（Xcode/SDK、DNS 链接、图标编译、启动器 --compile）或 restore.sh 拉取/应用补丁阶段，需日志确认，不猜测修复。
- IPA 尚未构建，真机未验收。01:50 自动检查已提前并更新背景：若 Yan 未发日志截图，届时用浏览器查 Actions 运行日志定位，能修的修好重推（workflow 改动仍需 Yan 手动同步）。

## 检查点 31 · 首次构建失败与修复（2026-12-21）

- Actions 首次运行 54 秒失败于 check-launcher-source --compile：上游 V2.0.5 NCLRDownloadCenter.swift 在 .toolbar 内用 if #available 条件内容，ToolbarContent 条件构建需 iOS 16，与 iOS 15 部署目标冲突（上游自身问题，与双引擎无关）。
- 修复：resourceBrowser 按 iOS 16 分流，modern 保留原样，legacy 提供无条件工具栏版本。补丁再生后重推触发构建。

## 检查点 32 · Yan 夜间安排（2026-12-22 00:15）

- 构建 #4（c225376）预检全过，正在编译 26.4.1 引擎。Yan 去睡了，授权：若 IPA 构建成功，开始其他 Minecraft 版本的初始工作（查 Horizon 上游各版本覆盖、候选排序、引擎表架构准备等），整理后写提示词给 ChatGPT 做较难的点（引擎/数据层）。
- 推送补丁每次需 Yan 点准许（卡上只有询问/拒绝，无始终允许）；夜间若构建失败需修复推送，等他醒来点，或攒好修复一次性推。

## 检查点 33 · 双版 IPA 产出、仓库公开、26.4.1 冻结首测（2026-12-22）

- 构建 #2–#4 依次失败于主机探针环境污染（IPHONEOS_DEPLOYMENT_TARGET/SDKROOT，f979b22/c225376 修复）与 Package 步 lipo -verify_arch 参数顺序写反（502284f 修复）；#5 成功但 artifact 路径缺 source/ 前缀只传了日志（ba699c2 网页改 workflow）；#6 成功（55m32s），IPA 127MB 含 NCLR264.framework、bundle id dev.zrxmaxlnx.nclr.single、未签名，交付 Yan 自签。
- 私有仓库 Actions 额度 1891/2000 分钟（macOS 10 倍计费），Yan 同意后仓库 dtknlomit-netizen/NCLR-singleplayer 改公开，标准 runner 免费。仓库仅补丁/脚本/文档，无密钥/存档/JAR/资源。
- 真机首测：26.3 正常；26.4.1 停 Narrator 欢迎页完全冻结，Continue 无反应，退后台回来动一帧，重启复现。生存建世界/存档/切换未测。
- 当时假说：两引擎 winit 三个 ObjC 类同名（WinitUIWindow/WinitUIView/WinitUIViewController）回调误投。修复 fd0b686 在 prepare-single-264.sh 把 26.4.1 副本改名为 NCLR264Winit*（保留 Winit 子串供启动器识别）。GPT 保留意见：失焦 WaitUntil 33ms 定时唤醒本应推帧，焦点丢失不足以解释全冻；改名无效则查定时唤醒+日志。
- Yan 要求开 sccache（mozilla-actions/sccache-action + RUSTC_WRAPPER/SCCACHE_GHA_ENABLED）；#8 YAML 缩进错，fe6775e 修复为 #9。Yan 要求每 20 分钟检查、容量取消自动重排、成功交付。

## 检查点 34 · 五池排队、改名版交付仍冻、唤醒诊断（2026-12-23 至 12-24）

- #9 反复容量取消至 50 次重跑上限（attempt #50，macOS arm64 无机器）。Yan 先选不换池开新 run（8c29ff7，#10 容量取消），后选两池并行（d8269c3，#11），再加 xcode-27 与两 Intel 共五池（f7333d5，#12：macos-latest/macos-15/xcode-27/macos-26-intel/macos-15-intel，artifact 名带池后缀，macos-15 系选 Xcode 26.3）。
- #12 attempt #1 Intel 池编 26.4.1 用 1h45m，后 sccache 服务器崩溃挂 26.3 静态库步；attempt #7 Intel 池成功（3h59m43s，2026-12-24 06:49 CST），IPA 132,937,010 字节验证交付，拆包确认改名确已进包（主程序原名、framework 内 NCLR264Winit*）。
- Yan 12-24 20:39 确认仍同症状冻结。导出 engine.log：触摸能到引擎、无 implemented in both 警告、loading 计数 0/120/240 后停、resource loader ok=false。
- 备诊断+唤醒修复：winit diag 计数日志（wakeup/cleared/focused/touch/redraw）、observer 改 CommonModes、WaitUntil 等值重挂 timer、RawWindowMetalLayer 改名 vendored 副本。推送 2e188b6 为构建 #13。

## 检查点 35 · 构建 #13/#14 唤醒版仍冻，日志推翻唤醒假说（2026-12-24 至 12-25）

- #13 attempt #2 Intel 池链接报 framework IOKit not found（环境问题，同池曾成功）；attempt #5 代码错误：诊断计数 5 处 fetch_add 未处理返回值（#![deny(unused_results)]），cd282e2 修复推送为 #14。
- #14 Intel 池成功（5h45m29s，12-25 06:57 CST），IPA 132,935,153 字节含 winit diag 字符串，交付 Yan。
- Yan 12-25 21:13 导出新 engine.log 确认老问题。关键证据：flow=Poll、wakeups/cleared 空转至 67 万/174 万、focused=+0/-0、touches 计数正常、redraws=1、loading 计数停 480、loaded=false、resource loader ok=false。结论：winit 层健康，唤醒假说排除。

## 检查点 36 · 根因定位：蜂蜜块导出漏数据，资源加载失败后冻结（2026-12-25）

- 冻结链：26.4.1 资源加载真实失败（ok=false），错误字符串被吞（startup_menu.rs 只打 is_ok）；App::about_to_wait 取 Err 后 event_loop.exit()，iOS 忽略 exit；此后每帧因 error.is_some() 提前返回（loading_screen.rs:316-322），心跳停、不再重绘。触摸被处理但永不重绘，与症状吻合。redraws=1 正常（iOS 帧 AboutToWait 直画绕 winit 队列）；focused 计数有盲区且 Game.focused 初始 true。
- 26.3 有三处 iOS 失败处理（错误日志+vanilla error UI、Packs 页展示 resource_error、iOS Err 提前 return 不走 exit），26.4.1 全缺。已回port推送 61c5ac7（构建 #15，后被取代不交付）。
- 数据根因（ChatGPT 本地复现，Yan 截图转述；其额度已用完）：26.4.1 把 SoundType 类换成 BlockSoundSet 注册表，BlockSoundSets.HONEY_BLOCK 只是 ResourceKey，volume/pitch 在 jar 的 data/minecraft/block_sound_set/honey_block.json（无该字段，codec 默认 1.0）。旧导出器只认 SoundType，蜂蜜块条目缺 volume/pitch，引擎报 missing landing float。GPT 称只修蜂蜜块一条加载步骤即通过、26.3 同表逐字节不变、旧缓存被新校验拦截，正在重导查后续失败点。
- Muse 独立实现并推送 5866428：port/hzr-export/src/block.rs 通用修复（注册扫描认 BlockSoundSets、无 SoundType 时从 block_sound_set/*.json 读 volume/pitch 缺省 1.0、extras 解析不到导出报错不静默写坏表）；port/hzr-device/src/release.rs verify_metadata 新增 landing 表校验（条数、蜂蜜块 volume/pitch 合法 hex float、耕地 base），坏缓存启动校验失败走 prepareResources 重导，附单元测试。
- 本地验证：真实 jar 导出 26.4.1 蜂蜜块 volume/pitch=3f800000（1.0），与旧表仅此一条不同（1311 条，+39 字节）；26.3 表逐字节不变（78400 字节 identical）；hzr-device release 测试 2/2、hzr-export-shapes block 测试 4/4 通过。slim patch 24782 行/72 文件。
- 构建 #16（5866428，run 51793360644）：attempt #1 Intel 池 runner 失联基础设施失败，attempt #2 于 12-25 22:41 CST Intel 池开始编（Prepare and build vanilla 26.4.1），其余四池容量取消；20 分钟检查跟进，只交付含 5866428 的 IPA。#15 已取消/取代不交付。
- 未验证：真机欢迎页/建世界/存档/切换全未测，不声称通过；其他仍引用 SoundType 的表（gameplay 等）在 26.4.1 是否完整未查；蜂蜜修复后后续加载失败点未全查；26.4.1 模组未接线、无光影、无专用切换 UI、聊天键盘避让 stub 降级仍在。
- 下一步：#16 成功交付 Yan 测欢迎页 Continue、建生存世界、保存退出重进、切回 26.3 查世界完好；异常导出 engine.log 看 startup resource load failed 行。双版验收后按 chatgpt-plan 路线：引擎表重构、26.4 第三版试点、1.21.11 导出器试验（需 Yan 授权下载官方 jar）、26.4.1 模组接线。

## 检查点 37 · #16 真机成功；gameplay 音效真修复+加固同轮（2026-12-26）

- 构建 #16（5866428）macos-26-intel 成功（4h30m，03:11 CST），IPA 132,938,242 字节交付。Yan 12-26 14:27 报告真机成功（26.4.1 欢迎页/进游戏不再冻结）。生存存档/退出重进/双向切换完整验收仍待逐项确认，不扩大声称。
- ChatGPT 复核（review-1226）P1 证实：26.4.1 gameplay-facts sound 整列 null（37840/37840 状态、1311/1311 方块），26.3 正常；方块音效静默丢失、不冻结。
- 本轮同轮合入（未推送）：① gameplay 真修复 5 文件（hzr-bytecode interp noSound、hzr-export-shapes archive iter_files、gameplay_base/exact/final 三层 sound_types 改 Result，无 SoundType 时解析 block_sound_set/*.json 严格校验 volume/pitch/五事件、BlockSoundSets 字段与 JSON 双向核对、合成 EMPTY、捕获侧认 BlockSoundSets/noSound/hangingSignSoundSet、未知引用/默认 STONE 缺失/decorated_pot 缺 cracked 一律报错不静默 null）；② review-1226 landing 加固补丁（block.rs 严格 JSON 数值、release.rs 有限 f32/8位hex/bounce/base/ID 集合校验）；③ 新增缓存失效：hzr-device verify_tables 字节扫描 gameplay-facts.json 的 "sound":null，旧缓存树（landing 已新、gameplay 仍 null）启动校验被拒走重备。
- 验证：真实 jar 全量重导 26.4.1 derived 24776、Verified 1311/37844，audit sound_bad_state/block=0/0，蜂蜜 volume/pitch=3f800000；26.3 重导 gameplay-facts 与 landing 两表与旧导出逐字节相同（sha256 一致）；旧 26.4.1 树 verify_release 被拒、26.3 树通过。测试 hzr-device lib 19/19、hzr-export-gameplay lib 14/14、hzr-export-shapes lib 103/103。
- 已知残留：51 个 wall 变体在 26.4.1 导出 STONE 音效（既有 wallVariant copy 缺口，hardness/map_color 同错，非本轮引入）；真机音效播放与旧缓存重备未测。下一步：推送构建，Yan 测 26.4.1 方块放置/破坏声音+完整双版验收。

## 检查点 38 · A2 引擎登记表 + 上游 V2.1.3 合并评估（2026-12-26，未推送）

- Yan 14:27 确认 #16 一切正常；14:33 不等音效构建 #17（fcda1eb 在跑），按路线图 A2→A3→B 推进；追加合并 NCLR 上游最新、上传仓库非触发分支供 ChatGPT 晚间审查、先不构建。
- A2 已本地实现（v205 树，未推送）：scripts/engine-registry.json 单一登记表（engine_id/release_id/DataVersion/协议/符号前缀/framework/Horizon pin/ObjC 类前缀/能力 wasm_mods·direct_background·keyboard_overlap）；scripts/generate-engine-registry.py 从登记表+启动器 horizon_ios_* 声明生成 ios/NCLRSingleEngine.h 类型化函数指针表（31 路由入口+data_version），--check 防漂移；NCLRUses264 bool 删除，改 atomic 索引+NCLRCurrentEngine()/NCLREngineForRelease()（未知版本 NULL 拒绝）/NCLRSelectEngine()（启动后换引擎拒绝、须重启）；main_l1.m 版本列表由登记表生成、direct install/background 按能力位、DataVersion 经表查询；scripts/single-abi.py 改登记表驱动逐引擎签名+表引用校验；check-single-resources.py 与登记表核对替代硬编码版本集；release.rs Release 加 engine_id。
- A2 验证：generate --check 同步；test-single-routing.py 探针过（登记选择/非法版本 26.4 与 ../26.3 拒绝/启动后切换拒绝/双引擎 run·touch·menu 一致）；check-single-resources pins 一致；single-abi 输出 32 符号；hzr-device lib 19/19。未做 iOS 编译/真机（等合并时机与构建）。
- 上游评估：最新正式 release V2.1.3（2026-12-24，f7c2075），相对 V2.0.5 7358c0e 前进 81 提交/105 文件；主分支 2254f1e 前进 197 提交/283 文件，含 Fabric/Java 运行时大批实验代码（hzr-fabric-runtime/hzr-java-runtime 等），不建议跟主分支。V2.1.3 引擎 pin 仍 Horizon 2da1c007（26.3 不变），但 patches/nclr-engine-2da1c007.patch 与 prepare-horizon.sh、port/horizon-ios/src/lib.rs、ios/main_l1.m（+1151/-94）、NCLRDownloadCenter.swift、build.sh、workflow、verify-launcher-ipa.sh 与我们补丁重叠 8 文件；新增约 40 个引擎补丁（framegen/engine-restart/launcher-return/shader 系列等）经 prepare 链作用于 26.3 引擎，26.4.1 引擎不经此链、ABI 需复核 horizon_ios_* 入口是否新增（上游声明 34 个 extern 含非路由项）。结论：可合并但非小冲突，预计 main_l1.m 与 prepare 链人工合并+全回归+真机一轮；建议以 V2.1.3 为目标、独立分支试合并，不与 A2/音效轮混推，等 Yan/ChatGPT 决定时机。本轮未实际合并（上游克隆内容触发执行风险检查，未在其内运行 git/apply）。
- A3 入口清单（简评）：保护点应在两引擎 world_loading.rs upgrade_world/migrate_legacy 调用前（264 树约 208-209 行）与 save.rs datafix 分界（4772/4899/5116）之前；覆盖世界列表/快捷进入/导入/恢复入口；先只读 level.dat DataVersion 与登记表核对、异版整目录哈希不变证明。双引擎各一份补丁（single-264.patch 与 26.3 链），工作量 2-4 人日估算不变。
- 交付物：slim patch 已重生成（含 A2，未推送）；REVIEW-1226-NOTES.md 说明供 ChatGPT 审查。推送目标为非触发分支 review-1226，不推 singleplayer-ci、不触发构建。

## 检查点 39 · A2 审查两点修复：逐引擎 ABI + 登记表唯一配置源（2026-12-26，未推送构建分支）

- 审查结论（Yan 转述）：A2 可继续、还不能直接接入第三版。① single-abi.py 遍历引擎却只读一套新版源码目录，第三引擎会找错符号；② 资源哈希/打包脚本/测试仍硬编码双版本，登记表非完整唯一配置源。顺序：#17 真机验收 → A2 回归 → A3 存档写保护 → 独立分支第三版 26.4；上游升级暂不混入本轮。
- 修复①：single-abi.py 改 ENGINE_ID=DIR 逐引擎显式传各自源码目录、逐引擎独立校验签名/导出/表引用；未知 engine_id、缺目录（默认严格，--allow-missing 仅供单引擎 prepare/embed）、错树（26.3 树冒充 26.4.1 缺 nclr264_*）均报错；--exports ENGINE_ID 只输出该引擎符号。prepare/embed 调用点同步改传 horizon-26.4.1=<dir>。
- 修复②：engine-registry.json 补全字段：resources（version/client/index SHA-1、blocks、registry_states）、markers（calcite_slab/ice_caves）、source_dir、patch、archive_sha256、framework_bundle_id，并写明唯一配置源与上游合并注记。消费者改读登记表：check-single-resources.py（pins 与 iOS/Rust 逐项核对登记表、markers 驱动特征检查）、prepare-single-264.sh（pin/archive/patch/ObjC 前缀/dst）、embed-single-264.sh（framework/bundle id/版本/DataVersion/exports 名，NCLR_ENGINE_ID 选引擎）、ios/build.sh（循环嵌入所有登记 framework 引擎、base 资源目录）、verify-launcher-ipa.sh（逐登记引擎验嵌入/符号/链接）、test-single-routing.py 与 test-single-profiles.py（stub/断言/档案由登记表生成）。scripts/*.py|sh 与 ios/build.sh 已无 26.3/26.4.1/nclr264 硬编码（prepare 注释除外）；workflow 的 26.4.1 构建步骤名与 IPA 名仍为展示/单引擎构建编排，加第三版时随独立分支改。
- 上游注记（登记表 note + 本条）：V2.1.3 新增 7 个生命周期/键盘/启动界面接口，其中 5 个后置声明不会被 generate-engine-registry.py 自动纳入路由（生成器只扫 main_l1.m 路由声明块），合并上游时必须显式处理，否则可能调用错误引擎；暂不混入本轮。
- 验证：generate-engine-registry.py --check 同步（2 引擎/31 路由）；check-single-resources pins 一致；test-single-routing 探针过；single-abi 正例输出 32 符号、负例三项（缺目录 rc1/错树 rc1/未知 id rc2）；test-single-profiles --emit 生成断言与登记表一致（macOS 编译运行待 CI）；bash -n 四脚本过；hzr-device lib 19/19。26.3/26.4.1 行为不变（同值改来源）。未 iOS 编译/真机，等 #17 验收后 A2 回归轮。
- 交付物：slim patch 重生成、HANDOFF/REVIEW-1226-NOTES 同步，推非触发分支 review-1226 供审查，不推 singleplayer-ci、不触发构建。
