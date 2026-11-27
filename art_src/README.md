# Art sources

本项目的角色、机器人、枪械、道具与场景均为原创程序化 low-poly 模型，运行时由 `scripts/view/mesh_kit.gd`、`scripts/player_rig.gd`、`scripts/view/robot_rig.gd`、`scripts/view/weapon_visual.gd` 和 `scripts/view/landmarks.gd` 组合生成。

标注为“生成”的预览与图标由项目内工具生成：

- `tools/make_icons.gd`：从原创 `assets/icons/app_icon.svg` 生成启动图标 PNG。
- `tools/audio_gen.py`：合成 BGM 与 SFX。
- 主场景支持 `--shot <screen>` 输出验收截图。

## Canonical 源与预算

角色、机器人、枪械、道具与场景的 **canonical 美术源就是上述 GDScript 几何代码**，不依赖不可复现的 Blender 中间文件。调整模型时优先改对应 `*_rig.gd`、`weapon_visual.gd`、`landmarks.gd` 或 `topdown_map.gd`，再用固定相机截图验收。

- 运行场景三角面预算：≤60,000。
- 运行网格节点预算：≤1,200；重复静态件由 `PuffMeshKit.batch_static_meshes` 合入 MultiMesh。
- 唯一材质预算：≤320；颜色按 8 级量化复用，透明与自发光材质保持独立。
- 验证命令：`godot --headless --path . --script res://tools/art_report.gd`。
- 固定截图：`godot --path . -- --shot=<screen>`，输出到 `docs/shots/`。

所有资产以 CC BY 4.0 许可发布，详见根目录 `LICENSE-ASSETS.md` 与 `assets/LICENSE-MANIFEST.md`。
