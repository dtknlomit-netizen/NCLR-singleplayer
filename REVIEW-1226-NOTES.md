# 给 ChatGPT 的审查说明（2026-12-26）

状态：双版真机成功（#16 蜂蜜块修复，Yan 确认一切正常）。音效修复构建 #17（fcda1eb）在跑。本分支 review-1226 仅供审查，不触发构建；勿合并到 singleplayer-ci 前先与 Yan 确认。

本轮新增（HANDOFF 检查点 38）：
1. A2 引擎登记表：scripts/engine-registry.json + 生成器产出类型化函数指针表，删除 NCLRUses264 bool；非法版本拒绝、启动后切换须重启。本地探针/ABI/pins/单元测试过，未 iOS 编译、未真机。
2. 上游合并评估：目标建议 V2.1.3（f7c2075，81 提交/105 文件），不跟主分支（197 提交含 Fabric/Java 运行时实验）。与我们补丁重叠 8 文件，main_l1.m +1151/-94、prepare 链新增约 40 引擎补丁只作用 26.3；引擎 pin 仍 2da1c007。请复核：合并冲突量、horizon_ios_* ABI 新增入口、26.4.1 不经 prepare 链的降级清单、是否值得现在合还是等 A3/B 后。
3. A3 世界写保护入口清单见 HANDOFF 38。

请重点审查 A2 表设计（生成器/登记表字段/能力位）与上游合并时机建议。边界：不上传 JAR/资源/存档/凭据；不声称真机通过 A2。

## 追加（检查点 39，A2 审查两点修复）
1. single-abi.py 已逐引擎独立校验：ENGINE_ID=DIR 显式传各自源码目录，未知 id/缺目录/错树均报错，--exports 按引擎输出。
2. 登记表补全 resources 哈希/blocks/states、markers、source_dir、patch、archive_sha256、framework_bundle_id；check-single-resources/prepare/embed/build.sh/verify-launcher-ipa/两测试均改读登记表，脚本层无双版本硬编码（workflow 步骤名/IPA 名除外，加第三版时改）。
3. 上游 V2.1.3 新增 7 接口、5 个后置声明生成器不纳入路由，已记入登记表 note，合并时显式处理；本轮不混入。
顺序不变：#17 真机 → A2 回归 → A3 → 独立分支 26.4。
