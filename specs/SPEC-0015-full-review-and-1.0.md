# SPEC-0015 — 全量 Review 与 1.0 优化路线

状态：阶段 A 完成（v0.8.0）；阶段 B/C 大部分完成（v0.9.0 已构建），剩余 B4.7、B5.1、C1、C3、C5、C6
版本目标：0.8.0（A）→ 0.9.0（B）→ 1.0.0（C）
日期：2026-11-28
被审查版本：v0.7.2 / VersionCode 14 / APK 44,128,565 B / SHA-256 `5d180622…db03a7`

范围：玩法正确性、俯视画面、UI/HUD、平衡与节奏、验收与发布链路。不含第二张地图、平台移植与任何商业化功能（见第 6 节）。

---

## 1. 这次 Review 做了什么

不是读文档复述，是重新取地面真值：

1. 跑全部 9 道 headless / python 门禁，记录真实计数与耗时。
2. 用 `--shot=` 在当前 HEAD 上**重生成 18 张截图**（home/prep/prep_details/run/combat/chase/atrium/tower/bag/info/pause/exit_confirm/return/result/fail/collection/range/keyart）。
3. 五路并行深审：core（模拟/数据/存档）、view（相机/材质/光照/性能）、ui（布局/状态/无障碍）、pipeline（构建/门禁/发布）、design（循环/平衡/长线）。
4. 对 P0 结论逐条回读源码复核（弹丸、钉枪、敌人碰撞、换包、返航门、相机、机器人五官、HUD 热区、字体回退）。

**证据基线（2026-11-28 13:05–13:25，本机）**

| 项 | 实测 |
|---|---|
| VERIFY | 497 |
| SIM | 20/20（但见 A4.1） |
| WEAPONS | 8 |
| SYSTEMS | 110（README 写 107） |
| FLOW | 53（README 写 48） |
| DESIGN | 29 |
| ART | 8；home 468 mesh / 11,614 tris；run 1,068 mesh / 1,758 inst / 53,004 tris / **308 materials** |
| CONTENT | 46（README 写 37） |
| SHOT | 15 |
| 资源 | 字体 16.95 MB / 总包 42.08 MB；`assets/audio` 2.85 MB（BGM 为 WAV 1.92 MB） |

**先说一个元问题**：审查开始时 `docs/shots` 里 15 张门禁图有 11 张是 v0.7.0 时期产物（`ui_home.png` 页脚 `v0.7.0`、`ui_info.png` 第 2 步写"自动瞄准"），而 `SHOT_OK count=15` 照样全绿。这意味着 **v0.7.1 / v0.7.2 的"截图验收"引用的是上一个版本的画面**。本次已重生成，但机制问题写进 A4.2。

---

## 2. 结论

**一句话**：这是一个"高质量外壳 + 未完成内核"的垂直切片——菜单、设计系统、文案纪律、确定性模拟都达到可发布水准；但**玩家真正盯着看的 3 分钟**（俯视玩法画面、HUD、敌我识别、追逐）还停留在原型阶段，而且有 3 条会直接骗人的玩法规则。

| 维度 | 分 | 判断 |
|---|---|---|
| 可玩闭环 | 4/5 | 探索→搜集→满包取舍→拿核心→追逐→返航→结算，完整且可复现 |
| 玩法正确性 | 2/5 | 敌方弹丸必中、钉枪 60 发/秒、敌人用身高当纵深、换包销毁物资 |
| 画面（玩法） | 2/5 | 相机 100% 画面是地板、拼缝比物件更抢眼、全场景无阴影、五官埋在身体里 |
| UI/UX | 3/5 | 焦点管理/对比度/触控下限扎实；布局裁切、状态反转、HUD 不可达是真硬伤 |
| 工程 | 3/5 | core 纯净可测、确定性逐字节可复现；view 2400 行上帝类、约 260 行死代码 |
| 验收/发布 | 2/5 | 门禁多但断 token 不断产品；SIM 是无敌 bot；截图跨版本；无真机闭环 |

**最该优先理解的 5 件事**

1. **玩法画面"像半成品"不是资产量不够，是构图和光照错了。** 玩法机位 pitch 49.3°、FOV 31°，画面顶边仍在地平线下 33.8°，**天空与远景永远进不了画面**（首页 pitch 11.5°，所以好看）。100% 地板上唯一的对比结构是每 4 米一条的深色拼缝，于是它变成了"调试网格"。三盏平行光全部 `shadow_enabled=false`，`cast_shadow` 全关，物件没有落影，高度读不出来。
2. **三条玩法规则在骗玩家。** ① 敌方弹丸撞墙/到期也会扣 1 格护盾（躲掩体无效）；② 电磁钉枪连点绕过冷却，实测 59.8 发/秒，"蓄力"反而是最差用法；③ 换背包时被换下的物资从世界删除，toast 说"换下了"但地上没有。
3. **难度曲线挂错了对象。** 240 秒里 bot 38 秒通关；40 秒追逐是回程 13.2 秒的 3 倍冗余；巨像不参与碰撞、不造成伤害，真正杀死玩家的是 8.1 秒的护盾预算（6 格 × 1.35 s）。去掉无敌后同一套 bot **20 局只过 4 局**。
4. **UI 的三处硬伤都不是审美问题。** "结束本局"是全站最亮的珊瑚主 CTA（唯一不可逆操作却被做成默认选择）；HUD 四个按钮热区互相重叠 13 px（想换枪会触发冲刺）；HUD 是 `_draw` 即时模式，TalkBack 拿不到任何一个操作按钮。
5. **门禁在自证。** `design_audit` 校验 token 之间的对比度，不校验真实控件；`layout_probe` 只验卡片自身 rect，不与滚动裁切框求交；`shot_check` 只看尺寸/方差/颜色数；`sim_headless` 用 `invuln=999` 跑通关。结果就是 **LAYOUT 全绿、截图旧版、bot 无敌** 三件事同时成立。

---

## 3. 阶段 A（v0.8.0）——先修"会骗人的规则"和"看起来不像同一款游戏"

目标：同一版本的每一屏都像同一个产品；玩家做出的每个判断都有正确反馈；验收不再自证。

### A1 玩法正确性（P0，全部先写回归再改）

