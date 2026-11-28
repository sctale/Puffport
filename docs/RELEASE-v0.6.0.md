# 泡泡港回收队 v0.6.0

Design Review 全面修复：正确性、动画、VFX、UI 无障碍与设计系统。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.6.0.apk`（42.06 MB）。
- **SHA-256**：`6fb78e260d304ac16b1a812555c070d6398acb42467f5d8aafe78969940a0a6c`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.6.0

## 这一版改了什么

- 6 个隐形碰撞体增加可见障碍；枪体重复构建修复；巨像阴影/探照灯贴地，跟随偏移连续过渡。
- 玻璃恢复背面剔除，减少透明壳层与返航门 overdraw。
- 玩家开火/蓄力/换弹/受击/冲刺动作完整起止；机器人增加移动起伏、攻击前摇、受击压缩和击败收缩。
- 8 枪特效完成独立起峰—峰值—收尾；云鲸增加抛物尾迹，穿云增加蓄能弧与连续电磁链。
- 高频 VFX 复用或限额，连射不再无限创建节点。
- 修复返回栈，暂停返回不再误丢进度；按钮支持键盘焦点、可访问名称、可见焦点环和明确按压状态。
- 提升对比度、字号与触控热区；选中状态不只靠颜色。
- 新增大字模式与减少动画设置并持久化；减少动画关闭震屏、脉冲、彩带与持续背景动效。
- 修复目标/追逐提示重叠，武器威力条加粗并显示数值；说明文案缩短。
- 新增 `DESIGN.md`、`SCREEN_SPEC.md`、`design.qa.yaml` 与 `data/design_tokens.json`。
- UI、材质、动效和触控尺寸统一引用 token；新增 `DESIGN_OK` 构建门禁。
- 门禁：`VERIFY_OK 498`、`SIM_OK 20/20`、`SYSTEMS_OK 103`、`WEAPONS_OK 8`、`FLOW_OK 48`、`DESIGN_OK 17`、`CONTENT_OK 37`、`SHOT_OK 15`、`ART_OK 8`。
- 15 屏最终截图、20:9 HUD、大字/减少动画模式、8 枪特效联系表、120 帧动作录屏均已检查。
- APK：`com.sctale.puffport`，versionCode 9，versionName 0.6.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.06 MB，SHA-256 `6fb78e260d304ac16b1a812555c070d6398acb42467f5d8aafe78969940a0a6c`。
- Android 模拟器安装 0.6.0 后冷启动进入首页，大字号 UI、设置入口和港口画面正常；设备截图保存在 `docs/shots/device_v0.6.0_home.png`。真实 arm64/TalkBack 未验收。

## 说明

本文件由 CHANGELOG 的 0.6.0 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.6.0`。
