# Art sources

本项目的角色、机器人、枪械、道具与场景均为原创程序化 low-poly 模型，运行时由 `scripts/view/mesh_kit.gd`、`scripts/player_rig.gd`、`scripts/view/robot_rig.gd`、`scripts/view/weapon_visual.gd` 和 `scripts/view/landmarks.gd` 组合生成。

标注为“生成”的预览与图标由项目内工具生成：

- `tools/make_icons.gd`：从原创 `assets/icons/app_icon.svg` 生成启动图标 PNG。
- `tools/audio_gen.py`：合成 BGM 与 SFX。
- 主场景支持 `--shot <screen>` 输出验收截图。

所有资产以 CC BY 4.0 许可发布，详见根目录 `LICENSE-ASSETS.md` 与 `assets/LICENSE-MANIFEST.md`。