- [x] **A1.1 敌方弹丸只在实际命中玩家时扣护盾**
  证据：`scripts/core/run_sim.gd:757-776` 把"寿命耗尽"和"撞墙"都置 `hit=true`，`:801` 无条件 `_damage_player`；`_damage_player`（`:981-998`）只查无敌帧，不查距离。躲到墙后、跑出 10 米仍掉 1 格。
  改法：`_update_projectiles` 显式传出 `hit_player := _player_rect().grow(radius).has_point(point)`；`_detonate_projectile(projectile, hit_player)`；敌方分支仅在 `hit_player` 时扣血，撞墙/到期只发 `enemy_splash` 视觉事件。若保留溅射，用 `point.distance_to(player_pos) <= radius + 0.3`。
  验收：新增用例——敌人朝玩家开火，玩家 0.1 s 内退到墙后，断言 `shields` 不变；正面命中断言掉 1 格；`SYSTEMS_OK` 增加 3 条断言。

- [x] **A1.2 修掉电磁钉枪连点绕过冷却**
  证据：`run_sim.gd:555-564` 的蓄力分支从不检查 `cooldown`，`fire_released` 直接开火后 `return`；`:600` `lerpf(1.0, 1.35, max(0, charge_ratio-0.25))` 使"点一下"就是 1.00 倍伤害。实测连点 6 秒 359 发 = 59.8 发/秒（`weapons.json` 标称 0.72 s）。
  改法：蓄力分支首行 `if float(weapon_state["cooldown"]) > 0.0: return`；伤害按蓄力线性 `lerpf(0.55, 1.0, charge_ratio)`；`weapons.json` 的 `rail` 重新配平（目标：满蓄力 DPS ≥ 点射 1.2 倍）。
  验收：`weapons_headless` 新增"同一把枪连点 6 秒，开火数 ≤ 60/fire_interval × 1.1"；`WEAPONS_OK` 输出每把枪的 `shots/6s`。

- [x] **A1.3 敌人碰撞盒改用平面纵深，不当身高用**
  证据：`run_sim.gd:366-369` `var h := float(enemy["height"])`，同一个字段在 `robot_rig.gd:29` 被当作竖直模型高度；玩家侧却有独立的 `player_depth 0.52`。盾盾 1.35 m 深、玩家 0.52 m。`level_01.json` 的 e10 (10,40) 与水管 (3,39.5)-(10,40.1) 重叠，向右走一帧被夹到 x=2.475（**瞬移 7.5 m 并永久卡死**）；e06 同样被夹 1.6 m。`verify_numbers.gd:189` 只查中心点所以没抓到。
  改法：`robots.json` 四类各加 `"depth": 0.5–0.7`，`_enemy_rect` 用 `depth`；`verify_numbers` 的敌人/物资检查改成整块 `geometry.rect_blocked`；同时把 e10 挪到 (10, 41.5)。
  验收：新增断言"任何敌人出生 AABB 不与任何 wall 相交"；e10/e06 连续 60 s 巡逻位移曲线无 >0.5 m 单帧跳变。

- [x] **A1.4 换包不再销毁物资**
  证据：`run_sim.gd:1073-1106` 的 `swap` 分支只 `inventory.apply_swap` + 发 `dropped` 事件，`loot` 数组没有 append；`main.gd:310` 只弹"换下了「X」"，`world_view.gd:1427` 只播一个消失特效。而"先放着"分支（`:1101-1103`）是真保留。
  改法：把 `dropped` 逐件转成新 loot entry（新 id、坐标 clamp 到玩家脚下、`geometry.point_blocked` 兜底）追加进 `loot`；`dropped` 事件补 `position`，view 用回弹动画替代 poof。
  验收：满包换下后，原地 1.5 m 内可再次拾取；新增用例断言换下件数 == 地上新增件数。

- [x] **A1.5 返航门受击：给解释，不要无声清零**
  证据：`run_sim.gd:994` 受击 `gate_hold = 0.0` 但不重置 `gate_inside`，下一帧 `gate_hold <= 0` 又发一次 `gate_enter`（`:1240-1241`）→ "站住，正在返航"重复播。击退 4.6 m/s × 0.18 s ≈ 0.83 m，足以把人推出 2.2 m 圆。e04 盾盾 (3.2,4.2) 距门 6.44 m < `detect_range 9.0`。
  改法：受击时同时 `gate_inside = false` 并新增 `gate_interrupted` 事件，HUD 明示"被撞开了，重新站好"；击退在门内压到 0.25 m；或门内给 0.6 s 无敌。e04 巡逻限制在 y < 4。
  验收：门内被击中断言 `gate_hold` 归零且只发一次 `gate_interrupted`、不再重复 `gate_enter`；新增"2.5 秒站桩被中途打断"用例。

- [x] **A1.6 追逐要么是威胁、要么明确是倒计时；满包不得冻结追逐**
  证据：`run_sim.gd:1204-1218` 的 `giant_stomp` 只发坐标事件，无伤害无判定；`_check_failure`（`:1275-1276`）只看 `pursuit_time <= 0`。而 `main.gd:246`、`run_sim.gd:221` 在 `awaiting_choice` 时不 tick → 打开满包面板可以冻住追逐 40 秒。
  改法（二选一，倾向 a）：a) 明确为"计时压力"：删掉 stomp 的镜头抖动，改为远景逼近 + 屏幕边缘静态提示，倒计时与护盾并排显示；b) 真做威胁：stomp 半径内扣 1 格护盾并击退。无论哪种，`awaiting_choice` 期间**只冻结输入、不冻结计时**（或给满包面板 8 秒超时自动"先放着"）。
  验收：满包面板打开 5 秒后 `pursuit_time` 必须下降；新增"面板停留不构成暂停"用例。

- [x] **A1.7 存档降级保护与 `.bak` 回读**
  证据：`save_store.gd:44-46` `if schema < 1 or schema > SCHEMA_VERSION: return` 静默丢弃且**不备份**，随后任何写盘都会把玩家的 collection/best_score 覆盖成默认值；`:89-101` 写了 `.bak` 但 `load_from_disk`（`:33-50`）从不读它。
  改法：`schema > SCHEMA_VERSION` 时复制 `.unsupported` 并置 `_readonly`，`save_to_disk` 拒绝覆盖；`schema < SCHEMA_VERSION` 走显式 `_migrate`；加载失败先读 `.bak`；`best_time` 用 `minf` 独立维护；`tutorial_seen` 只在成功局置位。
  验收：新增 `tests/save_migrate_headless.gd` 覆盖 v1/v2/无版本/未来版本四份 JSON；断言旧档迁移后 `collection` 与 `best_score` 不变、未来档不被覆写。

