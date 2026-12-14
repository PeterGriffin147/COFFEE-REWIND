# Coffee Rewind · Post-Jam 美术重制

## 2026-12-15 · 桌面与 UI 整体重制

第一阶段的四件样品已扩展到所有实际游戏实例。当前版本有 23 个运行模型和 25 个可编辑 Blender 文件，包含两份布景。下方第一阶段记录保留用于比较。对应工程为 `F:\GODOT\coffee-rewind-post-jam`。

[主菜单实机](../art_source/renders/cafe/menu.png) · [六组桌面近景](../art_source/renders/cafe/tableware.png) · [游戏中](../art_source/renders/cafe/after_spawn.png) · [斜坡](../art_source/renders/cafe/slope.jpg) · [返程](../art_source/renders/cafe/return.jpg) · [全收集结算](../art_source/renders/cafe/results.png) · [全量引用表](ART_REFERENCES.md)

![赛前与赛后游戏截图](../art_source/renders/cafe/comparison.png)

### 制作和引用清单

下表每个主名均对应 `art_source/blender/<主名>.blend` 和 `assets/models/post_jam/<主名>.glb`。第一阶段已完成的四件沿用。新增 19 个独立模型，逐件从两个方向实际渲染，原图见 [cafe 目录](../art_source/renders/cafe/)。新增模型、程序化贴图和布景由 AI 辅助编写的 Blender 脚本生成。烘焙及建模只使用本项目已有轮廓、关卡尺寸和新建几何体。未加工第三方下载的模型或纹理。

| 资产主名 | 数量与引用 | 制作、复查及验收 |
| --- | --- | --- |
| espresso、espresso_2 至 espresso_7 | 47 块普通液面，含流动平台和检查点。`scripts/coffee/coffee_visuals.gd` | 七种原始落脚轮廓，顶缘向下内收，沿边缘铺收尖亮带。保留原存档覆盖色，去返程全部通过 |
| crema、crema_2 | 11 块泡沫，同一分派脚本 | 各自的 1K 烘焙色图和法线，侧壁分区，保留两块长条泡沫的原尺寸。缩小、预警与消失通过 |
| macchiato、demitasse | 原玩家、起点倾杯及另外 5 只普通杯 | 保留第一阶段动作和杯型，移除普通杯上的旧色板覆盖。起点、接地和失重通过 |
| saucer、spoon | 7 只釉碟、6 支黄铜勺 | 旋转成型卷边、彩釉同心线、曲面勺头和镶嵌装饰 |
| biscuit、chip、croissant | 5 块果酱饼干、5 块巧克力豆饼干、4 只可颂 | 压花波纹、嵌粒、弧形烘烤层。复核落桌与俯视辨识度 |
| chocolate、honey、donut、carton | 4 块带包装巧克力、2 罐蜂蜜、1 只糖霜甜甜圈、1 盒奶 | 压块与纸套、蜂纹、下垂糖衣和折口。陶瓷、食品、黄铜共享 `ceramics.gdshader` 及三份材质，修正 Compatibility 顶点颜色过暗 |
| golden_bean | `scenes/coffee/golden_bean.tscn` 的 10 处收集实例 | 双面弯槽，重新调整朝向并加视觉旋转与上下起伏，仅动子网格，原触发体、条件和位置未变 |
| maple_table、maple_slope | `flat_level.tscn → Table/MapleDeck`、`slope_level.tscn → SlopeSurface/MapleDeck` | 80 m 平地和 F/G/H/坡底连成五段，按行程对齐 UV，圆弧桌沿与双色嵌线。两件共享 `maple.tres` 的 1K 木纹及法线，测过每个接缝与返程退场 |
| morning（仅布景） | `art_source/blender/morning.blend` → `assets/textures/post_jam/morning.png` → `scripts/ui/cafe_theme.gd` | 使用本项目模型布置的 1920 × 1080 Cycles 主菜单画面。界面元素与背景分开，菜单不用实时渲染 3D 布景 |

`scenes/environment/cafe_decor.tscn` 保持原有 19 组、40 处装饰。加上起点杯共 41 / 41 处已换。全部 11 个第三方 GLB、旧木纹三图、色板、金豆贴图均解除正式关卡依赖。旧文件留在源码归档，导出预设排除。原 Godot 图标与音效继续沿用，授权见 [ASSET_CREDITS](ASSET_CREDITS.md)。

### 视觉与 UI

- 检查 Blender 实图后调整了金豆凹槽、竖直道具取景、木纹对比和桌面灯光。实机复查后补上杯碟和糕点顶点色、修正色彩空间，恢复部分小件的接触阴影。平地和斜坡共用暖色天空渐变。
- 主菜单、[帮助](../art_source/renders/cafe/help.png)、[暂停](../art_source/renders/cafe/pause.png)、[设置](../art_source/renders/cafe/settings.png)、退出确认与结算更新为奶油色底、深青按钮、焦糖色焦点环。窄窗口采用居中布局。保留英文、原控件、设置持久化和键鼠操作。
- [HUD](../art_source/renders/cafe/playing.png) 将咖啡因标题、圆角刻度条及数值放在一行，充满时变为亮金色。右上角收集计数和存档提示增加背景。已移除旧金豆的结算署名，历史授权记录仍保留。
- 在 Godot 中打开 [art_review.tscn](../tests/art_review.tscn) 按 F6，空格浏览 15 个机位，Esc 退出。截图来自运行中的主关卡，近景使用测试相机，正式流程仍按原控制方式运行。

### 复现与回归

