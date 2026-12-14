# 第一阶段资源引用索引

由 [inventory.py](../art_source/scripts/inventory.py) 在项目目录逐文件生成。来源、问题、制作状态及运行时分派见[主报告](ART_OVERHAUL.md)。

路径从项目根目录起算，冒号后为行号。索引包含测试、导入器外部材质映射和 GLB 图像槽。省略导入器对自身的记录、引擎缓存、文档、渲染留样、构建及发布文件。未直接引用的资源仍可能被全资源导出预设打包。

## 模型与来源文件（40）

| 文件 | 当前引用 |
| --- | --- |
| [art_source/blender/crema.blend](../art_source/blender/crema.blend) | 编辑源，不参与运行时加载 |
| [art_source/blender/demitasse.blend](../art_source/blender/demitasse.blend) | 编辑源，不参与运行时加载 |
| [art_source/blender/espresso.blend](../art_source/blender/espresso.blend) | 编辑源，不参与运行时加载 |
| [art_source/blender/macchiato.blend](../art_source/blender/macchiato.blend) | 编辑源，不参与运行时加载 |
| [art_source/blender/studio.blend](../art_source/blender/studio.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee1.blend](../assets/materials/coffee1.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee1.glb](../assets/materials/coffee1.glb) | scripts/coffee/coffee_visuals.gd:4<br>tests/art_rims.gd · key |
| [assets/materials/coffee2.blend](../assets/materials/coffee2.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee2.glb](../assets/materials/coffee2.glb) | scripts/coffee/coffee_visuals.gd:7 |
| [assets/materials/coffee3.blend](../assets/materials/coffee3.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee3.glb](../assets/materials/coffee3.glb) | scripts/coffee/coffee_visuals.gd:8 |
| [assets/materials/coffee4.blend](../assets/materials/coffee4.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee4.glb](../assets/materials/coffee4.glb) | scripts/coffee/coffee_visuals.gd:9 |
| [assets/materials/coffee5.blend](../assets/materials/coffee5.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee5.glb](../assets/materials/coffee5.glb) | scripts/coffee/coffee_visuals.gd:10 |
| [assets/materials/coffee6.blend](../assets/materials/coffee6.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee6.glb](../assets/materials/coffee6.glb) | scripts/coffee/coffee_visuals.gd:11 |
| [assets/materials/coffee7.blend](../assets/materials/coffee7.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/coffee7.glb](../assets/materials/coffee7.glb) | scripts/coffee/coffee_visuals.gd:12 |
| [assets/materials/coffee_bean_-_pbr.glb](../assets/materials/coffee_bean_-_pbr.glb) | scenes/coffee/golden_bean.tscn:4 |
| [assets/materials/foam1.blend](../assets/materials/foam1.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/foam1.glb](../assets/materials/foam1.glb) | scripts/coffee/coffee_visuals.gd:19<br>tests/art_rims.gd · key |
| [assets/materials/foam2.blend](../assets/materials/foam2.blend) | 编辑源，不参与运行时加载 |
| [assets/materials/foam2.glb](../assets/materials/foam2.glb) | scripts/coffee/coffee_visuals.gd:20 |
| [assets/models/environment/kenney_food_kit/carton-small.glb](../assets/models/environment/kenney_food_kit/carton-small.glb) | scenes/environment/cafe_decor.tscn:12 |
| [assets/models/environment/kenney_food_kit/chocolate-wrapper.glb](../assets/models/environment/kenney_food_kit/chocolate-wrapper.glb) | scenes/environment/cafe_decor.tscn:9 |
| [assets/models/environment/kenney_food_kit/cookie-chocolate.glb](../assets/models/environment/kenney_food_kit/cookie-chocolate.glb) | scenes/environment/cafe_decor.tscn:7 |
| [assets/models/environment/kenney_food_kit/cookie.glb](../assets/models/environment/kenney_food_kit/cookie.glb) | scenes/environment/cafe_decor.tscn:6 |
| [assets/models/environment/kenney_food_kit/croissant.glb](../assets/models/environment/kenney_food_kit/croissant.glb) | scenes/environment/cafe_decor.tscn:8 |
| [assets/models/environment/kenney_food_kit/cup-saucer.glb](../assets/models/environment/kenney_food_kit/cup-saucer.glb) | scenes/environment/cafe_decor.tscn:4 |
| [assets/models/environment/kenney_food_kit/cup.glb](../assets/models/environment/kenney_food_kit/cup.glb) | scenes/environment/cafe_decor.tscn:3 |
| [assets/models/environment/kenney_food_kit/donut-chocolate.glb](../assets/models/environment/kenney_food_kit/donut-chocolate.glb) | scenes/environment/cafe_decor.tscn:11 |
| [assets/models/environment/kenney_food_kit/honey.glb](../assets/models/environment/kenney_food_kit/honey.glb) | scenes/environment/cafe_decor.tscn:10 |
| [assets/models/environment/kenney_food_kit/utensil-spoon.glb](../assets/models/environment/kenney_food_kit/utensil-spoon.glb) | scenes/environment/cafe_decor.tscn:5 |
| [assets/models/post_jam/crema.glb](../assets/models/post_jam/crema.glb) | scripts/coffee/coffee_visuals.gd:24 |
| [assets/models/post_jam/demitasse.glb](../assets/models/post_jam/demitasse.glb) | scenes/main.tscn:11 |
| [assets/models/post_jam/espresso.glb](../assets/models/post_jam/espresso.glb) | scripts/coffee/coffee_visuals.gd:23 |
| [assets/models/post_jam/macchiato.glb](../assets/models/post_jam/macchiato.glb) | scenes/player/player.tscn:7 |
| [assets/player/slime.blend](../assets/player/slime.blend) | 编辑源，不参与运行时加载 |
| [assets/player/slime.glb](../assets/player/slime.glb) | 无直接引用 |