### A2 画面地基（P0，不改资产量，只改构图/光照/识别）

- [x] **A2.1 玩法相机降到 pitch 40° 并加一层视差远景幕布**
  证据：`world_view.gd:1345-1347` `position(cam_x, 16.5, cam_y+14)` + `look_at(y=0.25)` → pitch 49.3°，FOV 31 → 顶边在地平线下 33.8°，**全画面没有天空**；首页（`:1361-1365`）pitch 11.5° 所以有天空层。密度差：首页 2.4 物件/单位²，玩法 0.29，按可见 21×12 折算每屏只有约 72 个物件。
  改法：height 16.5 → 13.0、z 偏移 14.0 → 15.5（pitch ≈ 40°）；把 `_build_topdown_backdrop()` 改成跟随相机的两层 billboard（远景山脊/吊车剪影 + 云带），挂在 `cam_x` 上滚动，不参与玩法平面。**只改角度不够**——顶边射线仍是 24.5°，必须靠幕布补天。
  验收：`ui_run.png` 顶部 12–15% 必须是远景层；新增 `art_report` 断言"画面顶行像素不是地板色"；远景层 ≤ 6 draw call。

- [x] **A2.2 地表语言重做：拼缝降权，分区改成色块 + 贴花**
  证据：`topdown_map.gd:74-85` 每 4 m 一条 `darkened(0.13)` 的独立几何缝；分区再加密到 dock 1.25 m、atrium 2.0 m、pipe 2.4 m（`:99-101`、`:126-129`、`:135-136`）。缝宽恒定不随透视变化，地面又没有其它明暗变化，于是缝成了唯一结构信号。
  改法：① 差值 13% → 5–6%，宽度 0.035 → 0.02，只有每 8 m 保留主缝；② 分区用 3 档随机色差拼贴 + 贴花（污渍、油漆块、排水格栅、木板纹），不再用等宽直线；③ 结构交给落影（A2.3）。
  验收：截图上"地面直线像素"占比 < 3%（当前约 8–10%）；同一帧内不再出现贯穿全屏的等距直线。

- [x] **A2.3 开一盏带阴影的主光，接触影统一方向**
  证据：`world_view.gd:125/133/141` 三盏平行光全部 `shadow_enabled=false`；`topdown_map.gd:398-400` `_shadows_off()` 又把所有 `cast_shadow` 关掉；`topdown_map.gd:197-213` 的接触影是偏移 `+z 0.3` 的透明盒，与太阳（`:122` `(-44,-32,0)`）方向相反，甚至出现 (570,512) 那种**下面没有物件的孤立椭圆**。
  改法：太阳开阴影并限定 `directional_shadow_max_distance = 26`（移动端 1024 atlas）；`_shadows_off` 只对平台下方石块生效，墙/箱/角色/机器人/巨像恢复投影；移动体保留贴地软影，方向统一按 `-sun_dir` 拉长。
  验收：墙（高 1.7）可读出 ≥ 2 单位拖尾；截图中不存在与宿主无关的孤立影子；`ART_OK` 增加"影子方向与光照点积 > 0.8"。

- [x] **A2.4 机器人俯视可读性：五官外凸 + 顶面识别层**
  证据：`robot_rig.gd:120-131` 盾盾的 `VisorSlot` 0.52×0.42×0.56 与 `Block` 0.75×0.76×0.78 **同心**，整个埋在身体里；`Eye` 球 x=0.24 r=0.07 外缘 0.31 < 半宽 0.375 → **任何角度都看不见脸**。截图里它就是一块紫色方块 + 一根金条（`ShieldPlate` 0.1×0.95×1.5）。罐头 `Face`（`:90`）x 0.275–0.345 也在 r=0.35 圆柱内。相机 49° 俯视看到的是顶面，而顶面没有任何识别信息。
  改法：① 五官贴到 r+0.02 的外弧面，或身体做成"切面 + 脸盘"两段；② 每类加**顶面识别层**（颜色环 / 朝向楔形 / 顶盖纹样，0.02 高、深一档同色）；③ 盾牌改成斜面装甲 + 一条 accent 边，不要独立 1.5 m 薄板。
  验收：四类机器人在 1280×720 下只看剪影即可区分；盾盾正脸在俯视机位可见；新增 `art_report` 断言"机器人顶面材质数 ≥ 2 种/类"。

- [x] **A2.5 巨像比例与遮挡**
  证据：`ui_chase.png` 巨像 bbox 620×333 px = 屏占 22.4%，玩家（640,360）被完全遮住；`pursuit_giant.gd:36-39` 全长 ≈ 6.9 单位 × `scale 1.3` = 9.0 单位；`:109-118` 的 `follow_offset` 在**世界空间**按玩家朝向算，玩家朝 -z 跑时巨像跑到镜头与玩家之间；`:140-147` `y=2.6` 正好悬在视线走廊上。
  改法：偏移改到相机基（右向 × ±2.2 + 前向 × −2.0），屏幕 y 限制在玩家上方 150–220 px；`scale 1.3 → 0.78`、`y 2.6 → 3.4`；加兜底——玩家屏幕 AABB 与巨像相交时巨像降到 alpha 0.55 或只画轮廓（`screen_position_of` 已有）。
  验收：追逐全程玩家像素可见率 100%；巨像占屏 ≤ 35%；`art_report` 增加 `boss_px_ratio` 断言。

- [x] **A2.6 3D 标签体系**
  证据：`topdown_map.gd:357-368` 分区名 `alpha 0.4` + `no_depth_test=true` + billboard，白字直接压在 `#B58A61` 地面上，对比度 < 2:1；`world_view.gd:835-846` 门牌同样 `no_depth_test` + billboard，`ui_run.png` 的"返 航"投影在 (383,60)，紧贴 HUD 目标卡；试射台四台机器人名字渲染成 8–10 px 糊字。
  改法：① 分区名改地面印花（或直接删掉，HUD 已有 zone 提示）；② 跟随型标签统一走新的 `PuffWorldLabel`：深色胶囊底、`no_depth_test=false`、分级 `render_priority`、距离淡出、**只在该锚点落入安全区且距屏幕边 > 40 px 时显示**；屏幕外改 HUD 边缘箭头。
  验收：世界文字与背景对比度 ≥ 4.5:1；无标签被屏幕边缘裁切；无标签穿墙。