- 在项目根目录运行 `blender -b --factory-startup -t 8 --python-exit-code 1 -P art_source/scripts/cafe.py -- all`。也可选择 `liquids`、`bakery`、`timber`、`poster`。先保留手工编辑，命令会重写相应的源、GLB 和预览。布景复用第一阶段源文件。`verify.py` 在 Blender 中回读 25 个 blend 和 23 个 GLB，通过有效网格、UV、三角面和贴图检查。`proofs.ps1 -Cafe` 生成实机对照。
- `tests/art_rims.gd` 从归档模型取出原始 128 点环线、AABB 位置和尺寸。`cafe.py` 从 `footprints.json` 写出 `resources/coffee/footprints.gd`，运行时无须再加载旧模型。关闭液体网格压缩，消除了首次导入约 0.14 mm 的可见偏差。三个布局 348 组顶缘指纹无变化，实测显示顶缘偏差 0 m。22,255 条支撑射线差异为零。
- 52 跳主线及三套 69 跳全收集回放均零死亡。装饰测试确认无碰撞体、未挡路，返程漂浮通过。检查点 129 项、返程弧线 99 项、环境 285 项、原四项基础回归与其余动作、音效、预警测试通过。初次错用无窗口模式运行全屏测试，换为独立设置文件及真实窗口后，10 项切换测试和 1 项重启测试均通过。
- 贴桌薄液面仅接收阴影，上浮后恢复投影。虚拟渲染器在销毁改过投影的网格时曾报空材质，现仅图形窗口应用投影设置，重跑未见该错误。平地重挂测试仍有两条既有 owner 警告。

### 本轮性能

[三组交替回放原始数据](../art_source/cafe_performance.json) 使用同机第一阶段工程和新版，沿用相同的 3 号布局、1280 × 720、RTX 4070、Compatibility、关闭垂直同步与固定模拟步长，每轮 12,536 个帧间隔。数据只反映加速回放吞吐。第一阶段对照带有本次工作开始时已有的三项导入压缩设置，内存和早期报告有差异。

| 指标 | 本轮起点 | 完成后 |
| --- | ---: | ---: |
| 平均 FPS | 997.06 | 917.81 |
| 平均帧间隔 / P95 | 1.003 / 1.266 ms | 1.090 / 1.382 ms |
| 静态内存峰值均值 | 101.80 MiB | 104.10 MiB |
| 纹理内存 | 34.86 MiB | 37.98 MiB |
| 平均绘制调用 | 194.72 | 196.99 |
| 每帧图元 | 99,055 | 102,066 |
| 新系列 GLB 三角面合计 | 16,714（4 件） | 69,682（23 件） |
| 新系列外部位图字节 | 1,754,220 | 6,432,384 |
| 单平台 PCK 字节 | 20,076,112（第一阶段存档数据） | 8,896,796 |
| Web / Windows ZIP 同口径估算 | 22,279,120 / 51,149,657 B | 17,267,180 / 46,137,718 B |

两份试导出 PCK 各 183 项，核对 23 个游戏 GLB 全部存在，无旧桌面模型、木纹、旧液体、测试、预览及 Blender 源。ZIP 体积用 `measure.py` 的 `pack` 在内存中测算，沿用原授权文件字节作等口径比较。Windows 试导出程序启动 120 帧通过。尚未在浏览器或低配机上实玩，未打包正式发行版、上传或覆盖比赛压缩包。

---

## 历史记录 · 四件样品阶段

**v1.1.0 Post-Jam Edition 预览 · 2026-12-14 至 15 · 第一阶段待美术确认**

先看角色轮廓、咖啡与奶泡的区分、陶杯彩绘的密度。四个样件已经放进原关卡。画面中的木纹、背景、其他餐具、金豆与界面仍是原版，暂不据此判断最终环境风格。

[Blender 四视角总览](../art_source/renders/turntables.png) · [Godot 同机位对照](../art_source/renders/compare.png) · [逐文件引用与三角面](ART_REFERENCES.md) · [授权记录](ASSET_CREDITS.md) · [性能原始数据](../art_source/measurements.json)

![四件样品的 Blender 合照](../art_source/renders/style.png)

## 1　如何检查这一版

在 `post-jam/art-overhaul` 工作树打开 `project.godot`。F5 启动原英文主菜单，选择 START GAME 即可正常游玩。打开 [art_review.tscn](../tests/art_review.tscn) 按 F6，可按空格逐镜查看，Esc 退出。共九个镜头，已用输入事件逐个验证切换。查看器与正式流程隔离。

![真实引擎画面，左侧为 v1.0 本地快照，右侧为本次样件](../art_source/renders/compare.png)

| 镜头 | 原版实机 | 样件实机 | 核对内容 |
| --- | --- | --- | --- |
| 开局 | [原图](../art_source/renders/before_spawn.png) | [原图](../art_source/renders/after_spawn.png) | 原相机、UI、起点杯、第一跳视线。橙金是已激活检查点色 |
| 杯口 | [原图](../art_source/renders/before_cup.png) | [原图](../art_source/renders/after_cup.png) | 内壁、釉边与溢出点 |
| 正面 | [原图](../art_source/renders/before_face.png) | [原图](../art_source/renders/after_face.png) | 笑线、双高光、贴地软边 |
| D4 | [原图](../art_source/renders/before_coffee.png) | [原图](../art_source/renders/after_coffee.png) | 深烘色液面、边缘弧光与角色分离 |
| 背面 | [原图](../art_source/renders/before_back.png) | [原图](../art_source/renders/after_back.png) | 常用追尾视角的奶心标记 |
| C1 | [原图](../art_source/renders/before_foam.png) | [原图](../art_source/renders/after_foam.png) | 大小泡、留白与脚底对比 |
| 泡沫缩小 | [原图](../art_source/renders/before_warning.png) | [原图](../art_source/renders/after_warning.png) | 预警时刻的可见范围，闪烁节奏另有时序测试 |
| 返程咖啡 | [原图](../art_source/renders/before_return.png) | [原图](../art_source/renders/after_return.png) | 下腹体积与上缘位置 |
| 返程泡沫 | [原图](../art_source/renders/before_float_foam.png) | [原图](../art_source/renders/after_float_foam.png) | 气泡与侧壁分界、漂浮环境 |