## 纹理与图标（11）

| 文件 | 当前引用 |
| --- | --- |
| [assets/materials/coffee_bean_-_pbr_0.png](../assets/materials/coffee_bean_-_pbr_0.png) | assets/materials/coffee_bean_-_pbr.glb · images[0] |
| [assets/materials/coffee_bean_-_pbr_1.png](../assets/materials/coffee_bean_-_pbr_1.png) | assets/materials/coffee_bean_-_pbr.glb · images[1] |
| [assets/materials/coffee_bean_-_pbr_2.png](../assets/materials/coffee_bean_-_pbr_2.png) | assets/materials/coffee_bean_-_pbr.glb · images[2] |
| [assets/models/environment/kenney_food_kit/Textures/colormap.png](../assets/models/environment/kenney_food_kit/Textures/colormap.png) | assets/models/environment/kenney_food_kit/carton-small.glb · images[0]<br>assets/models/environment/kenney_food_kit/chocolate-wrapper.glb · images[0]<br>assets/models/environment/kenney_food_kit/cookie-chocolate.glb · images[0]<br>assets/models/environment/kenney_food_kit/cookie.glb · images[0]<br>assets/models/environment/kenney_food_kit/croissant.glb · images[0]<br>assets/models/environment/kenney_food_kit/cup-saucer.glb · images[0]<br>assets/models/environment/kenney_food_kit/cup.glb · images[0]<br>assets/models/environment/kenney_food_kit/donut-chocolate.glb · images[0]<br>assets/models/environment/kenney_food_kit/honey.glb · images[0]<br>assets/models/environment/kenney_food_kit/utensil-spoon.glb · images[0]<br>resources/environment/cafe_tableware.tres:3 |
| [assets/models/post_jam/crema_CremaRelief.png](../assets/models/post_jam/crema_CremaRelief.png) | assets/materials/post_jam/crema.tres:4<br>assets/models/post_jam/crema.glb · images[0] |
| [assets/models/post_jam/crema_CremaTint.png](../assets/models/post_jam/crema_CremaTint.png) | assets/materials/post_jam/crema.tres:3<br>assets/models/post_jam/crema.glb · images[1] |
| [assets/models/post_jam/demitasse_KilnTransfer.png](../assets/models/post_jam/demitasse_KilnTransfer.png) | assets/materials/post_jam/demitasse.tres:3<br>assets/models/post_jam/demitasse.glb · images[0] |
| [assets/textures/environment/wood/wood_table_diff_1k.jpg](../assets/textures/environment/wood/wood_table_diff_1k.jpg) | resources/environment/wood_table.tres:3<br>resources/environment/wood_table_fg.tres:3 |
| [assets/textures/environment/wood/wood_table_nor_gl_1k.jpg](../assets/textures/environment/wood/wood_table_nor_gl_1k.jpg) | resources/environment/wood_table.tres:5<br>resources/environment/wood_table_fg.tres:5 |
| [assets/textures/environment/wood/wood_table_rough_1k.jpg](../assets/textures/environment/wood/wood_table_rough_1k.jpg) | resources/environment/wood_table.tres:4<br>resources/environment/wood_table_fg.tres:4 |
| [icon.svg](../icon.svg) | project.godot:17 |

## 材质、特效、动画与其他资源（9）

