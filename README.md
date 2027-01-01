# allplay-persist-usb

**Tesla INFOZ（AMD Ryzen，2026.26.300.12 / CN）的「AllPlay 无线 CarPlay」持久化 U 盘镜像源码。**

把镜像写到 U 盘，P 档插入即自动完成：通过 `B_66030` LVM PV 触发拿到 root → 把 `allplay-tesla` 安装到持久目录 `/opt/games/allplay-tesla` → `bind-mount` 到 `/tmp/allplay-tesla` → 启动 `restart_media.sh`。

不需要 PlaidBox、不需要电脑在场、不需要联网。之后每次重启只要**再插一次这张 U 盘**，agent 只做「迁移状态 + bind-mount + 启动」，不再从 payload 重新解压，配对状态（`phone-state`）留在持久盘上。

> ⚠️ **仅限自有车辆、安全研究/个人使用。** 需要 root 提权，存在车机异常、保修失效的风险；镜像未在实车完整验证，刷写前保持 **P 档**，风险自负。

## 工作流程

```
U 盘整盘写入镜像（无分区表，整盘作为 LVM2 PV）
  ├─ LBA 0..20      B_66030 PV blob（LVM pvscan 解析 PV 时以 root 执行的 512B loader）
  ├─ LBA 131072     agent 脚本（16 扇区）
  ├─ LBA 131328     状态扇区（"ALLPLAY_USB_RESULT rc=..."，inspect 读取）
  ├─ LBA 131584     安装日志（最多 64 KB）
  └─ LBA 262144     离线 payload.tar.gz，含 allplay-tesla-deploy.tar.gz（300.12 profile 编译）
```

插入车机后，agent（root）执行：

1. 从 LBA 262144 取 payload，解出 `allplay-tesla-deploy.tar.gz`，算 sha256；
2. **首次安装 / 升级**：若 `/opt/games/allplay-tesla/restart_media.sh` 不存在，或 payload 的 sha256 与 `/opt/games/allplay-tesla/.deploy_sha` 不同：
   - 解压到 `/opt/games/.allplay-tesla.new/allplay-tesla`；
   - 旧目录存在时保留其 `phone-state/`，把旧目录挪走、换上新目录；
   - 写入新的 `.deploy_sha`；
3. **同一次开机内已有手动部署**（`/tmp/allplay-tesla` 存在且不是挂载点）：把 `phone-state/` 及其它状态文件 `cp -a`（不覆盖已有）迁进持久目录；
4. **每次插入**：
   ```sh
   mkdir -p /tmp/allplay-tesla
   mount --bind /opt/games/allplay-tesla /tmp/allplay-tesla   # 失败回退 mount -o bind
   chmod 755 /tmp/allplay-tesla/restart_media.sh /tmp/allplay-tesla/bin/* /tmp/allplay-tesla/inject/*
   /bin/sh /tmp/allplay-tesla/restart_media.sh
   ```
5. 把结果与最后 10 行日志写回 U 盘状态/日志扇区，插回电脑可用 `inspect` 查看。

持久目录布局：`/opt/games/allplay-tesla/{bin,inject,apps,compatibility,restart_media.sh,phone-state,rootd.log,media.log,restart_media.log,.deploy_sha}`。

## 持久化的前提

- `/opt/games` 在车机上跨重启保留（PlaidBox 把应用装在这里，一般成立）；如果实测重启后被清空，把 `usb_lvm_tool.py` 里 agent 模板的 `/opt/games` 全局换成 `/home/tesla` 重新构建即可；
- 重启后 root 不保留，所以**仍然每次开机要插一次 U 盘**（插盘只是快速重新激活，不重新解压）；
- 蓝牙栈交接（Synergy → BlueZ）每次开机都要重做，条件与 allplay 上游一致：**P 档 + 车速 0、原车蓝牙没有连着手机/媒体、qtcar 稳定后再开、只点一次开关**；配对状态保留后不用再重新配对；
- 持久化只覆盖 `/tmp/allplay-tesla` 里的数据（`phone-state`、日志、配置），`/run/allplay-tesla` 等运行时状态仍在内存里。

## 构建