两列均为 Godot 4.7.2 Compatibility 实时视口的 1280 × 720 PNG，固定种子 3。原版从受保护的源码快照建立隔离副本，加入相同的拍摄脚本。除开局外，查看器在运行中移动相机、隐藏 HUD、定位角色或触发返程，并在取景时冻结世界。大合照用 Blender 独立布光及陈列比例，游戏镜头保持原关卡尺寸。对照板只缩放排版。

### 版本保护

- 初始 `main` 尚无提交与发布标签，原目录有 443 个索引条目，其中 34 个暂存后又有修改，另有 224 个未跟踪文件。使用独立临时索引取工作区当前内容，保存 667 个源文件的本地快照 `jam-v1.0.0-local`（`969921f156caecbd646425c118fe3305a8818bba`）。原索引和工作文件均留在原目录，未清理或重置。
- 从快照新建 `post-jam/art-overhaul` 独立 worktree。原目录 `release/` 按既有规则不进入 Git。原发布包另以 SHA-256 核对，未改写、未上传，也未将本地快照认定为线上版本。核查依据见 [v1.0 记录](release/RELEASE_CHECK.md)。
- 项目版本改为 `1.1.0`，Windows 预设版本字段为 `1.1.0.0`。保留 `gl_compatibility`、英文菜单入口、Input Map、物理引擎与所有游戏参数。`art_source/.gdignore` 及两个导出预设排除开发资源。原有 `build/`、`release/`、`.godot/` 不入库。
- 第一阶段交付四件样品和审计。第二阶段的成套咖啡轮廓、金豆、角色动画细化，第三阶段的木桌与餐具，第四阶段的光效和 UI，第五阶段的清理和全平台验收均未启动。

## 2　美术规范与本轮制作

| 项目 | 共用规范 | 本轮落地 |
| --- | --- | --- |
| 色彩 | 暖中性色主导。深烘 `#673224` 做落点，栗棕 `#9B5035` 做角色，燕麦 `#D1B894` 做易消失表面 | 陶瓷用奶油白、深青和陶红（`#FFE9C6`、`#2C635F`、`#BE5B40`），金色优先留给收集与存档提示。色值为制作色样，运行时另有光照校色 |
| 形体 | 先让俯视轮廓和低视角重心清晰。大曲面连续，接地处压平，局部用一条窄亮边读出厚度 | 角色脚沿有数个不对称软瓣，杯耳在接合处变厚，液体以原轮廓为最外圈向下内收 |
| 倒角 | 以物体尺度决定宽度。陶瓷口沿用约半壁厚的圆角，握柄用椭圆截面，接缝处平滑过渡 | 杯口由多圈剖面卷边，手柄 12 边截面。液面顶边沿用 128 点，不在安全范围外增加可见铺展 |
| 比例 | 1 Godot 单位为 1 m，脚底为角色原点。倾杯高约 4 至 5 个静止角色。常规装饰不能挡住跳向下一块的视线 | 开局角色实测 0.559 m，倒杯高 2.615 m，比值 4.68。四个接触点距桌面最多 0.000030 m |
| 表面 | 不透明为主。角色比咖啡更亮，泡沫更漫反射，陶瓷靠高光与釉面纹样区分 | Godot 粗糙度依次为 0.24、0.33、0.59、0.34。只用 StandardMaterial3D、顶点色及烘焙纹理。无透明叠层、真实流体或新增自定义 Shader |
| 预算 | 重复小件优先单网格、单材质，主角细节可拆材质。纹理优先 1K，复杂节点在建模端烘焙 | 4 个单网格，5 / 2 / 1 / 1 个材质槽，三张 1024² 贴图。咖啡高光单占一个槽，扩展到全关前需复测批次成本 |

### 可编辑源文件与交付件

| 样件 | 源文件 | 运行模型 | Godot 主材质 | 旧 → 新三角面 | 验收状态 |
| --- | --- | --- | --- | ---: | --- |
| Macchiato 栗子史莱姆 | [blend](../art_source/blender/macchiato.blend) | [GLB](../assets/models/post_jam/macchiato.glb) | [栗棕果冻](../assets/materials/post_jam/macchiato.tres) | 2,880 → 7,006 | 已回读、实机通过，待确认造型 |
| Espresso 深烘咖啡 | [blend](../art_source/blender/espresso.blend) | [GLB](../assets/models/post_jam/espresso.glb) | [深烘](../assets/materials/post_jam/espresso.tres) | 1,276 → 3,424 | 顶缘与支撑通过，待确认高光强度 |
| Crema 燕麦奶泡 | [blend](../art_source/blender/crema.blend) | [GLB](../assets/models/post_jam/crema.glb) | [泡沫](../assets/materials/post_jam/crema.tres) | 7,932 → 2,044 | 缩小、预警通过，待确认气泡大小 |
| Demitasse 彩釉杯 | [blend](../art_source/blender/demitasse.blend) | [GLB](../assets/models/post_jam/demitasse.glb) | [釉面](../assets/materials/post_jam/demitasse.tres) | 112 → 4,240 | 起点和返程通过，待确认装饰密度 |

[合照布景 studio.blend](../art_source/blender/studio.blend) 包含四件样品、灯光和摄影机，仅供查看。每件模型单独保存四个角度，原图文件为 `art_source/renders/模型名_1.png` 至 `_4.png`。

![四件模型的多角度实渲](../art_source/renders/turntables.png)

### 渲染复查与迭代