| 文件 | 当前引用 |
| --- | --- |
| [assets/materials/post_jam/crema.tres](../assets/materials/post_jam/crema.tres) | assets/models/post_jam/crema.glb.import:46<br>assets/models/post_jam/crema.glb.import:47 |
| [assets/materials/post_jam/demitasse.tres](../assets/materials/post_jam/demitasse.tres) | assets/models/post_jam/demitasse.glb.import:46<br>assets/models/post_jam/demitasse.glb.import:47 |
| [assets/materials/post_jam/espresso.tres](../assets/materials/post_jam/espresso.tres) | assets/models/post_jam/espresso.glb.import:46<br>assets/models/post_jam/espresso.glb.import:47 |
| [assets/materials/post_jam/macchiato.tres](../assets/materials/post_jam/macchiato.tres) | assets/models/post_jam/macchiato.glb.import:46<br>assets/models/post_jam/macchiato.glb.import:47 |
| [default_bus_layout.tres](../default_bus_layout.tres) | 引擎默认总线 |
| [resources/coffee/visuals.tres](../resources/coffee/visuals.tres) | scenes/coffee/coffee_flow.tscn:6<br>scenes/coffee/coffee_flow_foam.tscn:6<br>scenes/coffee/coffee_foam.tscn:5<br>scenes/coffee/coffee_puddle.tscn:5<br>scripts/player/slime_visual.gd:116<br>tests/art_rims.gd:3<br>tests/art_shapes.gd:5<br>tests/coffee_distribution_test.gd:5 |
| [resources/environment/cafe_tableware.tres](../resources/environment/cafe_tableware.tres) | assets/models/environment/kenney_food_kit/carton-small.glb.import:46<br>assets/models/environment/kenney_food_kit/carton-small.glb.import:47<br>assets/models/environment/kenney_food_kit/chocolate-wrapper.glb.import:46<br>assets/models/environment/kenney_food_kit/chocolate-wrapper.glb.import:47<br>assets/models/environment/kenney_food_kit/cookie-chocolate.glb.import:46<br>assets/models/environment/kenney_food_kit/cookie-chocolate.glb.import:47<br>assets/models/environment/kenney_food_kit/cookie.glb.import:46<br>assets/models/environment/kenney_food_kit/cookie.glb.import:47<br>assets/models/environment/kenney_food_kit/croissant.glb.import:46<br>assets/models/environment/kenney_food_kit/croissant.glb.import:47<br>assets/models/environment/kenney_food_kit/cup-saucer.glb.import:46<br>assets/models/environment/kenney_food_kit/cup-saucer.glb.import:47<br>assets/models/environment/kenney_food_kit/donut-chocolate.glb.import:46<br>assets/models/environment/kenney_food_kit/donut-chocolate.glb.import:47<br>assets/models/environment/kenney_food_kit/honey.glb.import:46<br>assets/models/environment/kenney_food_kit/honey.glb.import:47<br>assets/models/environment/kenney_food_kit/utensil-spoon.glb.import:46<br>assets/models/environment/kenney_food_kit/utensil-spoon.glb.import:47<br>scenes/environment/cafe_decor.tscn:13 |
| [resources/environment/wood_table.tres](../resources/environment/wood_table.tres) | scenes/levels/flat_level.tscn:14<br>scenes/levels/slope_level.tscn:9 |
| [resources/environment/wood_table_fg.tres](../resources/environment/wood_table_fg.tres) | scenes/levels/slope_level.tscn:10 |

## 声音与字体（2）

| 文件 | 当前引用 |
| --- | --- |
| [assets/audio/slime_jump.ogg](../assets/audio/slime_jump.ogg) | scenes/player/player.tscn:9 |
| [assets/audio/slime_land.ogg](../assets/audio/slime_land.ogg) | scenes/player/player.tscn:10 |

## 直接实例化 GLB 的场景节点

