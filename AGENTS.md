# AGENTS.md — Puffport（泡泡港回收队）

本项目是独立 Godot 4.7.2 Android 游戏，根目录即工程。全局工作区规则仍适用；本文件优先。

## 1. 定位与边界

- 2.5D 斜俯视 low-poly、面向 8–12 岁、原创科幻枪械、搜集返航。
- 不实现微信壳；未来移植只能新增平台层/导出壳，不改玩法层。
- 不引入联网、账号、广告、内购、抽卡、陌生人社交。
- 不搬运任何旧项目或第三方游戏素材。所有美术、音频、字体来源记录在 `assets/LICENSE-MANIFEST.md`。
- 只借鉴《三角洲行动》《修勾逃生巨人危机》等作品的通用机制；不使用其名称、狗/巨人角色、地图、武器、UI、音频、广告或品牌暗示。

## 2. 目录

```
scenes/         主场景
scripts/core/   纯逻辑：固定步长、无 Node/UI/音频依赖、可 headless
scripts/view/   3D 表现，只读模拟状态
scripts/ui/     界面与输入 intent
scripts/audio/  BGM/SFX
scripts/platform/ 安全区与移动端能力
data/           JSON 数值、关卡、物品、武器、模块、机器人
assets/         运行时原创资产与授权清单
art_src/        Blender 源文件/生成脚本
tools/          构建、校验、截图、内容检查
tests/          headless 回归
specs/          先写 SPEC 再改代码
build/ docs/ reference/ 均为 .gdignore
```

## 3. 构建与验收

```powershell
godot --headless --path . --import
godot --headless --path . --script res://tools/verify_numbers.gd
godot --headless --path . --script res://tests/sim_headless.gd
godot --headless --path . --script res://tests/flow_headless.gd
python tools\content_check.py
powershell -ExecutionPolicy Bypass -File .\tools\build.ps1 -VersionCode 3
powershell -ExecutionPolicy Bypass -File .\tools\verify_apk.ps1 -Apk .\Puffport-v0.3.0.apk
```

- 版本号单一来源：`project.godot` 的 `application/config/version`。
- APK 命名 `Puffport-v<版本>.apk`，放项目根目录，不入 Git。
- 构建只走本地脚本，不加 GitHub Actions。
- “脚本 OK”不算验收：必须检查包名、versionCode/name、ABI、签名、证书、权限和真机截图。
- UI/枪械/关卡改动必须出截图或录屏；固定 seed 的 headless 结果必须可复现。

## 4. 发布

- 用户已明确要求本项目开源并公开到 `sctale/Puffport`。公开发布只使用已验收的本地签名 APK，提交身份：
  `git -c user.name=sctale -c user.email=18475722+sctale@users.noreply.github.com`。
- 公开前核查全部资产授权、keystore/密码/参考图未入库。
- GitHub Release 只上传根目录验收过的 APK；发布后同步 SCTale 工坊。
- 不提交：`keystore/`、`keystore.properties`、`export_presets.cfg`、APK、`.godot/`、`build/`、`reference/`、`docs/shots/` 产物。

## 5. 编码纪律

- GDScript 用 Tab 缩进，注释中文。
- 数值只在 JSON 或 `rules` 中，不散落魔法数。
- `scripts/core` 不引用 Node、Camera、UI、Audio。
- 自写 AABB 碰撞和固定 60Hz 步长；Render 层可以插值，不反向影响模拟。
- 先改 SPEC，完成一条勾一条；中断后按 SPEC 继续。
- 所有文案正向、短句、无死亡/血/军事化表达；UI 使用“返航”。

## 6. 已知坑

- PowerShell 脚本必须 UTF-8 with BOM（Windows PowerShell 5.x）。
- aapt2/apksigner 应通过 `Start-Process` 捕获输出，避免 stderr 触发 PowerShell 错误。
- adb 端口可能落在 Windows 保留区间；截图必须在设备侧写文件再 pull。
- Godot 默认字体不保证中文字形；必须显式加载随包 OFL 字体，截图检查缺字。
- 2.5D 俯视可读性优先于花哨镜头；墙体/门洞必须和碰撞数据一致，不要让纵深影响玩法平面。
