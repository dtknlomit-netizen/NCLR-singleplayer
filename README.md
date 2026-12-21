# NCLR 单人双引擎试验版

此包是基于 NCLR V2.0.5（7358c0e） 的可构建源码补丁，包含 26.3 与 26.4.1 两套原生 Horizon 入口和测试。进度及未通过的检查见 HANDOFF.md。没有包含 IPA、游戏文件、账号、旧存档或手机截图。

## 云构建

精简仓库根目录须同时保留隐藏目录 .github、restore.sh 和 NCLR-singleplayer.patch。GitHub Actions 中运行 NCLR singleplayer iOS，或推送至 singleplayer-ci 分支。macOS 任务消耗 Actions 配额。任务会拉取固定的上游源码、应用补丁、编译原生库、检查并上传试验 IPA。仓库无访问权限时不会启动。

## 本地复现

用 bash restore.sh 创建全新的 source 目录，再进入 source。独立执行两条准备命令。

    HORIZON_DIR="$PWD/.local/horizon" bash scripts/prepare-horizon.sh
    HORIZON_264_DIR="$PWD/.local/horizon-264" bash scripts/prepare-single-264.sh

在 Linux 或 macOS 上用 Rust 1.100.x 运行以下测试。带 --download 的步骤会从 Mojang 获取各版本的客户端及导出所需资源，请在私有目录运行。测试不下载全量音效。

    python3 scripts/check-single-resources.py --download --jars "$PWD/.local/inputs"
    bash tools/singleplayer/check-releases.sh "$PWD/.local/inputs"
    bash tools/singleplayer/check-worlds.sh "$PWD/.local/horizon" "$PWD/.local/horizon-264" "$PWD/.local/inputs/26.3" "$PWD/.local/inputs/26.4.1"

## 安装、验证与回退

只有云构建通过才会产生试验 IPA。保留原 NCLR，先备份整个 Documents 目录。用自己的有效证书和描述文件对内嵌 NCLR264.framework 及主应用一起重签，保持独立的应用标识 dev.zrxmaxlnx.nclr.single，再并排安装。新应用有独立沙盒，需要重新登录。不要把旧 saves 迁入试验版。原账号验证规则保持生效，凭据续期及第三方登录可能需要网络。

在版本页选原版 26.3，首次联网准备资源。新建生存世界、放置标记、保存退出。选择原版 26.4.1 后若出现提示，完全退出 App 再打开。两版存档位于各自的 singleplayer/版本/saves。重复建世界、保存，重启后切回确认。26.4.1 请核对冰洞或方解石台阶及 engine.log 内的 DataVersion 5141，26.3 应为 5023。下载中断可重试。1.21.1、1.20.1 和 Fabric 暂无单人引擎，保留为配置。

回退时先单独备份试验版的 singleplayer，退出试验版并打开原应用。不要让 26.3 打开 26.4.1 世界。若安装工具打算覆盖原应用，应停止安装并改用独立的标识。