| 文件与行号 | 节点 | GLB |
| --- | --- | --- |
| scenes/environment/cafe_decor.tscn:20 | MorningTea/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:27 | MorningTea/Cup | cup.glb |
| scenes/environment/cafe_decor.tscn:35 | MorningTea/UtensilSpoon | utensil-spoon.glb |
| scenes/environment/cafe_decor.tscn:46 | ButterCroissant/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:53 | ButterCroissant/Croissant | croissant.glb |
| scenes/environment/cafe_decor.tscn:61 | BiscuitPair/Cookie | cookie.glb |
| scenes/environment/cafe_decor.tscn:68 | BiscuitPair/CookieChocolate | cookie-chocolate.glb |
| scenes/environment/cafe_decor.tscn:79 | HoneyAndSpoon/Honey | honey.glb |
| scenes/environment/cafe_decor.tscn:83 | HoneyAndSpoon/UtensilSpoon | utensil-spoon.glb |
| scenes/environment/cafe_decor.tscn:94 | NorthCup/Cup | cup.glb |
| scenes/environment/cafe_decor.tscn:101 | NorthCup/CookieChocolate | cookie-chocolate.glb |
| scenes/environment/cafe_decor.tscn:112 | ChocolateBreak/ChocolateWrapper | chocolate-wrapper.glb |
| scenes/environment/cafe_decor.tscn:122 | GlazedRing/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:129 | GlazedRing/DonutChocolate | donut-chocolate.glb |
| scenes/environment/cafe_decor.tscn:134 | GlazedRing/UtensilSpoon | utensil-spoon.glb |
| scenes/environment/cafe_decor.tscn:145 | SandwichCookies/CookieChocolate | cookie-chocolate.glb |
| scenes/environment/cafe_decor.tscn:152 | SandwichCookies/Cookie | cookie.glb |
| scenes/environment/cafe_decor.tscn:163 | SidePlate/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:170 | SidePlate/Cookie | cookie.glb |
| scenes/environment/cafe_decor.tscn:178 | SidePlate/CookieChocolate | cookie-chocolate.glb |
| scenes/environment/cafe_decor.tscn:189 | MilkBreak/CartonSmall | carton-small.glb |
| scenes/environment/cafe_decor.tscn:193 | MilkBreak/ChocolateWrapper | chocolate-wrapper.glb |
| scenes/environment/cafe_decor.tscn:204 | LooseCroissant/Croissant | croissant.glb |
| scenes/environment/cafe_decor.tscn:211 | SouthCup/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:218 | SouthCup/Cup | cup.glb |
| scenes/environment/cafe_decor.tscn:226 | SouthCup/UtensilSpoon | utensil-spoon.glb |
| scenes/environment/cafe_decor.tscn:237 | DarkChocolate/ChocolateWrapper | chocolate-wrapper.glb |
| scenes/environment/cafe_decor.tscn:244 | DarkChocolate/Cookie | cookie.glb |
| scenes/environment/cafe_decor.tscn:255 | HoneyCroissant/Honey | honey.glb |
| scenes/environment/cafe_decor.tscn:259 | HoneyCroissant/Croissant | croissant.glb |
| scenes/environment/cafe_decor.tscn:267 | LastSaucer/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:274 | LastSaucer/Cup | cup.glb |
| scenes/environment/cafe_decor.tscn:286 | SpoonOnF/UtensilSpoon | utensil-spoon.glb |
| scenes/environment/cafe_decor.tscn:293 | SpoonOnF/Croissant | croissant.glb |
| scenes/environment/cafe_decor.tscn:302 | CrumbsOnG/Cookie | cookie.glb |
| scenes/environment/cafe_decor.tscn:309 | CrumbsOnG/CookieChocolate | cookie-chocolate.glb |
| scenes/environment/cafe_decor.tscn:321 | ChocolateOnH/ChocolateWrapper | chocolate-wrapper.glb |
| scenes/environment/cafe_decor.tscn:331 | BottomService/CupSaucer | cup-saucer.glb |
| scenes/environment/cafe_decor.tscn:338 | BottomService/Cup | cup.glb |
| scenes/environment/cafe_decor.tscn:346 | BottomService/UtensilSpoon | utensil-spoon.glb |
| scenes/main.tscn:43 | TippedCup | demitasse.glb |
| scenes/player/player.tscn:31 | VisualRoot/SlimeVisual/Slime | macchiato.glb |

## GLB 内部资源