- [x] **A2.7 角色与枪械的屏幕占比规范**
  证据：玩家实测 65×92 px（宽仅 5%），3D 步枪 78 px 长、加枪口特效 135 px **超过身高**；首页同一角色 200 px 高。没有任何"占比"验收指标。
  改法：定表——角色高 12–14% 屏高、枪长 ≤ 0.9 身高、Boss ≤ 35% 屏高；由 `target_px_per_unit` 反解相机（当前 62 px/单位，目标 52–56）；枪改为侧持并缩短 15%，枪身降低饱和度，只留枪口一个高亮点。
  验收：`art_report` 输出并断言 `player_px_height ∈ [86, 101]`、`gun_px_len / player_px_height ≤ 0.9`。

### A3 UI 硬伤（P0/P1）

- [x] **A3.1 "结束本局"改成危险次级，主 CTA 回到"继续本局"**
  证据：`exit_confirm_panel.gd:24` 取消=次要、`:28` 结束=`coral_action` 填充；`coral_action` 同时是"开始回收/出发/继续/知道了/再来一次/换下最低/结束"7 个动作的主色，主次层级实际不存在。文案只有"当前进度不会保存"，不显示会丢多少。
  改法：结束改 `danger` 2 px 描边 + 浅底 + 文字 `danger`，放在最下；继续本局升为主 CTA；文案量化——"结束会丢掉 **3 件物资 · 本局 206 分**，回港口只保留已登记的图鉴"；`app_ui.gd:195` 的 300→480 尺寸声明与实拍一致。
  验收：`layout_probe` 断言弹窗实际 size == 声明 size；人工确认主色只出现在首选动作上。

- [x] **A3.2 HUD 四个操作改成真实 Button，热区不重叠**
  证据：`run_hud.gd:786-823` 全部在 `_draw()` 里画，无 Button 节点；`:347-359` 实算 fire r76 / dash r56 / switch r48 / tool r50（半径均含命中余量），**dash↔switch 中心距 90.8 < 104（重叠 13.2 px）**，dash↔tool 重叠 4.2 px，dash↔fire 重叠 1.3 px；命中顺序 fire→jump→switch→tool（`:253-268`），点圆下沿会冲刺。
  改法：四个操作换成真实 `Button`（`custom_minimum_size ≥ 68`、`FOCUS_ALL`、`accessibility_name`），自绘 stylebox 保持外观；命中改"最近中心"判定；重排为垂直分列，最小间距 ≥ 24 px。
  验收：任意两点触控矩形不相交（新增断言）；TalkBack 能聚焦并激活 4 个按钮；`flow_headless` 增加一次真实 `InputEventScreenTouch` 路径。

- [x] **A3.3 HUD 顶部两块面板不再叠压**
  证据：`run_hud.gd:398` 计时 `y 20–90`，`:622/627` 背包底板 `y 85–167`，**重叠 5 px**；x 方向 24–214 vs 16–406 也不齐。截图 x=60 列 y20→166 是连续深色，无间隙。
  改法：背包下移 34 px（底板 y=97），左边缘统一 `safe.left + 24`；两块用不同底色 + 8 px 间距分开。
  验收：两块矩形不相交；`layout_probe` 增加 HUD 面板两两相交断言。

- [x] **A3.4 准备页武器库裁切、滚动提示、大字模式**
  证据：`prep_screen.gd:73-103` 滚动区可视 516 px，两排卡片 510 px + 标题 68 + 提示 22 必然溢出；`ui_prep.png` 第二排只露 58/250（23%），无渐隐无滚动条；`ui_prep_large.png` 连第一排底部的"自动/半自动"都被切。`layout_probe.gd:97-121` 只验两个固定按钮，`:155-164` 跳过滚动区元素，所以永远 PASS。
  改法：卡高 250→216（或 5 列 / 卡宽 160）让两排落在 516 内；滚动区底部加 24 px 渐隐遮罩；大字模式单独验第一排完整。
  验收：`layout_probe` 新增"滚动区内每个 `PuffWeaponCard` 的 rect 必须被裁切框完全包含"；大字模式同断言。

- [x] **A3.5 结果页裸字号与大字裁切**
  证据：`result_panel.gd:249-250` 传裸 `15`/`12`；`theme.gd:55-74` 对未登记字号先兜底成 `body_md`（24），large 下先被 token 抬到 30、又乘一次 1.25 = 38，导致"能量核心"与"传说 · 60 分"同号、大字下清单字号反超标题，第三排被底栏切掉、"核心已登记…"整行消失。
  改法：改 `"body_sm"` / `"caption"`；`theme.gd` 对裸数字不再兜底成 24，改为 `base × (1.25 if large)` 且 `push_warning` 报调用点；清单卡高改 0 自撑；note/图鉴/NEW 区块包滚动。
  验收：大字模式下结果页无截断、清单两行字号差 ≥ 4 px；全局裸字号调用点归零。

- [x] **A3.6 三个开关的状态语法统一**
  证据：`home_screen.gd:139-147` 与 `pause_panel.gd:57-65` 同源：`"✓静音"`（关时打勾）、`"✓动效"`（**减少动画开着时**打勾，语义反转）、`"✓大字"`（开时打勾）——三种 ✓ 三种含义；默认开态反而没有任何标记。
  改法：统一「名称 + 状态词 + 形状」：`声音：开/关`、`减少动画：开/关`、`大字模式：开/关`；开态实心点 ● + `surface_mint` 底 + `success` 边，关态空心 ○ + 中立边。
  验收：三处控件状态词与真实布尔值一致（新增 `flow_headless` 断言）；`SCREEN_SPEC.md` 同步。

- [x] **A3.7 文案与符号一致性**
  证据：`info_panel.gd:26` 标题"三步玩"缺"法"；`:32-34` 步骤叫"收集/开火/返航"，`SCREEN_SPEC.md:63` 要求"探索/开路/返航"；HUD 用 ①②③ 表示"未拿核心/带物资/返航中"（`run_hud.gd:433-454`），与玩法页 1/2/3 步骤是两套语义。
  改法：标题补字；步骤名与规格二选一并同步三处；HUD 去掉圆圈数字，改纯目标式（"目标 · 找到能量核心 39 m ↘"）。
  验收：`tools/ui_text_gate.gd`（新增）导出全部可见文案与 `specs/ui-copy.md` 比对。

