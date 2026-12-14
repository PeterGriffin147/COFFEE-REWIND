# Coffee Rewind 素材授权记录

## 2026-12-15 · 赛后桌面与界面版

本轮的咖啡与泡沫、桌板与木纹、杯碟、勺、可颂、饼干、巧克力、蜂蜜罐、奶盒、甜甜圈、金豆和菜单布景均为项目自制、Codex 辅助脚本建模与渲染。使用 Blender 5.3.1、程序化 UV 贴图、Godot 内置控件及自写着色器。新模型未使用第三方网格或下载贴图。原有咖啡安全边缘来自项目方提供的模型及早期脚本衍生模型。制作者、授权历史和原型说明见下文，逐项状态见[美术审计](ART_OVERHAUL.md)。

本版 Windows 和 Web 试导出均已排除 Kenney Food Kit 模型和色板、Poly Haven 木纹、fervinas 咖啡豆及附图。游戏内相应金豆署名同步移除，比赛版原授权与发布物未改。Godot 标志、引擎声明及两段 CC0 音效继续保留。

## v1.1.0 Post-Jam Edition · 样件 · 2026-12-15

本节仅适用于独立的 `post-jam/art-overhaul` 分支。项目负责人已允许在赛后作品集开发中使用 AI 辅助美术。下方比赛版的来源、声明与打包核查均保留为历史记录，原发布包未改写。

| 资源 | 制作方式与来源 | 使用范围 |
| --- | --- | --- |
| Macchiato | Codex 辅助编写并执行 Blender Python 脚本，重新构建身体、眼睛、面部及奶心，沿用项目角色设定与动作驱动 | `scenes/player/player.tscn` |
| Espresso、Crema | 从项目方提供的 coffee1 和项目据此衍生的 foam1 中提取安全顶缘，按原尺寸构建新液体网格。法线、泡色与弧光由脚本制作 | `scripts/coffee/coffee_visuals.gd` 中两种样件和角色融化池。其余普通咖啡共用新底色 |
| Demitasse | 从空场景构建杯体、卷口与杯耳。程序化绘制并烘焙陶釉及双面咖啡枝叶。仅按原关卡姿态校核落桌，不使用 Kenney 网格或贴图 | 仅 `scenes/main.tscn → TippedCup` |
| 摄影与验证 | Blender Cycles 渲染、Godot 实时视口截图和本机字体拼版。制作脚本、源模型与预览在 `art_source/` | 开发资料，不随游戏导出 |

新资源由项目以 AI 辅助方式制作，没有新增下载美术、字体或音频。沿用的项目原件与历史衍生物分开登记。本轮不改变它们的权利归属。仍使用 Kenney 外围餐具及色板、Poly Haven 木材、fervinas 金豆和 Godot 标志，继续保留相关许可与署名。两段音效也继续使用。详见[逐项审计](ART_OVERHAUL.md)与[引用索引](ART_REFERENCES.md)。公开发行前按最终打包内容重核声明。

## v1.0.0 发布核查 · 2026-12-12

