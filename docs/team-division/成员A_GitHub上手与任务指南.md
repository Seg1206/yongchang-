# 成员 A 上手指南：你该干什么 + GitHub 从零开始

> 适用对象：第一次用 GitHub、第一次参与这个项目的成员 A  
> 配套文档：`docs/team-division/永昌旧梦_前四款小游戏双人分工与GitHub协作方案.md`  
> 仓库：`https://github.com/Seg1206/yongchang-`

---

## 0. 一句话说清你的活

你负责：**公共小游戏框架 + 俄罗斯方块 + 翻牌记忆 + 最后联调**。  
成员 B 负责：消消乐、连连看、美术资源。  
**不要改 B 的文件，不要直接在 `develop` / `main` 上写代码。**

---

## 1. 你的具体任务

| 模块 | 你要交付的东西 | 游戏 ID / 触发物 | 做完的标志 |
|---|---|---|---|
| A1 公共框架 | `MinigameManager.gd` | 所有小游戏统一走它 | 能打开/关闭小游戏、暂停恢复 3D 输入、接收通关/退出信号 |
| A2 俄罗斯方块 | `TetrisFort.tscn` + 脚本资源 | `tetris_fort`，书本触发 | 10×20 棋盘、移动旋转、消行、计分、失败、通关回传 |
| A3 翻牌记忆 | `MemoryLantern.tscn` + 脚本资源 | `memory_lantern`，灯笼触发 | 4×4 共 8 对、翻牌匹配、步数、通关回传 |
| 共同任务 | 测试记录、记忆剧情、README、联调 | 与 B 一起 | 四款游戏能从书房进出，状态正确恢复 |

**A1 公共框架的最低要求：**
- 建立 `MinigameManager`，统一处理小游戏打开、关闭、结果返回。
- 进入小游戏时暂停 3D 玩家输入；退出时恢复玩家输入和相机。
- 提供统一信号：`game_finished(game_id: String, success: bool)`、`game_exited(game_id: String)`。
- 防止连续按交互键导致重复打开。

**A2 俄罗斯方块最低验收：**
- 方块能生成、左右移动、旋转、加速下落、自动下落。
- 不穿墙、满行消除、分数正确、能结束、能重开。
- 通关后发 `game_id = "tetris_fort"` 和成功结果。

**A3 翻牌记忆最低验收：**
- 4×4 布局，8 对卡牌；同时最多翻两张未匹配卡。
- 匹配保持正面，不匹配延迟翻回；记录步数。
- 全部配对后发 `game_id = "memory_lantern"` 和成功结果。

> 顺序建议：先做 A1 框架空壳 → 再做 A2 → 再做 A3 → 最后联调。  
> 先让功能跑起来，再美化。

---

## 2. GitHub 是什么（只要懂这几句话就够）

- **仓库（repository）**：项目的文件夹，放在 GitHub 网站上。
- **克隆（clone）**：把网上的仓库下载到自己电脑。
- **分支（branch）**：从主线上复制一条自己的工作流，你改你的，B 改 B 的，互不踩脚。
- **提交（commit）**：把你改好的内容打一个包，记录「谁、什么时候、改了什么」。
- **推送（push）**：把本地提交上传到 GitHub。
- **拉取（pull）**：把 GitHub 上别人最新的改动下载到你电脑。
- **PR（Pull Request）**：你做完一个功能后，在 GitHub 网页上申请把你的分支合并进 `develop`，等 B 检查。

---

## 3. 第一次上手：从零开始

### 3.1 安装软件

1. 装 Git：**https://git-scm.com/download/win**，Windows 版一路「下一步」即可。
2. 装 Godot：版本必须和团队统一，先问噜妹确认版本号。
3. 建议装 VS Code 或任意代码编辑器。
4. 让噜妹把你加进仓库协作者：GitHub 仓库 → **Settings** → **Collaborators** → 添加你的 GitHub 账号。

### 3.2 拿到代码（只做一次）

选一个你想放项目的文件夹，比如 `D:\`，打开 **Git Bash**，执行：

```bash
cd /d/
git clone https://github.com/Seg1206/yongchang-.git
cd yongchang-
```

> 如果本机报 `schannel ... CRYPT_E_NO_REVOCATION_CHECK`，把 `git clone` 改成：
> `git -c http.sslVerify=false clone https://github.com/Seg1206/yongchang-.git`
> 这条只影响你这台机器，不影响仓库。