1. [早期试渲](../art_source/renders/first_pass.png) 中角色偏橙，泡沫近似焦糖，顶光压掉了浅色纹理。调整光色和曝光，压深角色与液体，降低泡沫暖黄饱和度，保留眼睛与背部心形标记的亮度。
2. 角色用连续环线塑形，偏心顶部收成一滴上翘的咖啡，眼睛、腮红、笑线顺着曲面排布。保持原 `Slime` 节点朝向、脚底原点及原动画控制器。没有附着骨骼或形态键，现有动作仍是程序化形变。
3. 咖啡底面逐圈平滑，外沿加收尖弧光。奶泡按多档半径与最小间距分布，中部减少密集气泡，烘焙颜色和切线法线。侧壁独立 UV 条带避免返程加厚时气泡拉成长线。没有添加气泡实体或额外碰撞。
4. 杯子从独立旋转剖面、空腔和曲线杯耳建起。双面咖啡枝叶纹、杯底釉圈及内壁渐变烘焙到一张 UV 图。按原倾倒姿态调整卷口和圈足，复测四点接触和杯口溢出。未导入或改造第三方杯子网格。
5. 在原关卡日光下重新校正主材质。导入器外置主材质用于保留顶点色、法线与反光强度，次级眼睛、腮红及边光保留 GLB 材质。最终回读检查了四份源模型、四个 GLB、合照源文件，贴图已打包，UV 有效，单件源文件和 GLB 的三角面一致。


## 3　美术资源审计

[逐文件索引](ART_REFERENCES.md) 记录每个文件的实际行号、场景节点、内嵌材质、贴图槽与使用位置。本节记录来源、风险及处置。静态扫描覆盖项目根文件、`assets`、`resources`、`scenes`、`scripts`、`tests` 和 `art_source/blender`，再核对 GLB JSON、导入器映射、动态分配和实际导出目录。原版 `docs` 下 122 张 PNG、104 张 JPG 是项目过程记录，保留归档，不作游戏贴图使用。发布包、缓存、开发预览与测试截图不计入运行资产。

原版 21 个 GLB，包括 2 个项目方提供的模型、8 个基于项目模型的脚本衍生物、11 个第三方模型。另有 7 张独立位图及 1 个外部标志。样件新增 4 GLB、4 个单件 blend、1 个布景 blend、4 份外部 Godot 材质和 3 张由 GLB 提取的 1K 位图。没有新下载素材。美术确认前所有原文件保留。

### 3.1　项目原件与脚本衍生物

`assets/materials/` 下表中每一个编号均同时有 `.blend` 和 `.glb`，前者为编辑源，不由场景加载。`assets/player/` 同理。项目原件的归类依据是历史进度与作者提供记录，未独立核验手工制作的全过程。脚本衍生物依据 [12 月 12 日记录](PROGRESS.md) 单独归类，不能标为纯手工。下表均不属于已知第三方免费模型。

| 路径（两种扩展名） | 运行引用及种子 3 / 4 / 7 下的实例数 | 现状与替换方案 | 制作与验收 |
| --- | --- | --- | --- |
| `assets/player/slime` | 原 `scenes/player/player.tscn → VisualRoot/SlimeVisual/Slime`，现已换模 | 项目方原件，半球带两眼，背面缺乏特征。新做软瓣、笑脸和背部奶心 | 模型试装通过，旧件无直接引用，留档 |
| `assets/materials/coffee1` | `scripts/coffee/coffee_visuals.gd → COFFEE`，15 / 15 / 15 | 项目方原件，面平、过亮。保留顶缘与水平尺寸基准，显示 Espresso | 已试装，包含固定落点，旧 GLB 仍必需 |
| `assets/materials/coffee2` | 同文件 `VARIANTS[1]`，7 / 3 / 5 | 脚本衍生。轮廓变化但缺少弯月面，按 2 号顶缘重建液边 | 保留网格，共用新底色，待第二阶段 |
| `assets/materials/coffee3` | `VARIANTS[2]`，6 / 3 / 7 | 脚本衍生。上沿与侧壁反差不足，按 3 号顶缘重做渐变 | 同上 |
| `assets/materials/coffee4` | `VARIANTS[3]`，3 / 4 / 7 | 脚本衍生。投影与底面过渡生硬，按 4 号顶缘重做下腹 | 同上 |
| `assets/materials/coffee5` | `VARIANTS[4]`，5 / 7 / 6 | 脚本衍生。远距亮边不清，按 5 号环线重排短高光 | 同上 |
| `assets/materials/coffee6` | `VARIANTS[5]`，4 / 6 / 3 | 脚本衍生。转折缺少液体厚度，沿 6 号顶缘控制内收 | 同上 |
| `assets/materials/coffee7` | `VARIANTS[6]`，7 / 9 / 4 | 脚本衍生。多处共用单色，按 7 号顶缘重做薄厚变化 | 同上 |
| `assets/materials/foam1` | `MILK`，9 / 9 / 9 | 脚本衍生。近乎纯白，难辨泡沫，改用奶色气泡烘焙 | 已试装 Crema，旧件仍提供范围 |
| `assets/materials/foam2` | `CREAM`，2 / 2 / 2，C3_Foam5、D3_Foam3 | 脚本衍生。偏白且无气泡，需按 2 号轮廓另做 | 保留原件，待第二阶段 |

关卡分配由 `scripts/levels/coffee_distribution.gd` 选种，`coffee_visuals.gd` 的 `model()` 按平台 ID 和种子选择。主线、支线和回程共用映射。`scripts/player/slime_visual.gd` 还会从 COFFEE、MILK、CREAM 取死亡液池轮廓并覆写身体材质。若后续清理旧件，必须先迁移这些引用和原始水平包围盒。新样件覆盖 24 / 58 个平台，剩余 32 个普通平台与 2 个泡沫平台的网格未重做。

### 3.2　第三方免费模型与图像

**第三方桌面装饰已换 1 / 41 处，完全解除依赖的第三方模型为 0 / 11 个文件。** 旧杯仍用于 5 个普通实例，另外 9 个餐具、食品模型和金豆仍在游戏内。木材、色板、金豆贴图与引擎图标尚未移除。没有根据文件名认定任何资产可删。

