# OVERLOAD · PROTOCOL

Godot 4 原生 2D 工程。当前只包含第一关「雨夜天台」，保留原版楼层编号 F-03。项目与旁边的 index.html 完全独立。

## 开始

- [完整交接包](https://github.com/Apermanent11/papa-you-tata/releases/latest/download/papa-you-tata-complete.zip) 中包含 Windows 试玩程序，解压后打开 `Windows/OVERLOAD.exe`。Windows 64 位版本内嵌游戏数据，发行时请一并保留 Godot-LICENSE.txt。
- 编辑时用 Godot 4 导入 project.godot，按 F5 运行。随包的 Windows 程序由 Godot 4.5.1 导出，工程配置使用 Godot 4.8。
- 首次打开要等图集导入。角色、HUD 和卡面由运行时脚本创建，编辑器中打开 Battle 场景时只显示背景。
- 使用兼容渲染器，1920 × 1080 等比缩放。中文通过系统字体显示，Windows 建议安装微软雅黑。
- 如要自己重新导出，请在编辑器中安装对应版本的导出模板，使用 Windows Desktop 预设。确认工程的上一级有 Windows 目录，默认输出路径为 ../Windows/OVERLOAD.exe。

## 操作

拖牌至敌人释放，或先点牌再点目标。1 至 8 选牌，Enter 确认首个存活目标。空格结束回合，右键或 Esc 取消。H 打开指南，L 打开日志，F11 切换全屏。点击敌人可以把它的装备固定到顶部。右上角齿轮可切换一至三个对手并重新开始。

## 关卡编辑

复制 levels/01.json 为 levels/02.json，修改 stage、title、floor、background、target_count 和双方初始数值。把第一关的 next 设为 res://levels/02.json，通关界面就会显示进入下一关的按钮。最后一关的 next 留空。进入下一关继承金币，重置手牌、装备和负荷。当前没有跨会话存档。

- target_count 取 1 至 3，enemy_names 提供三个位置的名字。enemy_actions 循环取值，正整数表示攻击，0 表示反向约束。多人战会错开行动并按人数调低攻击力。
- target_slots、player_armor、enemy_armor 按 HEAD、TOP、UNDER、BOTTOM、LEGS、ACC 排列，部位编号为 0 至 5。
- opening 是从左到右的初始手牌。deck 为另外的牌，先洗牌再加入开场手牌。卡牌编号为 0 至 7，见 scripts/rules.gd 的 CARDS。
- scenes/Battle.tscn 负责战场入口。scripts/battle.gd 管理输入、音效与回合时序，rules.gd 负责结算，hud.gd 管理界面，paint.gd 提供共用绘制函数。
- scenes/Card.tscn 和 scenes/Fighter.tscn 可单独复用。art 里是从原版提取的 WebP 图集和 SVG 图标。art/anchors.json 每条记录依次是裁切起点、宽高、显示高度，以及眼、口、胸、胯、六处装备锚点。每种姿态的两条记录分别对应玩家和敌人。脚本 fighter.gd 顶部 ASSET_PATHS 可配置透明替换图。
- 破损、表情、配件为叠加效果，多人模式使用同一敌方立绘的不同色调。

## 自动测试

完成首次导入后在工程目录执行以下命令，godot 可替换为本机 Godot 控制台程序的路径。

    godot --headless --path . --script res://tests/smoke.gd

测试涵盖出牌、状态、牌堆守恒、多人目标、拖放、结果与重开。

## 手牌性能复测

在工程目录运行以下命令。使用图形窗口，保持同一窗口尺寸、显示刷新率和垂直同步设置。脚本依次模拟待机、移鼠、扫牌、拖牌与出牌，每段统计 140 帧后自动退出。

    godot --path . --resolution 1920x1080 --script res://tests/card_performance.gd

输出包含每帧平均时间与分位数（毫秒）、单帧绘制调用次数中位数、全段卡面与 HUD 重绘次数。卡面绘制在 scripts/card_face.gd 中，手牌变换在 scripts/card.gd 中。