- [x] **A3.8 护盾/弹药标注**
  证据：`run_hud.gd:410-429` 只画 6 个无标签圆点；`:673` `"%d / %s"` 无"弹匣/备用"标签；`:686` 低弹文案"弹少"自造词；`:680` 进度条 `y+76..86` 与 `:696` 状态字基线 `y+101`（字号 20，字顶 ≈ y+85）**重叠 5 px**——截图里"弹药"的"艹"被条吞掉，读成"弹约"。
  改法：护盾改盾形 + `4/6` 数字；弹药两段式"弹匣 42 / 备用 ∞"；状态字下移 6 px 并升到 `body_sm`；低弹文案改"弹药不足"。
  验收：3× 放大截图逐字可辨；状态字与进度条矩形不相交。

### A4 验收重建（P0）

- [x] **A4.1 删掉 SIM 的无敌，加"真实生存"回归**
  证据：`tests/sim_headless.gd:39` `sim.player["invuln"] = 999.0`；`:96` 只断言 `state == "success"`。同一策略去掉该行实测 **4/20 通过，16 局死于护盾**，20 局分数恒为 110（1 星）。
  改法：删除该行；新增 `tests/survival_headless.gd`：20 局要求 `success ≥ 12`，输出 `shields_left / repairs / damage_taken`；保留一条"满护盾硬吃"用例断言连续受击的最短死亡时间 = `(shields − 1) × invuln`（6 格 × 1.35 s = 6.75 s，首击在 t=0），B1.1 提升护盾后按同一公式扩到 8 × 1.8 = 12.6 s；token 改 `SIM_OK runs=20 success=N`。
  验收：`SIM_OK ... success ≥ 12` 写进 `expected_counts.json`；失败时打印死因分布。

- [x] **A4.2 截图可信：sidecar + 新鲜度 + 一键全量重生**
  证据：`shot_check.py:31-42` 只查尺寸/体积/方差/颜色数，不读内容不看 mtime——所以 11 张 v0.7.0 旧图能全绿；仓里**没有**遍历 `design.qa.yaml` 的截图脚本（我手工跑了 18 次）；`main.gd:144` 无 `--seed` 时用墙钟种子，`main.gd:476-479` 输出名还会随本机存档的 `large_text` 变化。
  改法：① 新增 `tools/shots.ps1`，解析 `design.qa.yaml` 全量重生、任一失败即 `throw`；② 每张图旁写 `ui_*.json`（`{version, git_head, seed, sha256, size}`）；③ `shot_check.py` 校验 `version == project.godot` 且 `mtime > 最近一次源码改动`；④ `--shot` 模式下忽略存档里的 large_text/reduced_motion，只认 CLI。
  验收：清空 `docs/shots` 后一条命令产出 18 张 + 18 个 sidecar；改一行 UI 文案但不重拍，`SHOT_FAIL` 必须红。

- [x] **A4.3 门禁从"断 token"升级到"断计数"**
  证据：`build.ps1:170/187/203/210` 全部只 `-notmatch "TOKEN_OK"`；README 计数已漂移（SYSTEMS 110 vs 107、FLOW 53 vs 48、CONTENT 46 vs 37）——没有任何东西在数。
  改法：每道门禁输出 `TOKEN count=N`；`build.ps1` 用正则取 N 与 `tools/expected_counts.json` 比对（`>=` 允许增长、禁止萎缩）；全部结果汇总 `build/gate-report.json`；缺图/缺 token 一律 `throw`，不再 `Write-Host "skipped"`（`build.ps1:206-213`）。
  验收：删掉任意一半断言，门禁必须红。

- [x] **A4.4 版本与签名不再自我印证**
  证据：`build.ps1:2` `$VersionCode = 1`、`:118` 写进预设、`:225` 又拿同一个变量当期望值（永远相等）；`project.godot` 只有 `version` 没有 versionCode；`verify_apk.ps1:93-97` 横屏匹配不到只 warning 不失败；`:85` `$permBlock` 算了不用；`:60` 证书只比 CN 子串。
  改法：`data/release.json` 存 `{version: version_code}` 表，`build.ps1` 从表取并强制 `[Parameter(Mandatory)]`；`verify_apk.ps1` 增加"versionCode > 上一发布值"、固定证书 SHA-256 指纹、横屏/`minSdk 24`/`targetSdk 36`/`label`/体积区间硬断言；build 末尾写 `dist/Puffport-v<ver>.json`。
  验收：漏传 VersionCode 时脚本直接报错；改错证书的包验签失败。

- [x] **A4.5 删掉/补全空壳探针**
  证据：`tools/accessibility_probe.gd` 483 字节、**零断言**，只 print 属性名，却被列为交付项；`weapon_fx_probe.gd` 有真断言但**没接进 build.ps1**；`topdown` 的 `layout_probe` 不测裁切/重叠/弹窗尺寸。
  改法：`accessibility_probe` 改成真断言（每个 Button 有非空无障碍名、HUD 有 4 个 role=BUTTON、弹窗 `ROLE_DIALOG`）；`weapon_fx_probe` 接入门禁并断言 `tail=0`；`layout_probe` 加裁切/相交/尺寸三类断言。做不到就删掉，不要留装饰。
  验收：上述三类缺陷各造一个反例，门禁必须红。

- [x] **A4.6 测试与截图不污染玩家存档**
  证据：`main.gd:389` 在 `_finish_run` 里 `save.record_result()`；`tests/flow_headless.gd:304/331` 与 `layout_probe.gd:63-64` 都会触发。审查期间跑门禁把本机存档从 `141/71` 改到 `157/79`，重生后的 `ui_home.png` 数字也跟着变。
  改法：`main.gd` 增加 `--save-profile=<name>`，门禁与截图统一用 fixture profile（预置 `runs=12, successes=9`），`build.ps1` 显式传参。
  验收：连跑两遍全量门禁后，`user://puffport_save.json` 哈希不变。

### A5（顺手，S 级）