依赖：`python3`、`gzip`，以及能编译 allplay-tesla 的 Linux x86_64 环境（或直接用 GitHub Actions）。

```bash
# 1) 编译 allplay-tesla (2026.26.300.12) → build/allplay-tesla-deploy.tar.gz
QT4_INCLUDE=/path/to/qt4-headers ./scripts/build_allplay_30012.sh

# 2) 组装持久化版 U 盘镜像 → build/allplay_persist_install.img.gz
./scripts/build-image.sh
```

- 不想本地配环境：fork 本仓库，Actions 页面点 **Run workflow**（推 `v*` tag 会自动发 Release）。
- 本仓库**不包含** allplay 二进制，镜像里的 payload 在构建时从上游 [XiaoMiku01/allplay-tesla](https://github.com/XiaoMiku01/allplay-tesla) 现编。

目录：

```
usb-lvm-tool/usb_lvm_tool.py         USB LVM 提权/镜像工具（改自 Bruce-Ming，加 standalone + 持久化 agent）
usb-lvm-tool/assets/B_66030_v3.img.gz   300.12 / AMD INFOZ 已验证 LVM 基础镜像
scripts/build_allplay_30012.sh       编译 allplay-tesla 并打包
scripts/build-image.sh               生成持久化版 U 盘镜像
.github/workflows/build.yml          全自动构建
```

`usb_lvm_tool.py` 的 standalone 模式环境变量：

- `ALLPLAY_STANDALONE=1`：跳过 PlaidBox 资产校验，使用持久化版 agent（`AGENT_STANDALONE`）；
- `ALLPLAY_DEPLOY=<tar.gz>`：allplay 部署包路径。

## 刷写与验证

先在电脑上确认 U 盘设备（例如 `/dev/disk4`，**整盘会被覆盖**）：

```bash
diskutil list external
diskutil unmountDisk force /dev/disk4
gzip -dc build/allplay_persist_install.img.gz | sudo dd of=/dev/rdisk4 bs=4m
sync && diskutil eject /dev/disk4
```

车机 **P 档**插入，等 1–2 分钟，拔下插回电脑读取结果：

```bash
python3 usb-lvm-tool/usb_lvm_tool.py inspect --disk /dev/disk4
```

- 首次：日志应有 `allplay: persistent install/upgrade -> /opt/games/allplay-tesla`、`restart_media rc=0`、`ALLPLAY_USB_RESULT rc=0`；
- 重启后再插：不应再出现 `persistent install`，只有 `restart_media rc=0`（快速激活）；
- 车机上可查：`grep allplay-tesla /proc/mounts`、`ls /opt/games/allplay-tesla`、`cat /opt/games/allplay-tesla/rootd.log`。

## 注意事项

- **未实车验证**：agent 逻辑、payload 与脚本已离线核对并通过 `sh -n`，但 `/opt/games` 持久性与 `phone-state` 是否包含全部配对状态尚未在车上验证；首次建议先短测。
- 只适配 **CN 2026.26.300.12、platform `infoz`**；`B_66030` 提权方式在 OTA 修复后失效。
- 蓝牙卡在「切换中」时优先查 P 档/原车蓝牙是否空闲，日志看 `rootd.log` 的 `front Bluetooth:` 行。
- 不要把 `.img.gz` 当普通文件复制进 U 盘——它是整盘镜像，只能 `dd` 写入。

## 来源与许可

- 本仓库胶水代码：MIT（Copyright (c) 2027 allplay-persist-usb contributors）。
- `usb-lvm-tool/usb_lvm_tool.py` 与 `assets/B_66030_v3.img.gz` 来自 [Bruce-Ming/tesla-infoz-usb-lvm-root](https://github.com/Bruce-Ming/tesla-infoz-usb-lvm-root)（MIT，见 `LICENSE_Bruce-Ming_MIT.txt`），已按 standalone 持久化需求修改。
- `allplay-tesla` 为 [XiaoMiku01/allplay-tesla](https://github.com/XiaoMiku01/allplay-tesla)，GPL-3.0；本仓库不打包其二进制，构建时从上游源码编译。
- 详见 `THIRD_PARTY_NOTICES.md`。