| 文件 | 三角面 | 材质槽 | 动画 | 顶点属性 |
| --- | ---: | --- | ---: | --- |
| coffee1.glb | 1276 | 材质 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee2.glb | 8542 | coffee2 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee3.glb | 7932 | coffee3 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee4.glb | 7932 | coffee4 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee5.glb | 8542 | coffee5 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee6.glb | 7932 | coffee6 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee7.glb | 7932 | coffee7 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| coffee_bean_-_pbr.glb | 1200 | Default | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0, TEXCOORD_1, TEXCOORD_2, TEXCOORD_3, TEXCOORD_4, TEXCOORD_5, TEXCOORD_6, TEXCOORD_7, TEXCOORD_8, TEXCOORD_9 |
| foam1.glb | 7932 | foam1 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| foam2.glb | 7932 | foam2 | 0 | NORMAL, POSITION, TEXCOORD_0 |
| carton-small.glb | 74 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| chocolate-wrapper.glb | 118 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| cookie-chocolate.glb | 136 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| cookie.glb | 68 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| croissant.glb | 162 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| cup-saucer.glb | 116 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| cup.glb | 112 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| donut-chocolate.glb | 120 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| honey.glb | 140 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| utensil-spoon.glb | 46 | colormap | 0 | NORMAL, POSITION, TANGENT, TEXCOORD_0 |
| crema.glb | 2044 | Frothed oat milk | 0 | COLOR_0, NORMAL, POSITION, TEXCOORD_0 |
| demitasse.glb | 4240 | Painted stoneware | 0 | NORMAL, POSITION, TEXCOORD_0 |
| espresso.glb | 3424 | Dark roast, Window glints | 0 | COLOR_0, NORMAL, POSITION, TEXCOORD_0 |
| macchiato.glb | 7006 | Chestnut gel, Espresso eyes, Milk glass, Peach, Honey | 0 | COLOR_0, NORMAL, POSITION, TEXCOORD_0 |
| slime.glb | 2880 | 材质, 材质.001, 材质.002 | 0 | NORMAL, POSITION, TEXCOORD_0 |

## 场景、UI 与行为脚本