- [x] **A5.1 结算截图改真实流程**：`main.gd:626` 手写的 6 件物资 = 9 格 > 8 格容量，`kept` 3 件 = 4 格 > 豆豆 2 格，206 分在真实上限（203）之上——截图验收了一个不存在的状态。改成填满 8 格后走真实 `_finish_success/_finish_failure`。
- [x] **A5.2 材质与合批**：`mesh_kit.gd:310-325` `shadow_blob` 每次 `new StandardMaterial3D`（约 77 个）；`robot_rig.gd:158/169` 每台 2 个（40 个）；`box_mesh` 以尺寸为 key（`:165-172`）导致 42 面墙 ×4 件 ≈ 168 个永不命中的批（`:384-392` 要求同组 ≥3）。改成单位立方体 + `node.scale`、影子共用材质/MultiMesh。目标：materials 308 → < 200，静态 draw call −50%。
- [x] **A5.3 每帧 sky 写入**：`world_view.gd:1210-1221` 每帧改 4 个 sky 颜色（其中 `ambient_light_color` 在 `AMBIENT_SOURCE_SKY` 下是死代码，`:101`），`speed = 1-exp(-1.4δ)` 永不收敛。改为分区切换时一次 0.6 s 过渡后停止写入。

---

## 4. 阶段 B（v0.9.0）——让"3 分钟"好玩，让"第 6 局"还有理由

### B1 难度与节奏

- [x] **B1.1 护盾预算**：6 × 1.35 = 8.1 s 贴身预算，全图往返路程 29 s。`tuning.json` `shields 6→8`、`invuln 1.35→1.8`、修理包 `kills % 3 → % 2`，或加"脱战 25 s 回 1 格"。目标全生命周期 ≈ 20 格 ≈ 36 s。
- [x] **B1.2 时间压力换对象**：`run_time 240→165`（bot 38 s 的 4.3 倍）、`pursuit_seconds 40→26`（回程 13.2 s 的 2.0 倍）；把护盾余量并进追逐条（"护盾 3/6 · 巨像 26 s"）。同步 README 的"4 分钟"。
- [x] **B1.3 门口安全**：e04 移出侦测圈或限制巡逻；`extract_hold 2.5→2.0`；门内 6 m 不做近战刷怪。
- [x] **B1.4 物料分布**：当前价值密度 码头 0.076 / 阁楼 0.048 / 中庭 0.043 / 管廊 0.071 / 塔 0.176，中庭 1352 m² 只有 4 个点。目标中庭 ≥ 120 分、阁楼 ≥ 60 分，密度差收敛到 2 倍内（把 loot_08/09 移进中庭，阁楼补一件 radio）。

### B2 武器、模块与敌人

- [x] **B2.1 8 把枪重新分档**：持续 DPS 实测 风雀 56.8 / 雷荚 59.3 一档，蜂鸟 42.3、青鹭 34.4、蒲公英 33.2、露珠 32.4、云鲸 25.8 明显掉队。按定位给每把枪一个"不可替代"：蜂鸟提伤/扩匣、霰弹提爆发或改 2 格弹匣、青鹭加蓄力弱点、露珠给"移动零扩散"、云鲸给"无视盾"标签并加弹匣。
- [x] **B2.2 弹药经济**：`cap = maxi(mag*3, reserve)` + 击杀回补 `round(mag*0.12)` → 5 杀回满，全 20 局没出现过 `dry_fire`；且掉落量由**当前手持枪的 mag**决定（`run_sim.gd:739-741`），霰弹枪最缺弹却拿最少。改用 `robots.json` 的 `drop`（现在是无读取点的死字段）或新增 `ammo_drop`；cap 改 `mag*2`、回补 0.06。
- [x] **B2.3 让模块可感知**：风雀 1.4° @8 m = ±0.098 m，最窄敌人半宽 0.44 m → 100% 命中，稳像/缓冲/快瞄全部数学无效。扩散提到 `rifle 3.2 / smg 6.4 / marksman 1.6`，稳像 0.75→0.5、缓冲 0.65→0.45、聚焦 1.25→1.4。
- [x] **B2.4 盾盾机制与教学**：`run_sim.gd:855` 每帧 `face_angle = atan2(to_player)`，子弹方向恒为玩家→敌人，`dot` 恒 ≈ −1 → **永远正面减伤**；实测 13/13 发被挡，有效生命 274，5 台合计 1467 > 风雀全弹药 1350。而玩法页写"绕侧或推开"。改：转身限速 90°/s 或减伤 0.65→0.45；文案写清"盾牌只挡正面，用声波推/云鲸破盾"。
- [x] **B2.5 精英差异化**：四类 `damage` 全为 1，`elite_ammo_mult` 实际是给玩家的奖励。给精英独立伤害或更短攻击间隔；塔区 7 台减到 5 台。

### B3 计分与反馈

- [x] **B3.1 星级改按分数**：现在 `carried_count >= 6 or score >= 180`，而拿 2 格的史诗物资会**减少件数**——163 分/5 件 = 2 星，155 分/6 件 = 3 星。改 `>=150 → 3 星 / >=100 → 2 星`，并给 2 格物资补价值（radio 35→46、solar 30→40、fan 28→36）。
- [x] **B3.2 提前返航奖励**：`time_left > 30` 几乎每局都成立（用时 38 s，剩 201 s），+10 是参与奖。改成按剩余追逐秒数给分（10 s 内回 +30，20 s 0），文案写"快 12 秒"。
- [x] **B3.3 命中率口径**：霰弹 6 弹丸记 1 发、榴弹按爆炸记，29% 会让孩子以为自己很菜。改显示"打中 N 次"，或按弹丸统计。
- [x] **B3.4 失败文案**：`result_panel.gd:206-214` 的"核心被豆豆护住"分支**永远不可达**（`kept` 构造时已跳过 core），于是"拿了核心、回程护盾耗尽"显示"核心没带回。下次先找核心。"——完全错误。`_finish_failure` 加 `had_core`，按死因给下一步。

### B4 引导、长线与 HUD 表现

