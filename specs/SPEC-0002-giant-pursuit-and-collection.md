# SPEC-0002 — 回收巨像追逐与回收图鉴

状态：v0.3.0 已发布到 GitHub 与 SCTale 工坊；arm64 真机待补
版本目标：0.3.0
日期：2026-11-26

## 背景与参考边界

用户希望参考最近流行的微信小游戏《修勾逃生记》（实际检索为《修勾逃生巨人危机》）。
调研后的可借鉴内核：

- 搜打撤的短局闭环：摸物资 → 拿高价值目标 → 被大块头发现 → 边逃边撤。
- 稀有物资的强反馈：不同品级有颜色、音效和“摸到大货”的记忆点。
- 结算外的小目标：带回的物资进入图鉴/收藏，形成再开一局的理由。

明确不复制：

- 不使用“修勾”、狗主角、巨人形象、原作名称、地图、UI、音效或“金色传说”原句。
- 不做广告复活、广告扩容、内购、抽卡、数值膨胀、仓库交易、联机排行榜。
- 保留小泡与豆豆、回收港世界观和 8–12 岁适龄表达；所有新美术/音频/文案原创。

## 目标

1. 拿到能量核心后，让最后一程从“走回门”变成“带着大货逃回门”。
2. 让稀有物资的拾取有可见、可听的品级反馈，但不打断操作。
3. 把成功带回/豆豆保住的物资沉淀到图鉴，给重复游玩一个轻量理由。

## 范围

### A. 回收巨像追逐

- [x] 新 tuning：`pursuit_seconds=40`、`pursuit_stomp_interval=4.5`。
- [x] 首次拿到核心时（含背包替换、交给豆豆、磁力钩拾取）唤醒“回收巨像”，只触发一次。
- [x] 追逐期 HUD 在核心胶囊下方显示：巨像警告、剩余秒数、进度条；最后 8 秒脉冲强调。
- [x] 追逐计时结束则本局失败，`finish_reason="pursuit"`；沿用现有失败保留规则（豆豆物资优先）。
- [x] 追逐期间每 4.5 秒发出一次 `giant_stomp` 事件，只做镜头震动和地面尘环，不额外扣护盾。
- [x] 新增原创 3D“回收巨像”：大型悬浮回收吊舱，带大眼探照灯、钳爪、警示灯和尾部推进器；在玩家后方 `x-4.6`、`z=-5.2` 漂浮跟随，不参与碰撞。
- [x] 巨像在核心被拿前隐藏；追逐开始时出现，成功/失败后停止更新。
- [x] 音频复用现有原创音频，用 gate/explosion/pop 组合出警报与脚步感，不新增外部素材。
- [x] 失败结算文案区分 `pursuit`：巨像把玩家“请回港口”，不出现死亡/伤害演出。

### B. 稀有度与拾取反馈

- [x] 10 件物资增加 `rarity`（common/rare/epic/legend）、`rarity_name`、`rarity_color`；核心=传说，旧收音机=史诗，太阳能板/小风扇/磁铁鱼=稀有，其余普通。
- [x] `pickup` / `partner_item` 事件携带稀有度；HUD 提示按品级换色：
  - 普通：拾取「…」；稀有：稀有回收「…」；史诗：史诗回收「…」；传说：港传说「…」。
- [x] `world` 在拾取点生成彩色星屑；稀有及以上追加漂浮 3D 标签（品级 + 名称），传说追加更大的金色光环；不弹窗、不暂停。
- [x] 音频导演按品级叠加 pickup/pop/repair 的不同音高组合，形成“摸到好东西”的反馈。
- [x] 背包满的选择面板、结算清单显示品级标签/边框颜色。

### C. 回收图鉴

