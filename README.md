# allplay-persist-usb

Tesla INFOZ（AMD Ryzen，2026.26.300.12 / CN）的 AllPlay 无线 CarPlay 持久化 U 盘镜像源码。

P 档插入 U 盘 → 提权拿 root → 首次把 allplay-tesla 装到 `/opt/games/usr/allplay-tesla` → bind-mount 到 `/tmp/allplay-tesla` → 启动。之后每次重启再插一次同一张 U 盘即可，只做「迁移状态 + bind-mount + 启动」，配对状态（`phone-state`）留在持久目录，不再重新解压。

> 仅限自有车辆、安全研究/个人使用。需 root 提权，存在车机异常、保修失效风险，风险自负。镜像已在实车（2026.26.300.12）验证可用：首次安装到 `/opt/games/usr/allplay-tesla`，重启后再插盘可恢复且状态保留。

## 注意

- 重启后 root 不保留，每次开机仍需插一次 U 盘（快速激活，不重装）。
- 持久目录用 `/opt/games/usr`（车机加密 NVMe 持久分区，约 4 GB）：该分区挂载带 `noexec`，agent bind-mount 到 `/tmp/allplay-tesla` 后会 `remount,bind,exec`。
- 蓝牙交接（Synergy → BlueZ）每次开机都要重做：P 档 + 车速 0、原车蓝牙未连手机/媒体、原厂蓝牙稳定、只点一次开关。
- 只适配 CN 2026.26.300.12、platform `infoz`；`B_66030` 提权在 OTA 修复后失效。
- `.img.gz` 是整盘镜像，只能 `dd` 写入，不能当普通文件复制。

## 构建

依赖 `python3`、`gzip` 和能编 allplay-tesla 的 Linux x86_64 环境；不想本地配环境就 fork 本仓库，Actions 页 Run workflow（推 `v*` tag 自动发 Release）。

```bash
QT4_INCLUDE=/path/to/qt4-headers ./scripts/build_allplay_30012.sh   # 编 allplay-tesla → build/allplay-tesla-deploy.tar.gz
./scripts/build-image.sh                                            # 组镜像 → build/allplay_persist_install.img.gz
```

本仓库不含 allplay 二进制，构建时现编。standalone 环境变量：`ALLPLAY_STANDALONE=1`（跳过 PlaidBox 资产校验，用持久化 agent）、`ALLPLAY_DEPLOY=<tar.gz>`。

## 刷写与验证

```bash
diskutil list external
diskutil unmountDisk force /dev/disk4
gzip -dc build/allplay_persist_install.img.gz | sudo dd of=/dev/rdisk4 bs=4m
sync && diskutil eject /dev/disk4
```

插盘 1–2 分钟后拔下，插回电脑：

```bash
python3 usb-lvm-tool/usb_lvm_tool.py inspect --disk /dev/disk4
```

- 首次：日志有 `persistent install/upgrade`、`ALLPLAY_USB_RESULT rc=0`。
- 重启后再插：不再出现 `persistent install`，只有 `restart_media rc=0`。
- 车机上：`grep allplay-tesla /proc/mounts`、`ls /opt/games/usr/allplay-tesla`。

## 文件

- `usb-lvm-tool/usb_lvm_tool.py`：提权/镜像工具
- `usb-lvm-tool/assets/B_66030_v3.img.gz`：300.12 / AMD INFOZ 提权基础镜像
- `scripts/`：编译与组镜像
- `.github/workflows/build.yml`：全自动构建

## 许可

胶水代码 MIT；`usb_lvm_tool.py` 与 `B_66030_v3.img.gz` 改自 Bruce-Ming（MIT）；allplay-tesla 上游为 GPL-3.0，本仓库不打包其二进制。详见 `THIRD_PARTY_NOTICES.md`。
