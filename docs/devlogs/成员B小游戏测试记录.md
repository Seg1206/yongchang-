# 成员 B 小游戏测试记录

测试日期：2026-11-29  
Godot 版本：4.7.2.stable.mono  
测试方式：无头模式（headless）导入 + 实例化自检  
测试入口：`res://scenes/dev/MinigameTestHub.tscn`

## 1. 自检命令

```bash
# 在仓库根目录执行，Godot 项目位于 outputs/Shouwang_Yongchang
"/d/Godot/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe" \
  --headless --path outputs/Shouwang_Yongchang --editor --quit

"/d/Godot/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe" \
  --headless --path outputs/Shouwang_Yongchang --quit-after 120
```

导入结果与运行均无脚本解析错误。编辑器启动时会提示 `.NET Sdk not found`，这是本机 mono 版编辑器的 C# 工具插件提示，本项目全为 GDScript，不影响运行。

## 2. 消消乐 `match3_inkstone`

| 检查项 | 状态 | 说明 |
|---|---|---|
| 棋盘初始化 8×8 | 通过 | 自检输出 `board=64` |
| 初始棋盘无自动三连 | 通过 | 自检输出 `initial_matches=0` |
| 初始棋盘存在可行交换 | 通过 | 自检输出 `playable=true` |
| 五种棋子（水滴/桃花/小船/石桥/墨点） | 已实现 | 代码常量 `SYMBOLS` / `TINTS` |
| 相邻交换、三连消除、下落补充 | 已实现 | `_on_tile_pressed` / `_resolve_matches` / `_drop_and_refill` |
| 步数限制与目标收集 | 已实现 | 22 步，收集 12 朵桃花 |
| 胜负判定与 `game_finished` 信号 | 已实现 | 通关 `success=true`，步数耗尽 `success=false` |
| 退出信号 `game_exited` | 已实现 | 退出按钮触发 |
| 连锁消除动画观感 | 待人工确认 | 无头模式无法确认视觉效果 |
| 不同分辨率 UI | 待人工确认 | 建议在 Godot 编辑器中缩放窗口检查 |

## 3. 连连看 `link_bookshelf`

| 检查项 | 状态 | 说明 |
|---|---|---|
| 棋盘初始化 6×6，18 对 | 通过 | 自检输出 `pairs_left=18` |
| 初始棋盘存在可消除配对 | 通过 | 自检输出 `hint_pair=2` |
| 两次转弯路径判定 | 通过 | 自检验证提示配对 `path_ok=true` |
| 选中/取消/不同图案重选 | 已实现 | `_on_tile_pressed` |
| 路径不通时不允许消除 | 已实现 | `_has_path` 返回 false 时重选 |
| 提示与重排功能 | 已实现 | `_show_hint` / `_reshuffle` |
| 通关判定与 `game_finished` 信号 | 已实现 | 剩余配对数为 0 时触发 |
| 退出信号 `game_exited` | 已实现 | 退出按钮触发 |
| 连线动画观感 | 待人工确认 | 当前版本即时消除，无连线绘制动画 |
| 不同分辨率 UI | 待人工确认 | 建议在 Godot 编辑器中缩放窗口检查 |

## 4. 统一接口核对

两个场景均为独立 `Control` 根节点，均提供：

- `get_game_id() -> String`
- `start_game()`
- `pause_game()`
- `resume_game()`
- `exit_game()`
- `signal game_finished(game_id: String, success: bool)`
- `signal game_exited(game_id: String)`

`game_id` 分别为：

- `match3_inkstone`
- `link_bookshelf`

## 5. 待人工补测

- [ ] 在 Godot 编辑器中分别打开两个 `.tscn`，点击运行，确认 UI 布局无遮挡。
- [ ] 手动完成一局消消乐，确认胜负与信号日志。
- [ ] 手动完成一局连连看，确认路径判定与提示/重排。
- [ ] 切换窗口分辨率，检查按钮是否溢出。
- [ ] 与成员 A 的 `MinigameManager` 联调进出书房流程。
