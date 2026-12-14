# AGENTS.md — Coffee Rewind 开发规范

本文件面向所有参与本项目的开发者与 AI 代理。开始任何任务前，请先阅读本文件、`docs/GAME_DESIGN.md` 与 `docs/PROGRESS.md`；任务结束后更新 `docs/PROGRESS.md`。

## 1. 项目定位

- **项目**：Coffee Rewind，Micro Jam 071 参赛作品，开发周期 48 小时，比赛主题为 Coffee。
- **引擎**：Godot 4.7.2 stable（本机实测版本），语言 GDScript。
- **目标平台**：Windows 桌面 + Web。
- **核心体验**：一张连续 3D 地图上的第一人称/第三人称平台跳跃，玩家只能站在咖啡覆盖的表面上。

## 2. 比赛与资源限制（硬性要求）

1. **渲染器固定为 Compatibility**（`gl_compatibility`）。这是 Web 导出的前提，任何情况下不得改为 Forward+ 或 Mobile。
2. **不使用 AI 生成的美术、模型、音乐、音效及视觉素材**，包括占位图与贴图。
   - 现阶段视觉仅允许使用 Godot 内置资源（`BoxMesh`、`StandardMaterial3D` 默认材质等）。
   - 正式素材由人工制作，或使用符合比赛规则的授权素材，并在使用时记录来源。
3. **不使用真实流体模拟**。咖啡的流动、漂浮一律用位移、UV 动画、着色器、动画曲线等近似手段实现。
4. **不引入复杂第三方依赖**。仅使用 Godot 内置功能与 GDScript，禁止插件与外部运行库。
5. 48 小时的时间预算意味着：**先保证核心玩法闭环，再做表现**。任何装饰性内容都不得阻挡流程跑通。

## 3. 玩法边界

- 只实现 `docs/GAME_DESIGN.md` 中标记为「已确认」的机制。
- **未经确认的机制一律不添加**：道具、敌人、计分、检查点、剧情文本、多角色、存档等，即使看起来“很自然”。
- 尚未确定的数值（例如返程阶段的重力参数）不得自行拍板，应在 `docs/PROGRESS.md` 中标记为「待确认」，并向项目负责人提问。
- 咖啡表面「可站立 / 不可站立」是核心规则，任何改动都必须保持这条规则可读、可预期。

## 4. 代码规范

- **缩进**：Tab（Godot 默认）；文件编码 UTF-8，换行 LF（由 `.gitattributes` 统一）。
- **命名**：场景与节点 PascalCase（`Main`、`PlayerBody`）；文件、变量、函数 snake_case（`player_movement.gd`、`jump_velocity`）；常量 UPPER_SNAKE_CASE；私有成员以 `_` 前缀。
- **类型标注**：使用 typed GDScript，变量、参数、返回值尽量写明类型。
- **关键参数必须可调**：重力、跳跃高度、移动速度、咖啡流速、平台间距等影响手感与关卡设计的数值，必须用 `@export` 暴露，禁止散落的魔法数字。每个参数的默认值需在 Inspector 的提示文本中说明单位或含义。
- **脚本位置**：按职责放入 `scripts/player`、`scripts/coffee`、`scripts/levels`、`scripts/systems`，一个文件一个类；`class_name` 仅用于需要全局复用的类型。
- **解耦**：优先使用信号通信；避免跨场景的绝对节点路径（`get_node("/root/...")`）与隐式依赖。
- **物理**：玩家与咖啡平台使用物理节点（`CharacterBody3D`、`StaticBody3D`、`Area3D`），不要用每帧手动改坐标来模拟碰撞。

## 5. 目录约定

| 路径 | 用途 |
| --- | --- |
| `scenes/main.tscn` | 项目启动场景，根节点 `Node3D`，仅做关卡与系统装配 |
| `scenes/player/` | 玩家相关场景 |
| `scenes/levels/` | 关卡与关卡分段场景 |
| `scenes/coffee/` | 咖啡表面、咖啡流、漂浮咖啡平台等场景 |
| `scenes/ui/` | UI 场景（菜单、暂停、HUD） |
| `scripts/player/` | 玩家控制脚本 |
| `scripts/coffee/` | 咖啡相关脚本（流动、判定） |
| `scripts/levels/` | 关卡逻辑脚本 |
| `scripts/systems/` | 全局系统（重力控制、场景流程等） |
| `assets/` | 人工制作的模型、贴图、材质、音频、字体 |
| `resources/` | 自定义 `Resource`（参数配置、数据定义） |
| `tests/` | 测试场景与测试脚本 |
| `docs/` | 设计与进度文档 |

目录中的 `.gitkeep` 仅用于让 Git 保留空目录，实际资源放入后可删除。

## 6. 工作流程

- 每次改动后必须**实际启动验证**（见 `README.md` 的运行方式），不得只凭静态阅读断言“可以运行”。
- 提交前确认 `.godot/`、构建产物、导出产物没有被加入版本库。
- 阶段性任务完成后更新 `docs/PROGRESS.md`，并在文档中区分「已完成」「未验证」「待确认」。
- 不修改 `project.godot` 中的渲染器设置、启动场景与 Input Map，除非任务明确要求；修改 Input Map 需同步更新 `README.md` 与 `docs/GAME_DESIGN.md`。

## 7. 当前阶段禁止事项

第 4 阶段（80m 平坦关卡与咖啡泡沫）已完成，以下内容在收到下一步指令前**禁止实现**：

- 咖啡因的积累与清零、计量条 UI（规则已确认，待第 5 阶段实现）；
- 斜坡与流动咖啡；
- 重力切换、漂浮咖啡与返程阶段；
- 正式美术与正式关卡细化（`flat_level.tscn` 是灰盒，`coffee_test` / `buffer_test` / `movement_test` 是测试地图）；
- 暂停菜单与正式死亡表现。

已有实现不得擅自改动其玩法含义：`CoffeePuddle` 的「显示范围 = 判定范围」、边缘缓冲必须按**世界空间真实距离**计算（禁止用放大碰撞体的方式代替）、`CoffeeFoam` 的「整节点缩放 = 视觉与判定同步」、`Player` 的「脚底中心点 + 实际接地」判定、检查点与死亡计数规则都属于核心约束；改动必须同步 `docs/GAME_DESIGN.md` 并重跑 `tests/flat_level_test.tscn`、`tests/buffer_test.tscn`、`tests/coffee_safety_test.tscn` 与 `tests/movement_smoke_test.tscn`。