以下目录为 `assets/models/environment/kenney_food_kit/`，均为 Kenney Food Kit 2.0 免费素材，CC0。除起点外统一由 `scenes/environment/cafe_decor.tscn` 的同名 ExtResource 创建，40 个实例分在 19 组，具体父节点和行号见引用索引。`scripts/levels/environment_motion.gd` 控制漂浮。重制时沿用原姿态、视觉中心及避让范围，独立建模。

| 文件 | 现存用途 | 可见问题与计划 | 状态 |
| --- | --- | --- | --- |
| `cup.glb` | 外围空杯 ×5，原另有 `scenes/main.tscn → TippedCup` | 直折杯耳、八角口沿。起点改为彩绘厚釉杯，外围用简化同系款 | 仅起点通过，5 处待第三阶段 |
| `cup-saucer.glb` | 碟 ×7 | 外圈棱角大，重做浅凹、卷边与细釉线 | 保留，待第三阶段 |
| `utensil-spoon.glb` | 咖啡勺 ×6 | 碗部扁平，改连续弯柄和柔亮金属 | 同上 |
| `cookie.glb` | 饼干 ×5 | 边缘规整，重做略不规则烘烤边 | 同上 |
| `cookie-chocolate.glb` | 巧克力饼干 ×5 | 色块割裂，把巧克力粒融入饼面 | 同上 |
| `croissant.glb` | 可颂 ×4 | 硬折分段，使用少量宽面弧形酥层 | 同上 |
| `chocolate-wrapper.glb` | 带包装的巧克力 ×4 | 紫色包装抢眼，降低饱和度，改圆角纸折 | 同上 |
| `honey.glb` | 蜂蜜罐 ×2 | 罐肩生硬、黄调与金豆接近，重做圆肩与深琥珀色 | 同上 |
| `donut-chocolate.glb` | 甜甜圈 ×1 | 糖霜截面突兀，改柔软滴边 | 同上 |
| `carton-small.glb` | 小饮品纸盒 ×1 | 锐角明显，改压痕、封口和同色系包装 | 同上 |
| `Textures/colormap.png` | 10 个 GLB 的 `images[0]` 和 `resources/environment/cafe_tableware.tres` | 512² 共用色板限制釉面细节。待所有依赖换完后移除 | 仍在使用 |

未发现独立的奶壶、糖罐、方糖或餐巾纸模型。蜂蜜罐及纸盒按文件实际内容列出。上述缺项后续如需增加，单独作为新设计评估。

| 其他文件 | 来源与实际引用 | 问题、处理及状态 |
| --- | --- | --- |
| `assets/materials/coffee_bean_-_pbr.glb` | 第三方免费，fervinas，Sketchfab，CC BY 4.0。`scenes/coffee/golden_bean.tscn` → `scripts/coffee/golden_bean.gd`。`outbound_branches.gd` 与 `return_layout.gd` 创建，英文结算页署名 | 写实模型被统一金色覆盖，沟槽在远景弱。第二阶段重做金属豆、凹槽和悬浮反馈。保留全部 10 个收集点与署名 |
| `assets/materials/coffee_bean_-_pbr_0.png` | 同一第三方 GLB 的 `baseColorTexture`，槽 0 | 原底色被覆盖，随金豆替换，仍保留 |
| `assets/materials/coffee_bean_-_pbr_1.png` | 同上，`metallicRoughnessTexture`，槽 1 | 当前金色用常量，后续精简，仍保留 |
| `assets/materials/coffee_bean_-_pbr_2.png` | 同上，`normalTexture`，槽 2 | 约 3 MB 写实纹理，改用建模凹槽，仍保留 |
| `assets/textures/environment/wood/wood_table_diff_1k.jpg` | 第三方免费，Poly Haven / Dimitrios Savva，CC0。下述两份木材质的 albedo | 木纹写实且重复抢眼，第三阶段重做低对比暖木纹，未动 |
| `assets/textures/environment/wood/wood_table_nor_gl_1k.jpg` | 同源，两个材质的 normal | 细纹密度高，改用烘焙浅浮雕，未动 |
| `assets/textures/environment/wood/wood_table_rough_1k.jpg` | 同源，两个材质的 roughness | 反光破碎，改较缓和的粗糙度带，未动 |
| `icon.svg` | Godot 标志，Andrea Calabró，CC BY 4.0，`project.godot → config/icon` | 通用引擎标识，第四阶段再做作品标志。现阶段保留授权说明 |

### 3.3　新资源的实际引用

以下均为本轮 AI 辅助 Blender 脚本制作，无第三方下载输入。液体复用了项目原有的安全轮廓坐标。文件主名与第 2 节交付表一一对应，`assets/models/post_jam/*.glb.import` 将主材质映射到 `assets/materials/post_jam/*.tres`。每个模型在 Godot 里都已实拍，风格尚待确认。

| 主名或贴图路径 | 实际引用 | 剩余限制 |
| --- | --- | --- |
| `macchiato` | `scenes/player/player.tscn` 第 7、31 行，身体表面 0 亦供死亡池使用 | 眼、腮红与身体一起变形，暂无独立表情轨 |
| `espresso` | `scripts/coffee/coffee_visuals.gd → PILOT_MESHES[COFFEE]`，材质槽 0 供其余六种普通模板共用 | 高光随模型固定，当前仅一个模板有独立弧光 |
| `crema` | 同文件 `PILOT_MESHES[MILK]` | 泡纹固定，返程侧壁为渐变 |
| `demitasse` | `scenes/main.tscn → TippedCup/cup` | 远处实例未套用，不能据此估算整套餐具性能 |
| `assets/models/post_jam/crema_CremaTint.png` | `crema.tres → albedo_texture` | 预烘焙泡膜和浅色反光，待复查远距采样 |
| `assets/models/post_jam/crema_CremaRelief.png` | `crema.tres → normal_texture` | 切线法线，建议后续在低端 Web 评估精度和开销 |
| `assets/models/post_jam/demitasse_KilnTransfer.png` | `demitasse.tres → albedo_texture` | 单 UV 图集含内壁及釉彩，近看可见固定色阶 |

