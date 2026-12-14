# Coffee Rewind v1.0.0 发布检查

2026-12-12 · Godot 4.7.2 stable · Compatibility · Micro Jam 071

**工程已打包，建议暂缓参赛上传。** 两包包含八个有明确 AI 辅助脚本制作记录的视觉变体。没有上传、替换模型或更改玩法。

## 文件

相对于仓库根目录，本机生成物均在 `release/`，已排除出 Git。

| 文件 | 字节 | 内容 |
| --- | ---: | --- |
| `Coffee_Rewind_v1.0_Web.zip` | 20,172,671 | 单线程，根目录 index.html、运行时、图标、README 和授权，共 14 项 |
| `Coffee_Rewind_v1.0_Windows.zip` | 48,824,561 | x86_64 EXE、同名 PCK 和四份授权文本，共 6 项 |

- ZIP 均通过 CRC 及解压检查。详见 `SHA256SUMS.txt`。两个 PCK 内容一致，SHA-256 为 `4ddee96e6f88a28cce503d73103bac28b0bc5f37c2f8149a0c6b820411152a85`。
- `screenshots/` 含 7 张本轮 Godot 窗口运行直接截取的 JPEG，覆盖出生、金豆、泡沫、下坡、失重、返程和结算。最后三张涉及剧透。未生成宣传美术。
- 英文 [README 和操作说明](README.txt)、[署名](CREDITS.txt)及[已知问题](KNOWN_ISSUES.txt)另存于发布目录。Windows ZIP 只含运行文件及许可。Web 版应在项目页同时公开金豆署名、作者、来源、授权和修改说明。
- 版本在 project.godot，导出参数在 export_presets.cfg。使用匹配版本模板、`--headless --export-release Web` 和 `--headless --export-release Windows`，目标分别为暂存目录的 index.html 和 Coffee_Rewind.exe。归档时保留引擎、标志及第三方许可。Windows 未签名。

## 测试记录

下列证据文件位于本地 `release/verification/`。所有完整通关均使用模拟输入。

| 环境 | 验证及结果 | 证据 |
| --- | --- | --- |
| 实际 Windows ZIP | 解压后启动 EXE，英文主菜单，按 Enter 进入出生点，看到角色、咖啡、金豆、HUD。检查 PE 架构为 AMD64。独立窗口只验证开局 | Windows 窗口观察 |
| 实际 Web ZIP | 解压后以 Python HTTP 服务器绑定 127.0.0.1。Chrome 159 无头模式、WebGL 2、RTX 4070，控制台确认 single-threaded。点击 START GAME，再点击画面捕获鼠标。Esc 释放，恢复后再次捕获，F11 全屏进入和退出。检查起跳、落地、R 和走出咖啡后回到起点，F3/F4/F9/F10 无调试显示或传送 | browser.log、webdebug.jpg、webjump.jpg、webpause.jpg |
| 实际 Web 音频 | Web Audio 输出端旁路测量，单跳两次非静音信号，间隔约 718 ms，峰值约 0.627。未做扬声器主观听感评定 | browser.log |
| 独立 Web 回归构建 | 临时副本沿用正式代码及模板，增加仅供测试的输入驱动并按 60 Hz 固定步长运行。正式菜单 → 桌面 → 斜坡 → 失重 → 低重力返程 → 结算。52 跳，52 次落地，0 死亡，0 手动重生，0 豆，游戏内 03:09.93。测试驱动和固定步长参数未打进交付 ZIP | qaweb.log、qa4.jpg |
| Godot 工程窗口 | 正式菜单开始，模拟输入及相机转动，52 跳零死亡主线结算，03:09.93 | window_route.log |
| Godot 无窗口 | 种子 3、4、7 各跑主线及十条支线。主线 52 跳，10/10 全收集 69 跳，六局均 0 死亡，脚本包含 1 次 R。结算、重开、重复领取和死亡保留检查通过 | 3/4/7 的 main、all 日志 |
| 专项 | 死亡过渡覆盖平地、斜坡回收、泡沫、支线、返程坠落等 8 次死亡及 R。检查点 129 项、环境 285 项无失败，SFX 事件回归通过 | death_transition、checkpoint_visual_test、environment_release、player_sfx_test 日志 |

**性能风险。** 1280×720，Chrome 首次 START GAME 后出现 10.01 秒及 9.07 秒的动画帧间隔，同一浏览器重载后 0.33 秒。采样热点是 WebGL 着色器程序状态查询。临时降低点光源上限后测到 14.29 秒，仅下调可渲染元素上限为 9.02 秒，均未采用。正常游戏段采样 5.9 秒，浏览器动画回调间隔 P95 为 6.6 ms、最大 12.5 ms。这些是本机回调间隔，无法代表每台设备的游戏帧率。详见 perf.log、sample.log、reload.log。早期临时 SceneTree 驱动在桌面无窗口退出时报告 8 个对象与 4 个资源未释放，正式包运行和六次工程回归未见同样日志。

## 静态核查与参赛阻塞项

- 启动场景为 scenes/ui/main_menu.tscn。审阅正式菜单、说明、设置、HUD、阶段提示、结算与终点文字，未发现玩家可见中文。内部诊断、死亡原因及开发 UI 留有中文。正式关卡依赖 DebugHud 节点，Release 下禁用。F4 现在也只在调试版响应。两包 PCK 均有 160 条目录记录，不含测试地图、测试驱动、文档截图和 Blender 工程，见 pck_files.txt。
- [Micro Jam 071](https://itch.io/jam/micro-jam-071) 的主题为 Coffee，先决条件为咖啡因计量条。规则禁止用生成式 AI 制作、编辑或以代码生成视觉及音频素材，明列 UI，允许编程与调试辅助。素材使用许可和比赛资格需分别核实。
- **直接风险**　项目进度中 coffee1 衍生素材、白色泡沫及随机轮廓记录，结合 scripts/coffee/coffee_visuals.gd 和 PCK 目录，确认 coffee2–7、foam1–2 由 Codex 辅助 Blender 脚本变形、调色且实际使用。正式模型轮廓决定安全区及支撑，贸然替换会影响难度。建议提供独立手工制作的替代品，或先取得主办方针对具体制作流程的明确答复。替换后重新验证三套布局、重做两包及相关截图。
- **需核查创作过程**　scripts/systems/caffeine_bar.gd 以 draw_rect、draw_line 绘制计量条，scripts/ui/game_shell.gd 与 scenes/ui/main_menu.tscn 设置 UI 样式，scripts/levels/return_layout.gd 生成终点条和文字。另需复核角色程序形变、金豆调色及材质配置。单凭代码无法证明作者或认定主办方会如何区分美术与逻辑。coffee_puddle.gd 的备用几何和调试轮廓不作为正式咖啡模型。未发现独立自定义着色器美术或合成音频文件。两段 OGG 来源见[授权记录](../ASSET_CREDITS.md)。
- 未实测 itch.io 嵌入页权限、其他浏览器、移动端、低端 GPU、Windows 干净系统或真实用户的网络下载速度。授权和创作来源处理完成后，手动上传 Web 包并设为浏览器游戏，Windows 包设为下载，先用草稿页检查鼠标、音频和全屏，附署名后再提交赛事。