- [x] **B4.1 首分钟引导**：`tutorial_seen` 写了从不读，没有第一次进关的引导。用现成 `hints` 做三段式：移动 + 射击 → 拾取 + 满包（说明豆豆是保险）→ 核心 + 返航。
- [x] **B4.2 满包/失败规则前置**：`bag_panel.gd:102` 只写"核心必须带回；失败保留普通物资"，没写"豆豆两格会被保住、背包会清空"。改成明确两句话，满包面板的"交给豆豆"按钮加"（失败也保住）"。
- [x] **B4.3 小地图可读**：只画区域/墙/核心/门，不画物资与机器人（`run_hud.gd:473-564`）；目标箭头是穿墙直线（`:611-618`），在回收塔会把人顶在墙上。加 25 m 内物资点、6 m 内危险点；箭头改沿 `bot_route_*` 下一航点。
- [x] **B4.4 减少动画不得降低信息可及性**：reduced 下命中闪直接 `return`、低弹只变色——反而更难察觉受伤。改成静态但更强的替代（四边常亮 2 s、数字变红加"!"、常驻金边）。
- [x] **B4.5 长线目标**：现在只有"图鉴 10 格 + 本机最佳"，10 种物资 4–5 局填满，第 6 局没有新目标；8 把枪/6 模块/3 工具全开。加三个徽章（带回 8 件 / 全程不掉护盾 / 20 秒内返航）与"每件带回 ≥3 次"小星，不做数值成长。
- [x] **B4.6 数字与单位统一**：`55m`、`3.6/s`、`9.0`、`04:00` 混排。定 `format_distance/format_rate/format_power`，页面禁止手拼单位。
- [ ] **B4.7 HUD 信息层级**：护盾/弹药/背包/武器四条信息现在同权重；目标卡与巨像条叠成两块深色板。收敛成"目标一行、资源一行、威胁一行"，追逐时护盾与倒计时并排。

### B5 20:9 与布局重排

- [ ] **B5.1 20:9 不是等比缩放居中**：`app_ui.gd:274-294` 取 `min(avail/1280, avail/720)` 再居中 → 2400×1061 下设计画布只有 1886 宽、左右各 257 px 空白，HUD 却按满宽画。改为"只按高度定标 + 横向锚点拉伸"，prep 网格 4→6 列。桌面端还要修 `PuffPlatformInfo.safe_insets` 把任务栏算进底部 → 所有 Control 页被缩到 0.961 的问题（截图非 1:1）。

---

## 5. 阶段 C（v1.0.0）——发布质量

- [ ] **C1 性能预算进出门禁**：当前 1,068 mesh / 308 material；新增 `draw_calls` 估算、透明像素占比、帧时间采样（`PERF_OK`）与 `data/art_budget.json`（现在阈值硬编码在 `art_report.gd:50-68`，是按现状画的线，再恶化 4% 才响）。
- [x] **C2 包体**：字体 16.95 MB（占包 40%）做子集化（只保留实际用字），BGM 1.92 MB WAV 转 OGG。目标 APK 42.08 → ≤ 26 MB。**实测 42.12 → 26.88 MiB（28.18 MB）**：资产侧从约 18 MB 降到约 1.0 MB；Godot 4.7 arm64 release 模板 `libgodot_android.so` 压缩后 24.0 MiB 是硬底，26 MB 目标需自定义引擎裁剪，不在本 SPEC 内。
- [ ] **C3 重开不重建关卡**：`world_view.gd:174-208` 每局 `_reset_scene` 全量重建 1,068 节点；静态关卡应缓存 `level_root` 只重建实体；`_reset_scene` 里 `create_tween()` 全部绑在常驻节点上，场景释放后仍在跑（最长 1.2 s），统一 `bind_node(scene_root)`。
- [x] **C4 弹窗无障碍**：六个弹窗都是裸 `PanelContainer`，无 `ROLE_DIALOG`/`FLAG_MODAL`，焦点陷阱只改 `focus_mode` 不改 a11y 树。`_show_overlay` 统一设置角色/模态/名称/`accessibility_controls_nodes`。
- [ ] **C5 死代码与数据契约**：`world_view.gd` 约 260 行无调用者（`_build_level_platforms/_build_gate/_build_stair_visual/_add_midground_landmarks(home=false)` 等）；`tuning.json` 12 个死键（`jump_velocity/gravity/coyote_time/jump_buffer/max_step_up/player_height/aim_cone_deg/chip_keep_ratio/fall_limit/rescue_invuln/level_length/tutorial_edges`），其中 `chip_keep_ratio` 与实际保留规则矛盾；`run_sim` 41 种字符串事件类型没有常量、`match` 无 default；`data_store` 返回共享可变缓存、JSON 损坏直接 `null` 崩。
- [ ] **C6 真机矩阵**（每项单独勾，headless 不能替代）：
  - [ ] arm64 中低端（Mali-G52 / Adreno 610 级）冷启动 ≤ 2 s、实战 60 fps、15 分钟不降频到 45 以下。
  - [ ] 20:9 挖孔 / 刘海 / 手势条机型：开火按钮不被系统手势吃掉，HUD 不进挖孔区。
  - [ ] TalkBack 全流程：首页 → 准备 → 实战（能开火/冲刺/换枪/用工具）→ 暂停 → 结算，朗读顺序可懂。
  - [ ] 户外强光：HUD 白字/描边、世界标签、地面物件仍可辨。
  - [ ] 系统显示大小 200% / 大字体：不截断、不重叠（Godot 不吃系统字体缩放，需人工确认 1.25 倍是否够）。
- [x] **C7 发布链**：`git tag` 本地只到 v0.4.0，`docs/RELEASE-*` 只到 v0.4.0（v0.5.0 之后的草稿散在 `.adbtmp/`）；无 `SHA256SUMS`/`dist/*.json`；Release 资产靠手抄三处哈希。补齐并让 build 自动产出。

---

## 6. 非目标（本 SPEC 明确不做）

- 不重写渲染后端，不换 Forward+，不改 2.5D→3D 视角类型。
- 不新增联网、账号、广告、内购、抽卡、排行榜、陌生人社交。
- 不做微信小游戏移植（平台层可另立 SPEC）。
- 不引入数值成长/装备等级；长线只做"徽章 + 图鉴星"。
- 不把程序化场景改回 .tscn 手摆（本项目的资产纪律），但允许把 UI 拆成可复用的场景组件。
- 不在本 SPEC 内做第二张地图（列入下一 SPEC；本 SPEC 只做现有关卡的价值密度与节奏）。

---

## 7. 验收总则

1. **阶段 A 关门条件**：A1 全部用例有"改回去会红"的断言；A2 的五张关键截图（run/chase/range/tower/atrium）与首页并排看不出完成度断层；A3/A4 的硬伤逐条有门禁或断言兜底。
2. **门禁 token**：保留 `VERIFY_OK / SIM_OK / WEAPONS_OK / SYSTEMS_OK / FLOW_OK / DESIGN_OK / ART_OK / CONTENT_OK / SHOT_OK / LAYOUT_OK / APK_OK`，新增 `SURVIVE_OK`、`PERF_OK`、`A11Y_OK`，全部带 `count=` 并与 `tools/expected_counts.json` 比对。
3. **"脚本 OK"不算验收**：每阶段结束必须出 18 张当日截图 + sidecar、一局成功录屏、一局失败录屏、APK 验签（版本/证书指纹/ABI/权限/横屏）。
4. **真机不可替代项**：TalkBack 朗读、手势条吞触、多指并发、强光可读性、低端机帧率——每项在 SPEC 里留一个勾选框，没勾不算完成。
5. **文档同步**：README/SCREEN_SPEC/DESIGN/CHANGELOG 与代码在同一提交里更新；任何"已修复"必须指向一条断言或一张当日截图。

