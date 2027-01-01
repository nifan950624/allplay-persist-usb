# usb-lvm-tool (standalone / persistent AllPlay)

> 仅限自有或已获明确授权的车辆用于安全研究。高风险操作，可能导致车辆异常或保修失效；风险自负。

改自 [Bruce-Ming/tesla-infoz-usb-lvm-root](https://github.com/Bruce-Ming/tesla-infoz-usb-lvm-root)（MIT）的 U 盘直插 LVM Root 工具。本仓库只保留 **standalone allplay 持久化模式**：

- 不安装 PlaidBox；payload 只有 `allplay-tesla-deploy.tar.gz`；
- agent 首次/升级把部署包装到 `/opt/games/usr/allplay-tesla`（保留旧 `phone-state`，`.deploy_sha` 校验版本）；
- 每次插入做「同开机 /tmp 状态迁移（如有）+ `mount --bind /opt/games/usr/allplay-tesla /tmp/allplay-tesla`（再 `remount,bind,exec`，因 `/opt/games/usr` 带 `noexec`） + `restart_media.sh`」；
- 状态/日志回写 U 盘（LBA 131328 / 131584），可用 `inspect` 读取。

## 用法

```bash
# 构建（AMD INFOZ 2026.26.300.12）
ALLPLAY_STANDALONE=1 ALLPLAY_DEPLOY=../build/allplay-tesla-deploy.tar.gz \
  python3 usb_lvm_tool.py build --platform amd

# 刷写镜像到 U 盘（仅允许 external 磁盘，会自动 unmount / 回读校验 / eject）
python3 usb_lvm_tool.py flash --disk /dev/disk12 --image out/plaidbox_install.img

# 插车机（P 档）等 1–2 分钟，拔下插回电脑读取结果
python3 usb_lvm_tool.py inspect --disk /dev/disk12
```

通常直接用仓库根目录的 `scripts/build-image.sh`，不必手敲上面第一条。

## 环境变量（standalone）

- `ALLPLAY_STANDALONE=1`：启用 standalone 持久化 agent，跳过 PlaidBox 资产校验；
- `ALLPLAY_DEPLOY=<tar.gz>`：allplay 部署包路径。

## 说明

- `assets/` 只放 `B_66030_v3.img.gz`（300.12 / AMD INFOZ 已验证基础 PV 镜像）；原版工具里的 PlaidBox 资产（install.sh / pb_bundle / .sig）在本仓库不使用。
- 默认（非 standalone）代码路径仍保留在 `usb_lvm_tool.py` 里，但本仓库未附带那些资产。
- 默认构建会先在仓库根 `images/` 生成 `plaidbox_install.img.gz`；`scripts/build-image.sh` 会把它另存为 `build/allplay_persist_install.img.gz`。
