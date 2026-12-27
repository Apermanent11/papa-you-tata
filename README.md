# 爬爬又塔塔 · 神经超载

**OVERLOAD: PROTOCOL** 是一款回合制卡牌战斗游戏。第一关「雨夜天台」中，你可以挑战一至三名对手。观察敌人的行动意图，选择破甲、控制或攻击，让所有对手的负荷先达到 100。

## 开始游戏

- **Windows 64 位**　从 [Releases](https://github.com/Apermanent11/papa-you-tata/releases/latest) 下载 `OVERLOAD-Windows-x64.zip`，解压后打开 `OVERLOAD.exe`。
- **离线网页版**　[下载 index.html](https://github.com/Apermanent11/papa-you-tata/raw/refs/heads/main/index.html)，用桌面浏览器打开。图片已内嵌，无需安装 Godot 或启动服务器。
- **编辑关卡**　下载并解压仓库源码，用 Godot 4.8 导入 [OverloadGodot/project.godot](OverloadGodot/project.godot)。等首次资源导入完成后按 F5 运行。

网页版与 Godot 版各自独立。修改 Godot 关卡不会更新网页版。

## 战斗操作

| 操作 | 鼠标或键盘 |
| --- | --- |
| 出牌 | 把牌拖到敌人身上，或依次点击卡牌和目标 |
| 快速攻击 | 按 1–8 选牌，按 Enter 攻击首个存活目标 |
| 取消选择 | 右键或 Esc |
| 结束回合 | 空格 |
| 查看指南或战斗日志 | H 或 L |

## Godot 工程

第一关的数据在 [levels/01.json](OverloadGodot/levels/01.json)，卡牌效果和战斗结算在 [rules.gd](OverloadGodot/scripts/rules.gd)。新增关卡、测试和 Windows 导出步骤见 [工程说明](OverloadGodot/README.md)。