---

## 8. 本次 Review 的验证记录

- 门禁实测：VERIFY 497 / SIM 20 / WEAPONS 8 / SYSTEMS 110 / FLOW 53 / DESIGN 29 / ART 8 / CONTENT 46 / SHOT 15，全部 exit 0。
- 截图重生成：`godot --path . --shot=<name>` × 18，全部 `SHOT_SAVED err=0 size=(1280,720)`；旧 4 张备份在 `.adbtmp/shots_before/`。
- 确定性：`sim_headless` 连跑两遍，20 个 seed 的 `hash` 逐字节一致。
- 真实生存对照：同一 bot 策略去掉 `invuln=999` 后 4/20 通过，16 局 `shields` 失败（探针见 `.adbtmp/sim_noglass.gd`）。
- 钉枪探针：6 秒 359 发（`.adbtmp/rail_probe3.gd`）。
- 盾牌探针：13/13 发判定为正面（`.adbtmp/shield_probe2.gd`）。
- 路径测距：出生→核心 62.76 m、核心→门 68.83 m、`bot_route_core` 73.20 m、`bot_route_gate` 78.03 m（`.adbtmp/geo_audit.py`）。
- 未改动任何游戏代码；`.adbtmp/` 内探针为审查产物，可随时删除。

### 8.1 v0.8.0 关门记录（2026-11-28）

- 全量门禁 19 道：`GATES_OK count=19`，`build/gate-report.json` 落盘；计数：VERIFY 497 / MOVEMENT 22 / MOVEMENT_VISUAL 7 / DESIGN 29 / LAYOUT 1212×2 / SIM 20/20 / SURVIVE 20/20 / SYSTEMS 192 / SAVE_MIGRATE 40 / FLOW 61 / UI_TEXT 34 / WEAPONS 8 / WEAPON_FX 8 / ART 22 / CONTENT 51 / SHOT 18 / A11Y 339 / APK 1。
- 截图：`tools/shots.ps1` 一条命令重建 18 张 + 18 个 sidecar；改一行源码后 `SHOT_FAIL` 36 条（18 stale + 18 source_hash），还原后恢复绿色；窗口模式 `A11Y_NATIVE supported=true`，6 个弹窗均创建真实 ROLE_DIALOG 元素。
- 存档：连跑两遍全量门禁前后，玩家 `user://puffport_save.json` SHA-256 均为 `e209e0c0…b92f0a`（`SAVE_UNCHANGED`）。
- 签名：故意传错 `-ExpectedCertSha256` 时 `APK_FAIL issues=1`；正式包 `APK_OK pkg=com.sctale.puffport version=0.8.0 code=15 abi=arm64-v8a cert=73fd3b92…85fb`。
- 产物：根目录 `Puffport-v0.8.0.apk`，44,170,105 B（42.12 MB），SHA-256 `999fc8aae19eb70a3393b96cdf169bed817ce424ae9377f3f78d7a446bf039b1`；`dist/Puffport-v0.8.0.json` 自动生成。
- 真机项仍按 C6 单独勾选，未用 headless 冒充。

### 8.2 v0.9.0 记录（2026-11-28）

- 平衡：护盾 8×1.8 s（硬吃 12.6 s）、本局 165 s、追逐 26 s、返航 2 s；SIM 20/20、SURVIVE 20/20（bot 得分 148，2 星，说明 150 三星门槛可达但需要多带一件）。
- 武器：持续 DPS 蜂鸟 53.4 / 风雀 56.8 / 霰弹 42.2 / 青鹭 42.0 / 雷荚 59.3 / 露珠 32.4（无限备弹）/ 云鲸 27.7（AoE 无视盾）/ 穿云 48.8（满蓄力）；备弹上限 `弹匣×2`、击杀回补 6%、掉落按机器人 `ammo_drop`。
- 盾盾：转身 90°/s，新增 4 条 SYSTEMS 断言（正面减伤 65%、背面全额、1 秒转角、持续追踪）。
- 计分：星级只看 150/100；提前返航按剩余追逐秒数；结算显示“打中 N 次”；失败区分 `had_core`。
- 长线：`badges` 写入存档（满载/无伤/20 秒返航），图鉴 ≥3 次显示 ★；`SAVE_MIGRATE_OK 45` 覆盖徽章。
- 包体：字体 17.77 MB → 0.79 MB（1,107 个必需字符全覆盖，可选文档字符 0 缺失），BGM 1.92 MB → 0.18 MB；APK 排除原字体/WAV/预览图。
- 门禁：20 道（新增 `PERF_OK`），`LAYOUT_OK 1220×2`；截图 18 张 + sidecar；准备页武器卡修掉 clip_text 1 px 高度陷阱。
- 产物：`Puffport-v0.9.0.apk` 28,182,026 B（26.88 MiB），SHA-256 `cd439671…f81e9f`；`dist/Puffport-v0.9.0.json` 与 `dist/SHA256SUMS` 均指向该 APK；v0.5.0–v0.9.0 本地 tag 与 `docs/RELEASE-v*.md` 补齐。
- 仍未完成：B4.7 完全重排、B5.1 20:9 横向重排、C1 帧时间/透明像素采样、C3 关卡缓存、C5 死代码与事件常量、C6 真机矩阵。

---

## 9. 建议的执行顺序（避免返工）

1. A4（验收基础设施）先做——否则 A1/A2/A3 改完无法证明。
2. A1（玩法正确性）→ A2（画面地基）→ A3（UI 硬伤），每项一条提交。
3. A2.1/A2.3 先于 A2.2/A2.4：相机与光照定下来，地表与角色的调整才不用重做。
4. B1（节奏）在 B2（平衡）之前：护盾预算变了，武器 DPS 与敌人强度的目标值都会变。
5. B4.5（长线）与 C7（发布）可以并行，互不阻塞。
