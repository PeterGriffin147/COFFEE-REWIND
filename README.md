# Coffee Rewind

一款为 **Micro Jam 071**（主题：Coffee）制作的 3D 平台跳跃小游戏，使用 **Godot 4.7** 与 GDScript 开发。

玩家只能站在被咖啡覆盖的地方，必须通过跳跃跨越没有咖啡的区域。咖啡会从桌面流下斜坡，在坡底因重力异常漂浮到空中，玩家沿着漂浮的咖啡返回起点。

> [**v0.2 下载**](https://github.com/PeterGriffin147/COFFEE-REWIND/releases/tag/v0.2) · **Post-Jam Edition · 桌面与 UI 更新**　已接入全部液面、木桌、餐具、糕点、金豆和新版英文界面。[新旧对比](art_source/renders/cafe/comparison.png) · [道具近景](art_source/renders/cafe/tableware.png) · [美术报告](docs/ART_OVERHAUL.md) · [测试进度](docs/PROGRESS.md)

## 环境要求

- [Godot 4.7.x](https://godotengine.org/)（标准版即可，无需 .NET）
- 渲染器：Compatibility（Web 导出所需）
- 无第三方插件或依赖

## 运行方式

### 编辑器

1. 打开 Godot，选择「导入」，指向本目录的 `project.godot`。
2. 按 `F5` 启动英文主菜单，选择 **START GAME** 进入正式地图 `scenes/main.tscn`。
3. 单独预览样件可打开 `tests/art_review.tscn` 并按 `F6`。空格切至下一机位，Esc 退出。

### 命令行

```powershell
# 用你自己的 Godot 可执行文件路径替换下面的变量
$godot = "C:\path\to\Godot_v4.7-stable_win64.exe"

# 导入资源并启动编辑器
& $godot --path . --editor

# 直接运行游戏
& $godot --path .

# 无窗口启动检查
& $godot --headless --path . --quit-after 60
```

## 操作

| 操作 | 按键 |
| --- | --- |
| 移动 | W / A / S / D（相对镜头方向） |
| 跳跃 | Space（支持土狼时间与跳跃缓冲） |
| 重生 | R（不计入死亡次数） |
| 旋转镜头 | 鼠标移动 |
| 释放 / 重新捕获鼠标 | Escape / 鼠标左键 |
| 全屏切换 | F11（主菜单 / 游玩 / 暂停 / 结算） |`n| 调试信息开关 | F3（仅测试地图） |
| 显示安全/缓冲边界 | F4（仅测试地图，正式游戏不显示） |
| 暂停 | Escape（当前只释放鼠标，暂停菜单未实现） |

## 测试地图

### `scenes/levels/flat_level.tscn`（当前启动地图，灰盒正式关卡）

**80 × 28 m** 平坦桌面，横向可分布在 ±12 m 内，沿 +X 分五个区段：

- **A 0–20 m**：从中央偏向左侧，5 块普通咖啡，短跳与方向变化；
- **B 20–40 m**：从左侧横跨到右侧，7 块大小交替的普通咖啡，40 m 附近有检查点；
- **C 40–55 m**：右侧曲折返回，**5 秒**泡沫与普通咖啡交替；
- **D 55–70 m**：横向摆动 + 局部回折，连续 3 秒泡沫，70 m 附近有检查点；
- **E 70–80 m**：收束回中央，2 秒泡沫 + 椭圆 + 末端大区域，预留斜坡入口。

共 **22 块**咖啡区域（15 普通 + 7 泡沫），主路线 **20 块、19 段跳跃**，路线长度约 **101 m**，横向跨度约 **22.7 m**。咖啡泡沫踩上后从外围向中心缩小并最终消失，缩小过程中安全范围和 0.20 m 缓冲同步收缩；消失时若玩家仍站在上面且脚下没有其他咖啡，会立即死亡。重生或按 R 会恢复所有泡沫，并回到最近激活的检查点（0 / 40 / 70 m 附近）。

**咖啡因**：站在合法咖啡（含泡沫与 0.20 m 边缘缓冲）上以 25 点/秒积累，上限 100；跳跃初速度按 `lerp(4, 8, 咖啡因/100)` 计算，起跳瞬间清零。屏幕底部中央的 `CAFFEINE` 计量条显示当前值/上限并在满值时变色。截图见 [docs/caffeine_hud.png](docs/caffeine_hud.png)，俯视路线图见 [docs/flat_level_topview.png](docs/flat_level_topview.png)。
### `scenes/levels/coffee_test.tscn`（第 3 阶段判定测试地图）

20 × 15 m 平坦桌面，上面铺了 14 块静态咖啡区域：

- 出生咖啡区、间距 0.5 / 1 / 1.5 / 2 / 2.5 m 的主路线、大型终点区；
- 一对重叠区域、一块不规则（凸多边形）区域、一块椭圆区域、一块 0.5 × 0.5 m 的精确落点；
- 一组 4 m 间距（额外测试，当前跳跃能力跨不过去，不在必经路线上）。

规则：站在咖啡上可以正常移动跳跃；落到干燥桌面**且超出边缘缓冲**会死亡并回到出生点；掉出地图也会死亡。左上角调试信息显示接地状态、咖啡安全状态、当前区域、垂直速度、死亡次数与最近死因，按 F3 可隐藏，按 F4 可显示实际边界（白）与 0.20 m 缓冲边界（青）。

咖啡区域本身不提供物理支撑，支撑由桌面提供；咖啡只是「可站立的表面」。

### `scenes/levels/movement_test.tscn`（第 2 阶段运动测试地图）

保留用于回归：平坦地面、间距 1/2/3/4 m 的平台、0.25～1 m 台阶、15°/30°/45° 斜坡与摄像机测试墙。该地图没有咖啡，不会触发「只能站咖啡」的死亡判定。

### `scenes/levels/buffer_test.tscn`（边缘缓冲专用测试地图）

18 × 12 m 桌面，专为边界数值验证而建：大/小两种尺寸的矩形（验证缓冲宽度与尺寸无关）、一个凹多边形（凹角判定）、一个椭圆，以及两块实际区域分离但缓冲重叠的矩形。按 F4 可以看到实际边界（白）与缓冲边界（青）。

咖啡边缘有 **0.20 m** 的空间容错：脚底中心离开实际咖啡边缘但在 0.20 m 以内时仍然安全，可以在缓冲区内移动、起跳、落地。缓冲距离在 `Player` 节点的 Inspector 里调整，设为 0 即恢复原始判定。

## 自动化测试

```powershell
# 咖啡因系统 / HUD / 跳跃实测（13 项断言）
& $godot --headless --path . --fixed-fps 60 res://tests/caffeine_test.tscn

# 80m 关卡 / 泡沫 / 检查点（17 项断言）
& $godot --headless --path . --fixed-fps 60 res://tests/flat_level_test.tscn

# 边缘缓冲（15 项断言）
& $godot --headless --path . --fixed-fps 60 res://tests/buffer_test.tscn

# 咖啡安全判定（17 项断言）
& $godot --headless --path . --fixed-fps 60 res://tests/coffee_safety_test.tscn

# 角色移动 / 跳跃 / 摄像机回归（31 项断言）
& $godot --headless --path . --fixed-fps 60 res://tests/movement_smoke_test.tscn
```

测试都通过注入真实 Input 动作驱动角色，断言位移、速度、死亡次数、死亡原因、区域判定与整条关卡的逐段跳跃可达性；全部通过时退出码为 0。

## 目录结构

```text
res://
├── scenes/
│   ├── main.tscn              # 启动场景：实例化 80m 灰盒关卡
│   ├── player/player.tscn
│   ├── levels/                # flat_level.tscn（当前）、coffee_test、buffer_test、movement_test
│   ├── coffee/                # coffee_puddle.tscn、coffee_foam.tscn
│   └── ui/debug_hud.tscn
├── scripts/
│   ├── player/                # player.gd, third_person_camera.gd
│   ├── coffee/                # coffee_puddle.gd、coffee_foam.gd
│   ├── levels/                # flat_level.gd、coffee_test.gd、movement_test.gd
│   └── systems/               # debug_hud.gd
├── assets/                    # 人工制作的模型、贴图、材质、音频、字体
├── resources/
├── tests/                     # coffee_safety_test、movement_smoke_test
└── docs/
```

## 项目配置

| 项目 | 值 |
| --- | --- |
| 基准分辨率 | 1280 × 720 |
| 拉伸模式 | `canvas_items` / `expand` |
| 渲染器 | Compatibility (`gl_compatibility`) |
| 启动场景 | `res://scenes/ui/main_menu.tscn` |
| 物理引擎 | Jolt Physics |

## 文档

- [AGENTS.md](AGENTS.md) — 开发规范与比赛限制
- [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) — 已确认的游戏设计、咖啡判定规则与实测参数
- [docs/PROGRESS.md](docs/PROGRESS.md) — 开发进度、测试结果与后续任务

## 素材说明

本赛后分支经项目负责人授权使用 AI 辅助建模与程序化材质。详见[素材授权与使用说明](docs/ASSET_CREDITS.md)。比赛版原始约束与发行核查留在历史记录中。制作源在 `art_source/`，不随游戏发布。