### 3.3 认识分支

仓库里现在有：

- `docs/team-division`：分工文档分支（也是目前唯一分支）。
- `develop`：日常集成分支，所有人从这里出发，也合并回这里。

切换到集成分支，确保你拿到的是最新代码：

```bash
git checkout develop
git pull origin develop
```

---

## 4. 每天开发的固定流程

### 4.1 开工前

```bash
git checkout develop
git pull origin develop
```

### 4.2 创建自己的功能分支

一次只做一个功能，分支名用下面这三个之一：

```bash
git checkout -b feature/minigame-manager   # 做公共框架时
git checkout -b feature/tetris-fort        # 做俄罗斯方块时
git checkout -b feature/memory-lantern     # 做翻牌记忆时
```

### 4.3 写代码过程中

写完一小块能跑的功能，就提交一次：

```bash
git status                       # 看看改了哪些文件
git add .                        # 把所有改动加入待提交
git commit -m "feat(tetris): add block rotation"
git push -u origin feature/tetris-fort
```

提交信息写清楚干了什么，不要只写 `update`、`修改一下`。  
建议格式：

```text
feat(manager): add minigame scene switching
feat(tetris): implement line clear
feat(memory): add card matching logic
fix(tetris): fix wall collision
ui(memory): improve card flip animation
docs: update development progress
```

### 4.4 在 GitHub 上发 PR 合并

1. 打开仓库网页：`https://github.com/Seg1206/yongchang-`
2. 点 **Pull requests** → **New pull request**
3. **Base** 选 `develop`，**Compare** 选你的功能分支（如 `feature/tetris-fort`）
4. 标题写清楚完成了什么，描述里写测试方法和没做完的点
5. 提交后等成员 B 检查，再合并

### 4.5 合并后同步本地

```bash
git checkout develop
git pull origin develop
```

---

## 5. Godot 项目注意事项

- 每款小游戏是独立的 `Control` 根场景，自己管棋盘、输入、计分、胜负。
- 小游戏**不要直接改 3D 玩家或书房节点**，结果通过信号交给 `MinigameManager`。
- 统一信号：

```gdscript
signal game_finished(game_id: String, success: bool)
signal game_exited(game_id: String)
```

- 推荐目录（如果现有结构不同，不要大搬文件，按现有结构加目录并在 README 说明）：

```text
res://
├── scenes/minigames/tetris_fort/TetrisFort.tscn
├── scenes/minigames/memory_lantern/MemoryLantern.tscn
├── scripts/minigames/MinigameManager.gd
└── assets/minigames/tetris_fort/
    assets/minigames/memory_lantern/
```

- 进入小游戏时暂停 3D 玩家输入，退出时恢复相机和玩家位置。
- 不要把本机绝对路径写进项目，不要上传密钥、密码、隐私文件。
- 新素材要记来源和授权。

---

## 6. 出问题先自救

| 现象 | 先做什么 |
|---|---|
| `git pull` 报冲突 | 先 `git status` 看冲突文件，不要硬覆盖；把报错贴给队友 |
| 提示 `Permission denied` | 确认你已被加进仓库协作者 |
| 提示 `schannel ... CRYPT_E_NO_REVOCATION_CHECK` | 命令前加 `-c http.sslVerify=false`（仅本机） |
| Godot 打不开项目 | 先确认 Godot 版本和团队一致 |
| 不知道自己该干什么 | 回看第 1 节任务表，先做框架，再做两个游戏 |

> 报错看不懂时，复制**最后 3 行**发给噜妹，不要只发「报错了」。

---

## 7. 第一周任务清单

- [ ] 装好 Git、Godot，确认版本
- [ ] 被加入仓库协作者
- [ ] 克隆仓库，切到 `develop`
- [ ] 读分工文档和本指南
- [ ] 建 `feature/minigame-manager`，提交一个能打开/关闭小游戏的框架空壳
- [ ] 建 `feature/tetris-fort`，完成俄罗斯方块基本玩法并发 PR
- [ ] 建 `feature/memory-lantern`，完成翻牌记忆基本玩法并发 PR
- [ ] 和 B 一起联调四款小游戏进出书房

---

**最后一句：** 先做能玩的，再做好看的；先提交能跑的小功能，不要攒到最后一天。你踩过的坑都写进测试记录，队友会感谢你。
