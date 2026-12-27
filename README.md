# 爬爬又塔塔 · 神经超载

**OVERLOAD: PROTOCOL** 是一款回合制卡牌战斗游戏。第一关「雨夜天台」中，你可以挑战一至三名对手。观察敌人的行动意图，选择破甲、控制或攻击，让所有对手的负荷先达到 100。

## 一次下载完整项目

**[下载完整交接包 · papa-you-tata-complete.zip](https://github.com/Apermanent11/papa-you-tata/releases/latest/download/papa-you-tata-complete.zip)**

解压整个文件夹即可得到可编辑的 Godot 工程、图集和图标、关卡数据、测试脚本、离线网页版与 Windows 64 位试玩程序。GitHub 的 Code → Download ZIP 和自动生成的 Source code 压缩包只包含仓库文件，未包含 Windows 可执行程序。

| 目的 | 解压后的操作 |
| --- | --- |
| 继续开发 | 用 Godot 4.8 导入 `OverloadGodot/project.godot`，等资源导入完成后按 F5 |
| 在 Windows 上试玩 | 双击 `Windows/OVERLOAD.exe`，请保留同目录的 `Godot-LICENSE.txt` |
| 离线试玩网页版 | 用桌面浏览器打开 `index.html`，无需安装 Godot 或启动服务器 |

## 接手开发

当前只有第一关「雨夜天台」，对应楼层 F-03。建议先运行原始工程，再复制关卡文件制作下一关。编辑器中战场可能只有背景，角色、卡牌和界面都在运行时生成。

- **关卡与规则**　修改 [01.json](OverloadGodot/levels/01.json) 调整对手数量、起始手牌和初始属性。[rules.gd](OverloadGodot/scripts/rules.gd) 负责出牌效果与结算。
- **场景与交互**　入口是 [Battle.tscn](OverloadGodot/scenes/Battle.tscn)。[battle.gd](OverloadGodot/scripts/battle.gd) 处理输入和回合流程，[hud.gd](OverloadGodot/scripts/hud.gd) 负责界面。
- **美术与测试**　[art](OverloadGodot/art) 包含角色图集、背景、卡面、图标和锚点。[工程说明](OverloadGodot/README.md) 介绍关卡衔接、资源替换、自动测试和 Windows 导出。
- **协作开发**　如需保留 Git 历史，可运行 `git clone https://github.com/Apermanent11/papa-you-tata.git`。没有仓库写入权限时，可以先 Fork 后提交 Pull Request。

网页版与 Godot 工程各自独立。修改 Godot 工程后，需要重新导出 Windows 程序。网页版需要单独修改 `index.html`。

## 战斗操作

| 操作 | 鼠标或键盘 |
| --- | --- |
| 出牌 | 把牌拖到敌人身上，或依次点击卡牌和目标 |
| 快速攻击 | 按 1–8 选牌，按 Enter 攻击首个存活目标 |
| 取消选择 | 右键或 Esc |
| 结束回合 | 空格 |
| 查看指南或战斗日志 | H 或 L |