- [x] 存档 schema 升到 2，新增 `collection: {item_id: count}`；旧 schema 1 存档可迁移，不丢最佳成绩/配装。
- [x] 结算时把成功带回或豆豆保住的 `kept` 物资计入图鉴；失败丢失的不计。
- [x] 首页“怎么玩”旁新增“图鉴 X/10”按钮；打开图鉴弹层：
  - 10 件物资网格，显示图标、名称、品级、带回次数。
  - 未发现项显示灰色轮廓与“未发现”，不显示名称/价值。
  - 底部显示收集进度和一句“拿到核心后巨像会醒”的提醒。
- [x] 结算面板追加“图鉴 X/10”和本局新发现数量。
- [x] 图鉴只作为收集展示，不引入货币、交易、抽卡或数值成长。

### D. 测试、截图与发布

- [x] `SYSTEMS_OK` 增加：核心触发追逐、巨像计时失败、失败 reason 与保留规则。
- [x] `FLOW_OK` 增加：首页图鉴按钮/弹层、结算后的图鉴进度。
- [x] `SIM_OK` 仍 20/20 成功：自动机器人拿核心后 40 秒内到达返航门。
- [x] 新增固定截图 `ui_chase.png`（高处拿到核心、巨像出现、追逐 HUD），`SHOT_OK` 更新为 9 张。
- [x] `VERIFY_OK` 检查稀有度、追逐参数、图鉴 schema；`CONTENT_OK` 仍无广告/网络/暴力词。
- [x] 版本 0.3.0 / versionCode 3；本地签名 APK、模拟器无跳跃通关、更新 README/CHANGELOG/RELEASE、GitHub 与工坊（沿用本项目既有授权）。

## 验收

- 自动门禁：VERIFY_OK / SIM_OK / WEAPONS_OK / SYSTEMS_OK / FLOW_OK / CONTENT_OK / SHOT_OK / ART_OK。
- 桌面截图：9 张固定图，其中 chase 能一眼看到巨像、玩家和倒计时。
- 设备：安装 0.3.0，拿到核心后追逐启动；计时到 0 进入失败；40 秒内到门成功；图鉴数字增加。
- 失败结算：`reason="pursuit"` 时标题/说明不出现死亡、血、暴力词；豆豆保留规则不变。
- 性能仍只记录基线，不做专项优化。

## 改动清单

- `data/tuning.json`、`data/items.json`
- `scripts/core/run_sim.gd`、`scripts/core/save_store.gd`
- `scripts/view/world_view.gd`、新增 `scripts/view/pursuit_giant.gd`
- `scripts/ui/run_hud.gd`、`scripts/ui/app_ui.gd`
- `scripts/audio/audio_director.gd`
- `scripts/main.gd`、`tools/shot_check.py`、`tools/verify_numbers.gd`
- `tests/systems_headless.gd`、`tests/flow_headless.gd`
- `specs/SPEC-0002-giant-pursuit-and-collection.md`
- 文档/预览/站点（发布阶段）

## 验证记录

- 2026-11-26 0.3.0：`VERIFY_OK 420`、`SIM_OK 20/20`、`SYSTEMS_OK 19`（含核心触发追逐、40s 超时、失败保留）、
  `FLOW_OK 24`（含二维摇杆、冲刺、图鉴面板）、`SHOT_OK 10`、`CONTENT_OK 34`、`ART_OK 5`。
- 图鉴存档 schema=2；旧 schema=1 存档可迁移。失败保留不含玩家背包中的核心。
- APK v0.3.0 / versionCode 3 / 40.94 MB / SHA-256 `ee5f8a1930e56be0a1e36505696401c28b645ad7ae58da3f6a8fffe256f68953`；
  最终包在 x86_64 模拟器自动通关 success（score 120、15 kills），约 10–21 fps（ARM 转译基线）。
- 线上：GitHub `https://github.com/sctale/Puffport/releases/tag/v0.3.0`；SCTale 工坊已发布 v0.3.0，下载直链与封面/3 张截图均 200。
- arm64 真机待下载者首轮测试。