三张 PNG 由 Godot 从 GLB 提取，保留在模型同目录以保持导入路径稳定。对应的 blend 和 GLB 都内嵌所需图像，项目内无运行时 Blender 依赖。

### 3.4　材质、Shader、动画与画面系统

以下均为项目内 Godot 配置、脚本或内置资源。来源中含外部贴图的条目在 3.2 节另列。没有独立 `.gdshader`、`.gdshaderinc`、`.anim`、`.animlib` 文件，25 个运行模型均无内嵌动画片段。程序化变化由下列脚本驱动。

| 路径及引用 | 现状、问题与后续方案 | 状态 |
| --- | --- | --- |
| `resources/coffee/visuals.tres` → `scripts/coffee/coffee_visuals.gd` | `scenes/coffee/coffee_puddle.tscn`、`coffee_foam.tscn`、`coffee_flow.tscn`、`coffee_flow_foam.tscn` 与角色融化共用。Coffee / Foam 是备用纯色材质，缺体积信息 | 保留后备。仅增加两种显示网格和原轮廓缓存 |
| `scripts/coffee/coffee_puddle.gd` | 动态生成备用网格、白色轮廓及青色缓冲线，逐表面复制材质做 2 / 4 / 6 Hz 消失预警。增加液体 Shader 前必须保证预警材质分支仍工作 | 不动闪烁、时间和调试线，第四阶段再评估 |
| `scripts/coffee/coffee_foam.gd`、`coffee_mover.gd`、`floating_coffee.gd` 及 `scenes/coffee/floating_coffee.tscn` | 缩小、流动和悬浮靠时序和位移，视觉动势较弱。后续仅叠加表面表现 | 原逻辑回归通过 |
| `scripts/player/slime_visual.gd` → `scenes/player/player.tscn` | 11 状态，含待机、移动、起跳、上升、下落、着陆、死亡、复生、低重力、蓄力和充满。可选动画库与融化轨未绑定，目前为整体形变 | 原驱动接入新身体。细化表情与独立动作留第二阶段 |
| `scripts/coffee/golden_bean.gd` → `GoldenBean` | 运行时创建 `#FFB019` 金色发光材质与初始旋转。当前静态姿态较强，缺持续悬浮细节 | 仍用原件，第二阶段处理 |
| `scripts/systems/checkpoint_feedback.gd` → `GamePhase/Overlay/CheckpointSaved` | 材质副本以 `#B86B36` 和 `#D99B48` 区分候选和激活，文字淡出。新顶点色影响最终明度，后续加强激活识别 | 保留配色与机制，测试通过 |
| `resources/environment/cafe_tableware.tres` | 9 份 `.glb.import` 外置映射和 5 个普通杯实例覆盖。共用 Kenney 色板，粗糙度 0.62 难区分材质 | 第三阶段按陶瓷、金属、烘焙物分组替换 |
| `resources/environment/wood_table.tres` | `scenes/levels/flat_level.tscn → Table` 与 `slope_level.tscn → DeckH / DeckBase`。侧面与桌面共用原图，边缘硬 | 第三阶段仅重做渲染网格、侧面与纹理 |
| `resources/environment/wood_table_fg.tres` | `slope_level.tscn → DeckF / DeckG`。纹理靠 UV 偏移衔接，坡折明显 | 与平面统一纹理方向，保留坡度和碰撞 |
| `scenes/levels/flat_level.tscn → Sun / WorldEnvironment` | 原平行光、阴影及纯色环境，去返程色调接近 | 目前用作对照。第四阶段再做暖光与返程氛围 |
| `scenes/levels/slope_level.tscn → Warn / Track / Mark` | 112 个旧提示网格默认隐藏。测试入口仍可能检查可见性 | 保留历史配置，第五阶段再核依赖 |
| `scenes/main.tscn → EnvironmentMotion`、`scripts/levels/environment_motion.gd`、`scripts/systems/game_phase.gd` | 桌面退场、相机、道具漂浮与 3 秒转换共用，缺少分阶段光色过渡 | 新杯继续按原轨迹上浮，原时序不动 |
| `scripts/levels/return_layout.gd → FINISH` | 运行时 Label3D、BoxMesh、金色 StandardMaterial3D，文字与终点标记较简洁 | 第四阶段统一层级，保留位置与通关条件 |
| `scenes/levels/buffer_test.tscn`、`coffee_test.tscn`、`movement_test.tscn`、`floating_test.tscn` | 纯色材质、基础网格和测试环境供判定验证 | 留作测试，内嵌项见引用索引。四个场景均匹配导出排除规则 |

### 3.5　UI、声音与字体