| 路径 | 直接引用（含测试） |
| --- | --- |
| [scenes/coffee/coffee_flow.tscn](../scenes/coffee/coffee_flow.tscn) | scenes/levels/slope_level.tscn:6<br>tests/flow_lab.gd:31<br>tests/flow_slide_test.gd:7 |
| [scenes/coffee/coffee_flow_foam.tscn](../scenes/coffee/coffee_flow_foam.tscn) | scenes/levels/slope_level.tscn:7<br>tests/flow_slide_test.gd:8 |
| [scenes/coffee/coffee_foam.tscn](../scenes/coffee/coffee_foam.tscn) | scenes/levels/flat_level.tscn:6<br>scripts/coffee/floating_coffee.gd:6<br>scripts/levels/outbound_branches.gd:4<br>tests/overlap_test.tscn:4 |
| [scenes/coffee/coffee_puddle.tscn](../scenes/coffee/coffee_puddle.tscn) | scenes/levels/buffer_test.tscn:4<br>scenes/levels/coffee_test.tscn:4<br>scenes/levels/flat_level.tscn:4<br>scenes/levels/slope_level.tscn:4<br>scripts/coffee/floating_coffee.gd:5<br>scripts/levels/outbound_branches.gd:3<br>tests/flow_lab.gd:82<br>tests/flow_slide_test.gd:371<br>tests/overlap_test.tscn:3 |
| [scenes/coffee/floating_coffee.tscn](../scenes/coffee/floating_coffee.tscn) | scenes/levels/floating_test.tscn:3<br>scripts/levels/return_layout.gd:3<br>scripts/systems/game_phase.gd:161<br>tests/return_test.gd:210 |
| [scenes/coffee/golden_bean.tscn](../scenes/coffee/golden_bean.tscn) | scripts/levels/outbound_branches.gd:5<br>scripts/levels/return_layout.gd:53 |
| [scenes/environment/cafe_decor.tscn](../scenes/environment/cafe_decor.tscn) | scenes/main.tscn:13 |
| [scenes/levels/buffer_test.tscn](../scenes/levels/buffer_test.tscn) | tests/buffer_test.gd:8 |
| [scenes/levels/coffee_test.tscn](../scenes/levels/coffee_test.tscn) | tests/coffee_safety_test.gd:11 |
| [scenes/levels/flat_level.tscn](../scenes/levels/flat_level.tscn) | scenes/main.tscn:3<br>tests/caffeine_test.gd:8<br>tests/flat_level_test.gd:8 |
| [scenes/levels/floating_test.tscn](../scenes/levels/floating_test.tscn) | scripts/systems/game_phase.gd:229<br>tests/camera_pitch_test.gd:11<br>tests/return_test.gd:4 |
| [scenes/levels/movement_test.tscn](../scenes/levels/movement_test.tscn) | tests/movement_smoke_test.gd:11 |
| [scenes/levels/slope_level.tscn](../scenes/levels/slope_level.tscn) | scenes/main.tscn:4<br>tests/slope_capture.gd:15 |
| [scenes/main.tscn](../scenes/main.tscn) | scripts/ui/game_shell.gd:3<br>tests/art_review.gd:3<br>tests/art_shapes.gd:4<br>tests/cafe_capture.gd:118<br>tests/checkpoint_visual_test.gd:3<br>tests/coffee_capture.gd:4<br>tests/coffee_distribution_test.gd:3<br>tests/coffee_visual_test.gd:7<br>tests/cup_landmark_test.gd:3<br>tests/disappear_warning_test.gd:6<br>tests/flow_slide_test.gd:6<br>tests/full_return.gd:43<br>tests/liquid_fit.gd:134<br>tests/return_capture.gd:4<br>tests/return_test.gd:3<br>tests/slime_visual_test.gd:6<br>tests/slope_route.gd:63<br>tests/slope_test.gd:6<br>tests/wood_capture.gd:19 |
| [scenes/player/player.tscn](../scenes/player/player.tscn) | scenes/levels/buffer_test.tscn:6<br>scenes/levels/coffee_test.tscn:6<br>scenes/levels/flat_level.tscn:8<br>scenes/levels/floating_test.tscn:4<br>scenes/levels/movement_test.tscn:4<br>tests/flow_lab.gd:51 |
| [scenes/systems/game_phase.tscn](../scenes/systems/game_phase.tscn) | scenes/levels/floating_test.tscn:5<br>scenes/main.tscn:7 |
| [scenes/ui/caffeine_hud.tscn](../scenes/ui/caffeine_hud.tscn) | scenes/levels/flat_level.tscn:12<br>scenes/levels/floating_test.tscn:7 |
| [scenes/ui/debug_hud.tscn](../scenes/ui/debug_hud.tscn) | scenes/levels/buffer_test.tscn:8<br>scenes/levels/coffee_test.tscn:8<br>scenes/levels/flat_level.tscn:10<br>scenes/levels/floating_test.tscn:6 |
| [scenes/ui/main_menu.tscn](../scenes/ui/main_menu.tscn) | project.godot:15<br>tests/branch_capture.gd:16<br>tests/death_transition.gd:3<br>tests/display_test.gd:7<br>tests/environment_release.gd:4<br>tests/game_loop.gd:3<br>tests/out_capture.gd:16<br>tests/player_sfx_test.gd:6 |
| [scenes/ui/results.tscn](../scenes/ui/results.tscn) | scripts/ui/game_shell.gd:4 |
| [scripts/coffee/coffee_foam.gd](../scripts/coffee/coffee_foam.gd) | scenes/coffee/coffee_flow_foam.tscn:3<br>scenes/coffee/coffee_foam.tscn:3<br>scenes/levels/flat_level.tscn:7<br>scenes/levels/slope_level.tscn:8 |
| [scripts/coffee/coffee_mover.gd](../scripts/coffee/coffee_mover.gd) | scenes/coffee/coffee_flow.tscn:4<br>scenes/coffee/coffee_flow_foam.tscn:4 |
| [scripts/coffee/coffee_puddle.gd](../scripts/coffee/coffee_puddle.gd) | scenes/coffee/coffee_flow.tscn:3<br>scenes/coffee/coffee_puddle.tscn:3<br>scenes/levels/buffer_test.tscn:5<br>scenes/levels/coffee_test.tscn:5<br>scenes/levels/flat_level.tscn:5<br>scenes/levels/slope_level.tscn:5 |
| [scripts/coffee/coffee_visuals.gd](../scripts/coffee/coffee_visuals.gd) | resources/coffee/visuals.tres:3<br>scripts/coffee/coffee_puddle.gd:45 |
| [scripts/coffee/floating_coffee.gd](../scripts/coffee/floating_coffee.gd) | scenes/coffee/floating_coffee.tscn:3 |
| [scripts/coffee/golden_bean.gd](../scripts/coffee/golden_bean.gd) | scenes/coffee/golden_bean.tscn:3 |
| [scripts/levels/coffee_distribution.gd](../scripts/levels/coffee_distribution.gd) | scenes/main.tscn:15<br>tests/coffee_distribution_test.gd:4 |
| [scripts/levels/coffee_test.gd](../scripts/levels/coffee_test.gd) | scenes/levels/buffer_test.tscn:3<br>scenes/levels/coffee_test.tscn:3 |
| [scripts/levels/environment_motion.gd](../scripts/levels/environment_motion.gd) | scenes/main.tscn:14 |
| [scripts/levels/flat_level.gd](../scripts/levels/flat_level.gd) | scenes/levels/flat_level.tscn:3 |
| [scripts/levels/floating_test.gd](../scripts/levels/floating_test.gd) | scenes/levels/floating_test.tscn:9 |
| [scripts/levels/movement_test.gd](../scripts/levels/movement_test.gd) | scenes/levels/movement_test.tscn:3 |
| [scripts/levels/outbound_branches.gd](../scripts/levels/outbound_branches.gd) | scenes/main.tscn:9<br>tests/out_capture.gd:3 |
| [scripts/levels/return_layout.gd](../scripts/levels/return_layout.gd) | scenes/main.tscn:6<br>tests/branch_capture.gd:3<br>tests/full_return.gd:18<br>tests/liquid_fit.gd:4 |
| [scripts/levels/slope_level.gd](../scripts/levels/slope_level.gd) | scenes/levels/slope_level.tscn:3 |
| [scripts/player/player.gd](../scripts/player/player.gd) | scenes/levels/buffer_test.tscn:7<br>scenes/levels/coffee_test.tscn:7<br>scenes/levels/flat_level.tscn:9<br>scenes/levels/movement_test.tscn:5<br>scenes/player/player.tscn:3 |
| [scripts/player/player_sfx.gd](../scripts/player/player_sfx.gd) | scenes/player/player.tscn:8 |
| [scripts/player/slime_visual.gd](../scripts/player/slime_visual.gd) | scenes/player/player.tscn:6 |
| [scripts/player/third_person_camera.gd](../scripts/player/third_person_camera.gd) | scenes/player/player.tscn:4 |
| [scripts/systems/caffeine_bar.gd](../scripts/systems/caffeine_bar.gd) | scenes/ui/caffeine_hud.tscn:4 |
| [scripts/systems/caffeine_hud.gd](../scripts/systems/caffeine_hud.gd) | scenes/levels/flat_level.tscn:13<br>scenes/ui/caffeine_hud.tscn:3 |
| [scripts/systems/caffeine_meter.gd](../scripts/systems/caffeine_meter.gd) | scenes/player/player.tscn:5 |
| [scripts/systems/checkpoint_feedback.gd](../scripts/systems/checkpoint_feedback.gd) | scenes/systems/game_phase.tscn:5 |
| [scripts/systems/debug_hud.gd](../scripts/systems/debug_hud.gd) | scenes/levels/buffer_test.tscn:9<br>scenes/levels/coffee_test.tscn:9<br>scenes/levels/flat_level.tscn:11<br>scenes/ui/debug_hud.tscn:3 |
| [scripts/systems/display_manager.gd](../scripts/systems/display_manager.gd) | scenes/ui/main_menu.tscn:4 |
| [scripts/systems/game_phase.gd](../scripts/systems/game_phase.gd) | scenes/systems/game_phase.tscn:3<br>scripts/ui/results.gd:3 |
| [scripts/systems/run_statistics.gd](../scripts/systems/run_statistics.gd) | scripts/systems/game_phase.gd:27<br>scripts/ui/results.gd:6 |
| [scripts/ui/game_shell.gd](../scripts/ui/game_shell.gd) | scenes/ui/main_menu.tscn:3 |
| [scripts/ui/results.gd](../scripts/ui/results.gd) | scenes/ui/results.tscn:3 |

