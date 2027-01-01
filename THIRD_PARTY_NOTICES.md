# Third-party notices / 来源与致谢

This repository only contains glue code (persistent USB agent, image assembly
script and a lightly modified copy of a USB LVM root tool). It builds on the work of
these projects:

| Project | What we use | License |
|---|---|---|
| [Bruce-Ming/tesla-infoz-usb-lvm-root](https://github.com/Bruce-Ming/tesla-infoz-usb-lvm-root) | `usb-lvm-tool/usb_lvm_tool.py` (modified: standalone allplay mode + persistent agent that installs to `/opt/games/usr/allplay-tesla` and bind-mounts it at `/tmp/allplay-tesla`), `assets/B_66030_v3.img.gz` (verified LVM PV trigger for 2026.26.300.12 / AMD INFOZ) | MIT (see `LICENSE_Bruce-Ming_MIT.txt`) |
| [XiaoMiku01/allplay-tesla](https://github.com/XiaoMiku01/allplay-tesla) | The `allplay-tesla` payload is built from this project (GPL-3.0). We do **not** vendor its source or binary; it is compiled at build time from upstream. | GPL-3.0 |
| PlaidBox / TeslaRepoIndex | Not included. This image does not install PlaidBox. | AGPL-3.0 (unused here) |

Notes:

* `B_66030_v3.img.gz` is the exploit/trigger base image from the Bruce-Ming repo; the same
  base is used unmodified except for the agent and payload written by `usb_lvm_tool.py`.
* Persistence depends on `/opt/games/usr` surviving reboots on the vehicle; this has not been
  verified on a real car by this repository.