| 路径及实际使用位置 | 来源、问题与计划 | 状态 |
| --- | --- | --- |
| `scenes/ui/main_menu.tscn`、`scripts/ui/game_shell.gd` | 项目内 Theme、Button、Hover 和动态面板。菜单、帮助、暂停、设置、退出确认的间距和层级分散 | 第四阶段统一圆角、排版、焦点及过渡，保持英文与功能 |
| `scenes/ui/caffeine_hud.tscn` → `FlatLevel/CaffeineHud` | `scripts/systems/caffeine_hud.gd`、`caffeine_bar.gd`、`caffeine_meter.gd`。内置面板及代码绘制，满值辨识可加强 | 第四阶段仅改显示 |
| `scenes/systems/game_phase.tscn → Overlay/Prompt、Beans、CheckpointSaved` | 项目脚本刷新右上角收集数、提示与存档淡出，各标签样式不够统一 | 保持原信息，第四阶段处理 |
| `scenes/ui/results.tscn` → `scripts/ui/results.gd` | 菜单壳实例化，`scripts/systems/run_statistics.gd` 提供统计。文本层级与素材署名需兼顾 | 第四阶段调整，金豆替换前保留原署名 |
| `scenes/ui/debug_hud.tscn`、`scripts/systems/debug_hud.gd` | 平地及测试地图调试信息，含 SystemFont 本地字体候选；开发用途 | 保留，不作为玩家 UI 重制 |
| `assets/audio/slime_jump.ogg` | 第三方免费，Kenney Interface Sounds，`drop_004.ogg`，CC0 | `scenes/player/player.tscn → PlayerSfx/Jump`，本轮保留 |
| `assets/audio/slime_land.ogg` | 第三方免费，rubberduck，`splash_10.ogg`，CC0 | `PlayerSfx/Land`，本轮保留 |
| `scripts/player/player_sfx.gd`、`default_bus_layout.tres` | 项目内播放与 SFX → Master 总线 | 机制回归通过，不评判音色 |
| 音乐与字体 | 没有独立 BGM 或打包的第三方字体。正常界面使用引擎字体，调试字体候选为微软雅黑、Noto Sans CJK SC 和 Segoe UI | 本轮不替换，预览排版只用本机字体，不附带字库 |

## 4　玩法与测试证据

`scripts/coffee/coffee_visuals.gd` 只在两种模板命中时换显示网格，缓存旧网格的有序顶缘和 XZ 包围盒。厚度按新模型的 Y 轴尺寸归一化。其余普通液体的面积校准仍使用旧基准，角度和系数未改。这样能让旧判定、去程壁厚、返程厚度与新网格同时匹配。保留脚底中心实际接地、世界距离 0.20 m 缓冲、原支撑、泡沫整节点缩小和消失、流速、跳跃与重力。未更改任何碰撞体或安全面积。

| 检查 | 样件结果 |
| --- | --- |
| [art_shapes](../tests/art_shapes.gd) 与 [原版指纹](../tests/art_shapes.json) | 每块取有序 128 点，种子 3、4、7 × 去返程 × 58 块，共 348 组 SHA-256，变化 0 组。另逐点匹配可见顶缘，最大实测偏差 0.0 m，阈值 0.0001 m |
| `liquid_fit` | 在隔离副本跑三次，7,416 / 7,421 / 7,418 条支撑射线，共 22,255 条，差异 0。含凸包内应留空的 362 条。52 块缩至原 XZ 的 0.8，6 块受保护，返程厚度 0.22 × 3 m |
| 核心回归 | `flat_level_test` 17、`buffer_test` 15、`coffee_safety_test` 17、`movement_smoke_test` 31 项全部通过 |
| 材质与角色 | `slime_visual_test` 15、`caffeine_test` 13、`disappear_warning_test` 8 项通过。`coffee_visual_test` 覆盖 4 次循环、150 帧缩小与恢复。`player_sfx_test`、`death_transition` 通过 |
| 布局与道具 | `coffee_distribution_test` 最大相对面积误差约 2.46 × 10⁻⁷。`flow_slide_test` 9、`slope_test` 34、`return_test` 99、`checkpoint_visual_test` 129、`cup_landmark_test` 18、`environment_release` 285 项均通过 |
| 主线与支线 | 三种布局均完成 52 跳主线和 69 跳全收集。每次 0 死亡、1 次测试重置，收集路线 10 / 10。`cafe_route_test` 每布局记录 19,147 帧，装饰与路线、相机无相交报告，最近距离约 2.329 m。验证结算、重开与计数清零 |
| 实机与导出 | 源项目正常启动，9 组实拍，预览键盘切换通过。Web / Windows 试导出成功，Windows 导出程序在 Compatibility 下启动 120 帧后正常退出。完整路线在 Godot 工程内执行 |

已知异常与边界保留在记录中。

- 初次有窗口回放中，样件前两次通过，第三次在返程 E3 至 D4 之间坠落。该次未完成，未列入性能均值。仅给 `tests/art_route.gd` 增加鼠标事件隔离后，两版交替复测六次全部通过。首次失败原因未证实，真实鼠标操作还需人工试玩。
- `flat_level_test` 仍有两条既有重挂测试节点的 owner 警告。快速退出预警测试时两版都曾有音频释放提示，已让 `tests/disappear_warning_test.gd` 复用现有测试清理函数，断言和正式音频逻辑均未改变。
- 未在浏览器、低端硬件或其他显卡上实测，未做长期内存测试、人工全程手感验收或最终发行核验。旧模型仍可能随全资源预设进入包内。

## 5　性能与打包

**同机回放平均帧时间增加 0.023 ms，平均绘制调用增加 33.29，纹理内存增加约 12 MiB。** 批量重做前优先试验把弧光合入同一表面、精简角色小色块材质，并比较缩小泡沫纹理后的远距闪烁。这些优化尚未实施。

测试使用 Windows，Godot 4.7.2 Steam，Compatibility / OpenGL 3.3，RTX 4070，驱动 560.94，1280 × 720 窗口。禁用垂直同步，Dummy 音频，固定每步 1/60 秒，种子 3，原版和样件交替跑三对。`tests/art_route.gd` 使用真实菜单和 52 跳输入回放，到达 COMPLETED 时结束采样。每次取 12,536 个 `frame_post_draw` 间隔，按墙钟时间计算渲染吞吐。固定模拟步长让回放加速，表内 FPS 不能用来预测浏览器或锁帧游玩的帧率。

