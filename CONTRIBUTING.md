# 参与 Puffport

这是一个面向 8–12 岁孩子的原创 Android 横版小游戏。欢迎提交 Issue、玩法建议、代码或原创资产。

## 提交前

1. 先写或更新 `specs/` 中的 SPEC，把目标、范围和验收写清楚。
2. 运行 README 里的全部门禁：`VERIFY_OK`、`SIM_OK`、`WEAPONS_OK`、`SYSTEMS_OK`、`FLOW_OK`、`CONTENT_OK`、`SHOT_OK`、`ART_OK`。
3. UI、枪械或关卡改动的 PR 必须附截图或录屏。
4. 不在游戏里加网络请求、广告、内购、抽卡、排行榜、陌生人社交或真实枪械品牌。
5. 新资产必须有清晰可再分发的许可证，并登记到 `assets/LICENSE-MANIFEST.md`。没有授权的素材不能合并。

## 风格与代码

- GDScript 使用 Tab 缩进，注释用中文。
- `scripts/core` 不依赖 Node、Camera、UI、Audio；玩法以固定 60Hz 模拟和固定随机种子为真值。
- 数值放 `data/*.json`，不要写死在表现层。
- 任务/数值/状态用短句正向表达；玩家失败时保留豆豆物资，不使用死亡、血浆或惊吓效果。
- 仅本地 Git 工作流；合并前必须跑门禁，不加 GitHub Actions。

## 开发调试

```powershell
godot --path . --resolution 1280x720 -- --screen=home
godot --path . --resolution 1280x720 -- --screen=combat
godot --path . --resolution 1280x720 -- --demo
```

`--shot` / `--screen` 会把对应 UI 截图写入 `docs/shots/`；`--demo` 使用可从打通关卡的自动演示。