- [Coffee bean - PBR](https://sketchfab.com/3d-models/coffee-bean-pbr-ac5f051f20fa4912bfe100d6ae98ef82) 由 [fervinas](https://sketchfab.com/fervinas) 制作，采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。依据为 `assets/materials/coffee_bean_-_pbr.glb` 内的 `asset.extras` 作者、许可与来源字段，原网页本次未能直接打开。导入时带三张关联贴图，运行时居中、缩放、旋转并覆盖金色材质。原结算页已有简短署名。两包均附 [CREDITS.txt](release/CREDITS.txt) 完整署名，Web 发布页也应保留可访问的链接。
- Godot 4.7.2，见 [Godot 许可与第三方声明](https://godotengine.org/license/)。两个 ZIP 内均含随安装包提供的引擎 MIT 文本、第三方版权文件与 Andrea Calabró 的 Godot 标志 CC BY 4.0 声明。
- 项目方提供的 coffee1 与史莱姆模型按项目记录归类，未独立核验创作过程。下列 CC0 资源的授权不涵盖其他项目素材。
- **暂缓参赛提交。** 项目进度中记录了 Codex 辅助 Blender 脚本制作的 coffee2–7 和 foam1–2，两个正式包的资源目录均确认存在。这些变体用于正式关卡。[比赛规则](https://itch.io/jam/micro-jam-071) 还明确涉及 UI。参赛前须处理模型来源，并核查代码绘制的咖啡因条、菜单样式、终点标记等制作过程。详见[发布记录](release/RELEASE_CHECK.md)。

## 史莱姆起跳与落地 · 2026-12-12

| 用途 | 项目文件 | 作者及原始素材包 | 包内原文件 | 授权依据 |
|---|---|---|---|---|
| 起跳 | [slime_jump.ogg](../assets/audio/slime_jump.ogg) | [Kenney · Interface Sounds](https://kenney.nl/assets/interface-sounds) | `Audio/drop_004.ogg`，0.286 秒 | 官方页面及包内 License.txt，CC0 |
| 落地 | [slime_land.ogg](../assets/audio/slime_land.ogg) | [rubberduck · 40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx) | `splash_10.ogg`，0.318 秒 | 作者发布页，CC0 |

两段均采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，允许商用、修改及再分发，无强制署名要求。仅从原包提取并重命名，未合成、剪辑或转码。Godot 导入时关闭循环，播放时调整音调与增益。

## Wood Table · 2026-12-12

[Dimitrios Savva 的 Wood Table](https://polyhaven.com/a/wood_table) 来自 Poly Haven。按 [Poly Haven 许可说明](https://polyhaven.com/license)，这套贴图采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，可免费商用、修改和分发，无强制署名要求。作者保留创作署名。Poly Haven 在[制作说明](https://docs.polyhaven.com/en/faq)中确认其素材由人制作，未使用生成式 AI。

[Micro Jam 071 规则与 FAQ](https://itch.io/jam/micro-jam-071) 允许有使用权限的现成素材，禁止用生成式 AI 制作、编辑或以程序方式生成美术与音频，仅允许辅助编程和调试。下列原图符合现成素材的来源及授权要求。本次直接接入原始文件，配置 Godot 内置材质、纹理采样与灯光，没有生成、重绘或修改贴图。此核对仅涉及这三张原图，未取得主办方对 AI 辅助引擎配置或整个参赛作品的单独认定。

原文件放在 `res://assets/textures/environment/wood/`。以下均为 1024 × 1024 JPEG，下载后与 [Poly Haven 文件清单](https://api.polyhaven.com/files/wood_table) 核对。没有使用预览图、位移图、工程文件或额外分辨率。

| 官方原文件 | 用途 | 字节 | MD5 |
| --- | --- | ---: | --- |
| [wood_table_diff_1k.jpg](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/wood_table/wood_table_diff_1k.jpg) | Albedo | 987969 | `45af5766b300f7e940ee8984c5fabd4f` |
| [wood_table_nor_gl_1k.jpg](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/wood_table/wood_table_nor_gl_1k.jpg) | Normal GL | 625535 | `c4310c772339e00650ab23c36a2775f6` |
| [wood_table_rough_1k.jpg](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/wood_table/wood_table_rough_1k.jpg) | Roughness | 618983 | `1bfcd8d3149397dad1c7a534e0eee765` |

两份 StandardMaterial3D 共享三张贴图。[基础材质](../resources/environment/wood_table.tres) 用于出生区所在的 80 m 桌板、H 坡和坡底。[F/G 变体](../resources/environment/wood_table_fg.tres) 仅增加沿桌长方向的平铺偏移，覆盖 F 坡与 G 坡。材质作用于整块桌板，包含桌沿与侧面，去程和返程共用。

## 倾倒的起点咖啡杯 · 2026-12-12

使用 Kenney 的 [Food Kit](https://kenney-assets.itch.io/food-kit) 2.0。作者在该包页面标注未使用生成式 AI。[OpenGameArt 发布页](https://opengameart.org/content/food-kit)提供[下载包](https://opengameart.org/sites/default/files/kenney_food-kit.zip)。包内 License.txt 标明 Kenney 制作和发布，日期为 2024-06-26，采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，允许商业使用、修改和再分发，无强制署名要求。

只从 Models/GLB format/ 提取以下两个原文件，保持相对路径，不包括其他食品、预览图和工程文件。原 ZIP 的 SHA-256 为 `cdad90853682499b94c9fda2f87678b24bfd8f3264e0ed323f6b6a27fd7c6f6f`。

| 项目内文件 | 字节 | SHA-256 |
| --- | ---: | --- |
| [cup.glb](../assets/models/environment/kenney_food_kit/cup.glb) | 8,008 | `f9d6786fe9836f16ebb10cc1cb5a8ea8d512c7ae6cfa22394af653e5a5b05f09` |
| [Textures/colormap.png](../assets/models/environment/kenney_food_kit/Textures/colormap.png) | 10,715 | `75baf74d9483a0fc56ac21ceba346fbe16fc24a2a1bf0524c53e6bbe802e1153` |

用于 `scenes/main.tscn` 的固定装饰 Main/TippedCup。原 GLB 和 512 × 512 共用色板均未改写。实例使用原色板与 Godot 内置 StandardMaterial3D，配置米白色陶瓷外观。未生成新的模型、贴图或自定义着色器。

## 桌面咖啡馆装饰 · 2026-12-12

下表所有模型均由 **Kenney** 制作，来自同一套 [Food Kit 2.0](https://kenney-assets.itch.io/food-kit)，使用上节记录的 [OpenGameArt 原包](https://opengameart.org/content/food-kit) 和 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 授权。作者页面注明未使用生成式 AI。可商用、修改和再分发。逐文件比对了原包内的 `Models/GLB format/`，GLB 字节一致。

| 文件 | 用途 | 本次实例数 |
| --- | --- | ---: |
| [cup-saucer.glb](../assets/models/environment/kenney_food_kit/cup-saucer.glb) | 陶瓷碟 | 7 |
| [utensil-spoon.glb](../assets/models/environment/kenney_food_kit/utensil-spoon.glb) | 咖啡勺 | 6 |
| [cup.glb](../assets/models/environment/kenney_food_kit/cup.glb) | 空杯，复用起点资源 | 5 |
| [cookie.glb](../assets/models/environment/kenney_food_kit/cookie.glb) | 曲奇 | 5 |
| [cookie-chocolate.glb](../assets/models/environment/kenney_food_kit/cookie-chocolate.glb) | 巧克力饼干 | 5 |
| [croissant.glb](../assets/models/environment/kenney_food_kit/croissant.glb) | 可颂 | 4 |
| [chocolate-wrapper.glb](../assets/models/environment/kenney_food_kit/chocolate-wrapper.glb) | 带包装巧克力 | 4 |
| [honey.glb](../assets/models/environment/kenney_food_kit/honey.glb) | 蜂蜜罐 | 2 |
| [donut-chocolate.glb](../assets/models/environment/kenney_food_kit/donut-chocolate.glb) | 巧克力甜甜圈 | 1 |
| [carton-small.glb](../assets/models/environment/kenney_food_kit/carton-small.glb) | 小饮品纸盒 | 1 |

[装饰场景](../scenes/environment/cafe_decor.tscn) 内手工设置位置、旋转、缩放和投影。九份新增模型在导入时映射到[共用材质](../resources/environment/cafe_tableware.tres)，空杯仅对新增实例覆盖材质。沿用原始色板，调暖色调、降低高光，未改写贴图或起点杯子的材质。没有引入新贴图、动画、脚本依赖或物理节点。