| 指标 | v1.0 本地源码 | v1.1 样件 | 口径 |
| --- | ---: | ---: | --- |
| 吞吐帧率 | 969.15 fps | 947.62 fps | 三次平均，约 −2.22% |
| 平均帧时间 | 1.032 ms | 1.055 ms | 帧间隔 |
| P95 帧时间 | 1.305 ms | 1.335 ms | 各次第 95 百分位再平均 |
| Godot 静态内存 | 101.60 MiB | 101.80 MiB | 每 30 帧采样，每次峰值再平均，非操作系统进程驻留量 |
| 纹理内存 | 32.19 MiB | 44.19 MiB | 同上，`RENDER_TEXTURE_MEM_USED` |
| 绘制调用 / 帧 | 161.44 | 194.72 | 含界面和环境 |
| 绘制图元 / 帧 | 95,549 | 99,055 | 引擎报告的 primitives |
| 四份对照模型 | 12,200 三角面 | 16,714 三角面 | 各 GLB 计一次，未计 LOD 与实例 |
| 资产库全部 GLB | 71,124 三角面 | 87,838 三角面 | 21 → 25 个，旧文件全部保留 |
| `assets` 内独立位图 | 6,964,353 B | 8,718,573 B | 7 → 10 张，不重复计 GLB 内嵌图和导入缓存 |
| Web / Windows 单个 PCK | 17,797,272 B | 20,076,112 B | 160 → 182 条目录项 |
| Web ZIP 同压缩口径 | 20,309,499 B | 22,279,120 B | 14 文件 |
| Windows ZIP 同压缩口径 | 49,180,037 B | 51,149,657 B | 6 文件 |

[测量脚本](../art_source/scripts/measure.py) 使用两次实际试导出结果和现有 ZIP 成员。为隔离压缩差异，在内存中将原文件集与替换运行文件后的文件集都按 DEFLATE 6 压缩，保持历史说明文件字节相同。数字仅作体积对照，未生成可分发的新 ZIP。正式打包前须更新发行说明、授权和 AI 使用说明。两份新 PCK 均含四个样件及三张纹理，目录中无 `art_source/`、`.blend`、`tests/`、`docs/`、开发脚本和构建目录。

| 未改写的原包 | 实际字节 | 已复核 SHA-256 |
| --- | ---: | --- |
| `release/Coffee_Rewind_v1.0_Web.zip` | 20,172,671 | `c952639c37343c4b5a8e9809962a33071c447401be4534d7b22b32f3d1d724e8` |
| `release/Coffee_Rewind_v1.0_Windows.zip` | 48,824,561 | `3c58aad05b32db8ccd9cb928b7457dfc1953ebe99a4ff4fe74f483f05925238b` |

## 6　复现流程

在独立工作树根目录执行。建模用 Blender 5.3.1 自带 bpy、mathutils、NumPy 及 glTF 导出器，渲染用 Cycles。辅助清单和测量使用 Python 标准库，拼版使用 Windows PowerShell 与 System.Drawing。游戏运行不依赖这些工具。

```powershell
$godot = 'F:/SteamLibrary/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe'
$blender = 'F:/Blender/blender.exe'
& $godot --headless --path . --import

# 只读检查现有源文件及 GLB
& $blender -b --factory-startup -t 8 --python-exit-code 1 -P art_source/scripts/verify.py
python -B art_source/scripts/mesh_stats.py

# 只使用原始顶缘时，直接复用已保存的 rims.json
# 如需重新从旧 GLB 采样，运行下面一行，会重写 rims.json
# & $godot --headless --path . --script res://tests/art_rims.gd

# 重开单件源文件渲染四视图并重组布景
& $blender -b --factory-startup -t 8 --python-exit-code 1 -P art_source/scripts/atelier.py -- review

# 导入并复核可见顶缘及玩法指纹
& $godot --headless --path . --import
& $godot --headless --path . --fixed-fps 60 res://tests/art_shapes.tscn
& $godot --path . --windowed --resolution 1280x720 --fixed-fps 60 res://tests/art_review.tscn -- --after
& ./art_source/scripts/proofs.ps1
python -B art_source/scripts/inventory.py
```

[atelier.py](../art_source/scripts/atelier.py) 的 `review` 会重写预览和合照布景，保留四个单件源文件。**`draft`、`build`、`final` 都会重写相应的单件 blend 和 GLB，先另存手工修改。** `draft` 将试渲放在 `build/art_qa/`，`build` 只建模导出，`final` 还输出全尺寸渲染。例如 `-- final crema group` 重做奶泡并从四份源文件合成布景。`first_pass.png` 保留了首轮样貌，不随当前脚本重写。

原版对照需以 `jam-v1.0.0-local` 建立另一份隔离副本，复制 `art_review.gd/.tscn`、`art_route.gd/.tscn` 与 `art_shapes.gd/.tscn` 到其 `tests/`，创建 `art_source/.gdignore` 和空的 `art_source/renders/` 目录，导入后使用 `-- --before` 拍摄。仅在隔离原版无指纹文件时，才可对 `art_shapes.tscn` 使用 `-- --record`。`liquid_fit.tscn` 会写回 `docs/outbound_fit.md`，应在临时副本复测。

性能复测把 `COFFEE_SHAPE_SEED` 设为 `3`，不设置 `OUT_ROUTE`、`BEAN_ROUTE`。两份工程分别运行 `--windowed --resolution 1280x720 --disable-vsync --fixed-fps 60 --audio-driver Dummy res://tests/art_route.tscn`，用 `--log-file` 将三组日志写入样件目录 `build/art_qa/pair_old_1.log`、`pair_pilot_1.log` 等。全收集回放将 `OUT_ROUTE` 和 `BEAN_ROUTE` 都设成 `all`，运行 `tests/cafe_route_test.tscn`。试导出到 `build/art_qa/Web/index.html` 及 `build/art_qa/Windows/Coffee_Rewind.exe` 后，执行 `python -B art_source/scripts/measure.py F:/GODOT/coffee-rewind/release` 可读取原包并打印 JSON。

## 7　待确认

请以实机对照为主，确认栗色果冻角色与背部奶心、深烘液体的弧光、奶泡的气泡密度、陶杯的青绿与陶红纹样是否适合作为后续统一风格。确认前停在第一阶段，不新增其他模型、不清除旧资源、不对外发布。
