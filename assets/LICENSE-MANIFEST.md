# 资产来源与许可清单

本项目运行时和仓库中的美术、音频、字体均为原创或来自明确可再分发的开源许可。没有使用任何第三方游戏素材。

## 代码

- 工程内全部 GDScript、场景、构建脚本：Copyright 2026 sctale，MIT，见根目录 `LICENSE`。

## 美术

| 文件/目录 | 来源 | 生成方式 | 许可 |
|---|---|---|---|
| `assets/icons/app_icon.svg` | 项目原创 | 手写 SVG | CC BY 4.0 |
| `assets/icons/app_icon*.png` | 项目原创 | `tools/make_icons.gd` 从 SVG 生成 | CC BY 4.0 |
| `scripts/view/*.gd` 中的 low-poly 几何、角色、机器人、枪械、道具、场景 | 项目原创 | 运行时由 `PuffMeshKit` 组合生成，或由 Blender 生成脚本制作 | CC BY 4.0 |
| `assets/previews/*.jpg` | 项目原创 | 由本项目实机/桌面截图生成 | CC BY 4.0 |
| `assets/shaders/vignette.gdshader` | 项目原创 | 手写 shader | CC BY 4.0 |
| `art_src/` 中若存在源文件或 Blender 生成脚本 | 项目原创 | Blender 4.5.15 / 手写 | CC BY 4.0 |

没有引用《三角洲行动》或其他商业游戏的角色、地图、武器、UI、贴图、模型或音频。

## 音频

| 文件 | 来源 | 生成方式 | 许可 |
|---|---|---|---|
| `assets/audio/bgm_port.wav` | 项目原创 | `tools/audio_gen.py` 数字合成 | CC BY 4.0 |
| `assets/audio/bgm_port.ogg` | 项目原创 | 由 `bgm_port.wav` 经 ffmpeg 转码（q4） | CC BY 4.0 |
| `assets/audio/*.wav` SFX | 项目原创 | `tools/audio_gen.py` 数字合成 | CC BY 4.0 |

未采样任何第三方音频。所有旋律、节奏和音效由本项目脚本生成。

## 字体

| 文件 | 来源 | 许可 |
|---|---|---|
| `assets/fonts/NotoSansSC-VF.ttf` | Google Fonts / Noto Sans SC | SIL Open Font License 1.1，见 `assets/fonts/OFL-NotoSansSC.txt` |
| `assets/fonts/NotoSansSC-Subset.ttf` | 由 `NotoSansSC-VF.ttf` 用 `tools/font_subset.py` 生成，仅含项目实际用字 | 同上，SIL OFL 1.1 |

## 不允许进入仓库的材料

- `keystore/`、`keystore.properties`
- `export_presets.cfg`
- `*.apk`
- `reference/`
- `build/`
- `docs/shots/` 中生成的截图与录屏