## 内置子资源

| 定义 | 类型 | 资源 ID | 同文件引用行 |
| --- | --- | --- | --- |
| resources/coffee/visuals.tres:5 | StandardMaterial3D | Coffee | 21 |
| resources/coffee/visuals.tres:11 | StandardMaterial3D | Foam | 22 |
| scenes/levels/buffer_test.tscn:11 | StandardMaterial3D | StandardMaterial3D_ne6hv | 38 |
| scenes/levels/buffer_test.tscn:15 | BoxMesh | BoxMesh_43jas | 39 |
| scenes/levels/buffer_test.tscn:24 | Environment | Environment_fgjbo | 116 |
| scenes/levels/coffee_test.tscn:11 | StandardMaterial3D | StandardMaterial3D_wqq2t | 38 |
| scenes/levels/coffee_test.tscn:15 | BoxMesh | BoxMesh_rm6vf | 39 |
| scenes/levels/coffee_test.tscn:24 | Environment | Environment_ifowk | 174 |
| scenes/levels/flat_level.tscn:16 | BoxMesh | BoxMesh_gngcs | 49 |
| scenes/levels/flat_level.tscn:34 | Environment | Environment_fjum0 | 282 |
| scenes/levels/floating_test.tscn:11 | Environment | Sky | 22 |
| scenes/levels/movement_test.tscn:7 | StandardMaterial3D | StandardMaterial3D_s0blp | 128 |
| scenes/levels/movement_test.tscn:11 | BoxMesh | BoxMesh_s2wjp | 129 |
| scenes/levels/movement_test.tscn:17 | StandardMaterial3D | StandardMaterial3D_ecwhf | 138, 148, 158, 168, 178 |
| scenes/levels/movement_test.tscn:21 | BoxMesh | BoxMesh_ddkq2 | 139 |
| scenes/levels/movement_test.tscn:27 | BoxMesh | BoxMesh_2xwjw | 149 |
| scenes/levels/movement_test.tscn:33 | BoxMesh | BoxMesh_igkj5 | 159 |
| scenes/levels/movement_test.tscn:39 | BoxMesh | BoxMesh_87ds6 | 169 |
| scenes/levels/movement_test.tscn:45 | BoxMesh | BoxMesh_lgobx | 179 |
| scenes/levels/movement_test.tscn:51 | StandardMaterial3D | StandardMaterial3D_iyv01 | 188, 198, 208, 218 |
| scenes/levels/movement_test.tscn:55 | BoxMesh | BoxMesh_xdcpq | 189 |
| scenes/levels/movement_test.tscn:61 | BoxMesh | BoxMesh_8rgqr | 199 |
| scenes/levels/movement_test.tscn:67 | BoxMesh | BoxMesh_tu8gf | 209 |
| scenes/levels/movement_test.tscn:73 | BoxMesh | BoxMesh_dm72f | 219 |
| scenes/levels/movement_test.tscn:79 | StandardMaterial3D | StandardMaterial3D_uglhc | 228, 238, 248 |
| scenes/levels/movement_test.tscn:83 | BoxMesh | BoxMesh_ng6c4 | 229 |
| scenes/levels/movement_test.tscn:89 | BoxMesh | BoxMesh_hw501 | 239 |
| scenes/levels/movement_test.tscn:95 | BoxMesh | BoxMesh_kjb81 | 249 |
| scenes/levels/movement_test.tscn:101 | StandardMaterial3D | StandardMaterial3D_syajk | 258 |
| scenes/levels/movement_test.tscn:105 | BoxMesh | BoxMesh_sxk35 | 259 |
| scenes/levels/movement_test.tscn:114 | Environment | Environment_kqvp1 | 283 |
| scenes/levels/slope_level.tscn:12 | BoxMesh | DeckF | 53 |
| scenes/levels/slope_level.tscn:15 | BoxMesh | DeckG | 58 |
| scenes/levels/slope_level.tscn:18 | BoxMesh | DeckH | 63 |
| scenes/levels/slope_level.tscn:21 | BoxMesh | DeckBase | 68 |
| scenes/levels/slope_level.tscn:27 | StandardMaterial3D | Warn | 119, 126, 133, 161, 168, 182, 189, 196, 224, 231, 245, 252, 259, 287, 294, 308, 315, 322, 350, 357, 371, 378, 385, 413, 420, 434, 441, 448, 476, 483, 497, 504, 511, 539, 546, 560, 567, 574, 602, 609, 623, 630, 637, 665, 672, 687, 694, 701, 729, 736, 750, 757, 764, 792, 799, 813, 820, 827, 855, 862, 877, 884, 891, 919, 926, 940, 947, 954, 982, 989 |
| scenes/levels/slope_level.tscn:30 | StandardMaterial3D | Track | 140, 147, 154, 203, 210, 217, 266, 273, 280, 329, 336, 343, 392, 399, 406, 455, 462, 469, 518, 525, 532, 581, 588, 595, 644, 651, 658, 708, 715, 722, 771, 778, 785, 834, 841, 848, 898, 905, 912, 961, 968, 975 |
| scenes/levels/slope_level.tscn:33 | BoxMesh | Mark | 118, 125, 132, 139, 146, 153, 160, 167, 181, 188, 195, 202, 209, 216, 223, 230, 244, 251, 258, 265, 272, 279, 286, 293, 307, 314, 321, 328, 335, 342, 349, 356, 370, 377, 384, 391, 398, 405, 412, 419, 433, 440, 447, 454, 461, 468, 475, 482, 496, 503, 510, 517, 524, 531, 538, 545, 559, 566, 573, 580, 587, 594, 601, 608, 622, 629, 636, 643, 650, 657, 664, 671, 686, 693, 700, 707, 714, 721, 728, 735, 749, 756, 763, 770, 777, 784, 791, 798, 812, 819, 826, 833, 840, 847, 854, 861, 876, 883, 890, 897, 904, 911, 918, 925, 939, 946, 953, 960, 967, 974, 981, 988 |
| scenes/ui/caffeine_hud.tscn:6 | StyleBoxFlat | StyleBoxFlat_panel | 44 |
| scenes/ui/debug_hud.tscn:5 | SystemFont | SystemFont_cjk | 20 |
| scenes/ui/main_menu.tscn:6 | StyleBoxFlat | Button | 24, 26 |
| scenes/ui/main_menu.tscn:13 | StyleBoxFlat | Hover | 25 |
| scenes/ui/main_menu.tscn:20 | Theme | Theme | 45 |
