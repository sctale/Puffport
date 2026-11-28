# 泡泡港回收队 v0.5.0

全面精修：视觉、玩法 correctness、UI、动作、音频与 Android 性能同步优化。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.5.0.apk`（42.01 MB）。
- **SHA-256**：`7f1b5e43691d1f0e85fb3efeb85126a26f41deaf4f212cccff998fda08c43198`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.5.0

## 这一版改了什么

- 物资节点高度误写为地图 y，核心被抬到约 41m；现已回到地面悬浮，并增加高度回归。
- 满包时按返回键会被暂停覆盖，导致选择流程卡死；现在返回键保留/重开满包面板。
- 巨像固定从左侧追随，向左返航时压力方向反转；改为沿移动方向后方追随。
- 榴弹现在在墙面停下并检查爆炸视线，泡泡网改为前方锥形；豆豆隔墙不再释放泡泡网。
- 敌人增加共享导航与警觉记忆，追墙不再发呆；小地图返航线改沿真实可达路线。
- 霰枪命中率改为每发 any-hit，不再超过 100%；失败页正常显示新发现 NEW。
- 新增旧漆金属、织物、玻璃共享材质语言；调整主光、补光、轮廓光、雾与色调，让奶油、薄荷、珊瑚、金色恢复既定分工。
- 小泡视觉放大到 1.18，巨像放大到 1.30；强化接触影、边缘光与港口修补/捆扎细节。
- 8 把枪增加功能剪影，并同步到 3D 武器与 UI 图标。
- 准备页改为渐进披露，当前武器拥有独立展示卡；HUD 次要说明提升到 15px。
- 线、扇、环、链 VFX 按武器区分；projectile 使用对象池，脚步音效与追逐音乐强度过渡加入。
- 静态场景重复网格合入 MultiMesh，颜色按 8 级量化复用。
- 运行预算：1,072 网格节点 / 1,753 实例 / 53,016 tris / 308 materials。
- 修复流程测试退出时的 AudioStreamWAV 泄漏，连续三次 `FLOW_OK` 无警告。
- 门禁：`VERIFY_OK 470`、`SIM_OK 20/20`、`SYSTEMS_OK 54`、`WEAPONS_OK 8`、`FLOW_OK 39`、`CONTENT_OK 34`、`SHOT_OK 15`、`ART_OK 8`。
- 15 屏固定截图重拍；15fps 录屏 90 帧与关键帧联系表已检查；两轮看图打磨记录在 `docs/polish-log.md`。
- APK：`com.sctale.puffport`，versionCode 7，versionName 0.5.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.01 MB，SHA-256 `7f1b5e43691d1f0e85fb3efeb85126a26f41deaf4f212cccff998fda08c43198`。
- Android 模拟器安装 0.5.0 后冷启动进入首页，开始回收→准备→出发走通；右拖固定摇杆核心距离 55→51 米，受击护盾反馈正常。设备截图保存在 `docs/shots/device_v0.5.0_*.png`。

## 说明

本文件由 CHANGELOG 的 0.5.0 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.5.0`。
