# 《OVERLOAD: PROTOCOL · 神经超载》开发交接文档（HANDOFF）

> **常驻维护规则**：本文档为 `/home/ubuntu/Sheji` 开发工作区的核心交接与进度基线。**每完成一个阶段性任务（Phase 0 ~ Phase 4 或任意架构/规则/资产变更），必须立即同步更新本文档**中的「阶段进度表」、「代码与资产变更清单」、「测试验证记录」及「更新日志」。

---

## 一、项目概览与参考源

| 项目 | 位置 / 说明 |
| :--- | :--- |
| **当前开发工作区** | `/home/ubuntu/Sheji/` |
| **上游代码仓库** | `https://github.com/Apermanent11/papa-you-tata`（基线版本 `v0.1.0`，commit `5ab6cb4`） |
| **本地克隆目录** | `/home/ubuntu/Sheji/papa-you-tata/OverloadGodot/`（已克隆并适配 Godot 4.3） |
| **核心系统设计文档** | `/home/ubuntu/game/NSFW_SYSTEM_DESIGN.md` |
| **完整玩法需求文档** | `/home/ubuntu/game/RESTRAINT_PROTOCOL_REQUIREMENTS.md` |
| **美术/生图交接文档** | `/home/ubuntu/game/HANDOFF.md`（含 Colab ComfyUI 状态与已有 CG 资产） |
| **交付范围** | 仅改造 `OverloadGodot/`（含引擎兼容适配与自动化测试闭环）；暂不同步网页版 `index.html`，暂不重新导出 Windows EXE |

---

## 二、本机运行与测试环境

- **Godot 引擎**：`/home/ubuntu/.local/bin/godot`（`4.3.stable.official.77dcf97d8`）
  - 上游 `project.godot` 声明为 `4.8` / `GL Compatibility`，Phase 0 需将 `config/features` 兼容适配至 `4.3` 并确认脚本语法零警告/零报错。
- **Headless 自动化测试命令**：
  ```bash
  /home/ubuntu/.local/bin/godot --headless --path /home/ubuntu/Sheji/papa-you-tata/OverloadGodot --script res://tests/smoke.gd
  ```
- **已有可复用 CG 资产（位于 `/home/ubuntu/game/`）**：
  - 败北 CG 源图：`/home/ubuntu/game/wdnmd_02_defeat_wide_00001_.png` → 接入为 `res://art/cg/kana_defeat.png`
  - 胜利 CG 源图：`/home/ubuntu/game/wdnmd_03_from_behind_bed_00001_.png` → 接入为 `res://art/cg/victory_climax.png`

---

## 三、已对齐的核心设计方案（定盘规格）

### 3.1 文本口径与美术策略
- **文案风格**：直白绅士中文卡名、状态名与战斗日志。
- **美术策略**：代码与程序矢量/占位图先行，全部立绘、破衣、配件、体位互动、卡面、Cut-in 与全屏 CG 均支持 `res://art/` 同名 PNG 无缝热替换。

### 3.2 完整卡池配置（8 大派系 · 17 张主卡 + 2 张临时求生卡）

> **牌堆守恒规则**：ID `0 ~ 16` 为主牌组卡牌（均编入 `levels/01.json`）；ID `17 ~ 18` 为被压制态动态注入的临时求生手牌，**回合结束直接移除，绝不洗入主抽牌堆或弃牌堆**。

| ID | 卡名 | 费 | 派系 | 前置激活条件 | 核心结算效果 |
| :---: | :--- | :---: | :--- | :--- | :--- |
| **0** | 微型共振跳蛋 | 1 | 器具 | 目标跳蛋 < 3 层 | 挂载 `socket_groin`，回合初每层 +6 负荷，攻击命中率 -25%（受导电暴击 ×1.5） |
| **1** | 高分子拘束绳 | 2 | 拘束 | 无 | 强行压制为 **Pose C（跪姿）** 持续 2 回合，防御减半，封锁下一次攻击 |
| **2** | 乳夹电极贴片 | 1 | 器具 | 目标电极 < 3 层 | 挂载 `socket_chest`，目标攻击时每层反噬 50% 攻击力负荷（受导电暴击 ×1.5） |
| **3** | 媚药增敏针剂 | 1 | 感度 | 无 | 施加【高感度】2 回合，目标后续受到的所有负荷 ×2 |
| **4** | 史莱姆寄生凝块 | 1 | 寄生 | 无 | 挂载 `socket_parasite`，腐蚀短裙(3)与黑丝(4)耐久各 -30，并偷取目标防御（最多 8 点转为己方意志护甲） |
| **5** | 外骨骼削衣冲击 | 1 | 破甲 | 目标存在未大破装备 | 击碎目标当前耐久最低的 1 件装备（直接大破） |
| **6** | 弱点探寻挑弄 | 1 | 支配 | 无（Pose C/D 强化） | 基础 +8；目标处于 **Pose C/D** 时穿透造成 +15 负荷、抽 2 张牌并阻断本轮反向约束 |
| **7** | 频率超载 | 1 | 器具 | 目标存在跳蛋或电极 | 引爆所有跳蛋/电极，造成 `(probe + pulse) * 10` 负荷（受导电暴击 ×1.5）并剧烈微颤 |
| **8** | 皮质环状口塞 | 1 | 拘束 | 无 | 挂载 `socket_mouth`，施加阻断（封锁反向约束/特殊指令）2 回合，快感抗性降低（所受负荷 +30%） |
| **9** | 紧身皮鞭抽打 | 1 | 调教 | **目标处于 Pose C/D** | 抽打受缚目标：基础 10 负荷 + 目标身上每层配件/状态追加 5 负荷，触发红痕特效 |
| **10** | 导电润滑凝胶 | 1 | 感度 | 无 | 清除目标全部防御，施加【导电】2 回合，后续所有器具/电击/震动类负荷暴击 ×1.5 |
| **11** | 催眠怀表 | 1 | 催眠 | 无 | 叠加 1 层催眠；**叠满 3 层时**立刻清空层数、掠夺目标下 1 回合行动权（硬控跳过 + 爱心眼差分） |
| **12** | 拘束服换装协议 | 2 | 剥离 | **Pose C/D 且任一装备大破且未换装** | 永久切换为紧身拘束皮衣外观（`outfit_bound = true`），目标攻击力永久 -40%，所受负荷 +25% |
| **13** | 黑丝践踏戏弄 | 2 | 体位 | **Pose C 且加奈 LEGS 未大破** | 激活 `footjob_poseC` 图层与踩踏动效，+22 负荷，削减目标下回合 50% 攻击力，触发斜切 Cut-in |
| **14** | 强制推倒压制 | 1 | 姿态 | **目标处于 Pose C** | 强行推倒为 **Pose D（仰卧）**，清除全部防御并施加 **1 回合硬失神**（跳过下次行动），触发斜切 Cut-in |
| **15** | 连贯抽插挺进 | 2 | 体位 | **Pose D 且下装(BOTTOM)大破** | 进入单目标独占 `in_penetration`，激活 `penetration_poseD` 与往复抽插 Tween；加奈 +6、目标 +28 负荷并阻断反抗，触发斜切 Cut-in |
| **16** | 深度核心超载内射 | 3 | 终结 | **`in_penetration` 或 (Pose C/D + 任一大破)** | 终结技！引爆全部配件与状态层数，触发 `creampie` 全屏白光与【胜利绝顶 CG】 |
| **17** | 拼死反抗 / 挣脱 | 1 | 求生 | **仅加奈处于被压制态可用** | 临时求生卡，挣脱进度 +50；达到 100 时立刻推开压制者、解除压制并恢复常规手牌 |
| **18** | 咬牙忍耐 / 意志稳固 | 1 | 求生 | **仅加奈处于被压制态可用** | 临时求生卡，本回合所受反向榨取负荷 -60%，并获得 15 点意志护甲 |

### 3.3 姿态状态机与机制边界
- **姿态判定优先级（`pose(u)`）**：
  1. `D`：`dead == true` 或 `down > 0` 或 `load >= 90`
  2. `C`：`bind > 0`
  3. `B`：`load >= 40` 或 `sens > 0` 或任意装备耐久为 `0`
  4. `A`：其余默认中立站姿
- **防雪球平衡边界**：
  - `Pose D` 推倒（`down`）施加 1 回合硬失神（跳过下次行动并防御归零）；回合结算后递减恢复。
  - `in_penetration`（插入态）为**单目标独占**：同一时间最多 1 名敌人处于插入态；对其他目标发动推倒/插入会清除原目标的插入态；若目标摆脱 `Pose D` 或阵亡则自动退出插入态。
  - 催眠（`hypno`）满 3 层时立即清空层数并赋予 1 回合 `stun`（跳过下次行动）。
  - 换装协议（`outfit_bound`）每名目标仅可触发 1 次，生效后永久持续（攻击 -40%，受负荷 +25%）。

### 3.4 反向压制与 3 回合求生倒计时（1vN 规则）
- **触发**：敌方行动为 `0`（反向约束扑倒）且未被阻断/失神，且当前加奈未被压制（多人战不叠加二次压制）时命中。
- **状态记录**：`player.pinned = 3`、`player.pinner = u.i`、`player.struggle = 0`、`player.endure = false`。
- **压制期间规则**：
  - 玩家每回合能量上限降为 **2⚡**；
  - 常规手牌全部灰显锁定（不可打出）；
  - 每回合开始自动向手牌尾部追加 2 张临时求生卡（ID `17` 挣脱 + ID `18` 忍耐，带 `temp: true` 标记，回合末直接销毁）；
  - 敌方回合压制者执行骑乘反榨（基础 18~24 负荷，若玩家打出了【咬牙忍耐】则本次反榨负荷 -60% 再经意志护甲吸收）并随机磨损加奈 1 件未破装备 `-30` 耐久；其余存活敌人按常规逻辑行动但无法重复触发压制；
  - 压制者倒下或 `player.struggle >= 100` 时立即推开压制者、清除 `pinned / pinner / struggle`，恢复常规手牌可用；
  - 若压制倒计时 `player.pinned` 递减归零仍未脱困，或加奈 `load >= 100`，立即判定败北并弹出【加奈沦陷败北 CG】。

### 3.5 图层热替换与 CG 路径规范
所有路径优先读取外部图片，不存在时自动回退至程序矢量/原图集渲染：
- **身体姿态**：`res://art/characters/{kana|vesper}_{A|B|C|D}.png`
- **服装差分**：`res://art/costumes/{char}_{pose}_{SLOT}_{intact|torn|broken|bound}.png`
- **配件插槽**：`res://art/sockets/socket_{groin|chest|mouth|body|parasite}.png`
- **体位互动层 (`$Sockets/Interact`)**：
  - `res://art/interact/footjob_poseC.png`
  - `res://art/interact/penetration_poseD.png`
  - `res://art/interact/creampie_poseD.png`
  - `res://art/interact/kana_pinned.png`
- **卡牌卡面**：前 8 张默认复用 `res://art/cards.webp`；所有 ID `0~18` 均优先检测 `res://art/cards/card_{id}.png` 热替换，未提供时新增卡牌采用程序化 Q 版矢量绘制。
- **Cut-in 与全屏 CG**：
  - `res://art/cg/victory_climax.png`（胜利绝顶 CG）
  - `res://art/cg/kana_defeat.png`（加奈败北 CG）
  - `res://art/cutin/{footjob|pushdown|penetration|creampie}.png`（无切片图时程序渲染斜切角色特写框）

---

## 四、阶段实施路线图与进度跟踪

| 阶段 | 任务内容 | 状态 | 完成时间 / 备注 |
| :--- | :--- | :---: | :--- |
| **Phase 0** | 克隆 `papa-you-tata` (`v0.1.0`)、Godot 4.3 兼容适配、跑通原始 `smoke.gd` 基线、拷贝接入现有胜败 CG 资产 | ✅ 已完成 | 2026-12-27；`FAILURES: 0` |
| **Phase 1** | 重构 `scripts/rules.gd` 与 `levels/01.json`：17 主卡 + 2 求生卡、姿态机、单目标插入独占、催眠/换装/导电/口塞、3 回合压制倒计时与求生结算 | ✅ 已完成 | 2026-12-27；58 项规则断言 `FAILURES: 0` |
| **Phase 2** | 扩展 `scripts/fighter.gd` 与 `scenes/Fighter.tscn`：`$Sockets/Interact` 体位图层、新增配件/红痕/催眠/换装程序渲染、热替换目录探测、原生 Tween 动效（跳蛋抖动、踩踏、抽插、压制叠位） | ✅ 已完成 | 2026-12-27；已完成脚本/场景编译与图层接口落地 |
| **Phase 3** | 改造 `scripts/card.gd`、`scripts/card_face.gd`、`scripts/battle.gd`、`scripts/hud.gd`：19 张卡视觉补齐、未达条件/被压制态灰显锁图标与红字提示、顶部/角色压制倒计时与挣脱进度 HUD | ✅ 已完成 | 2026-12-27；已完成并与 Phase 4 联合验证 |
| **Phase 4** | 接入斜切特写弹窗（Cut-in）、全屏胜败 CG 弹窗层（`Battle.tscn` / `hud.gd`）、全面扩充 `tests/smoke.gd` 并通过 Godot 4.3 headless 全绿回归测试 | ✅ 已完成 | 2026-12-27；36 项端到端 + 58 项规则测试 `FAILURES: 0` |

---

## 五、代码与资产变更清单

### Phase 0（环境与基线）
- 克隆仓库 `Apermanent11/papa-you-tata` (`v0.1.0`) 至 `/home/ubuntu/Sheji/papa-you-tata/`。
- 修改 `OverloadGodot/project.godot`：`config/features` 从 `"4.8"` 适配为 `"4.3"`。
- 创建热替换美术目录：`OverloadGodot/art/{cg,cards,characters,costumes,sockets,interact,cutin}/`。
- 拷贝接入默认 CG 资产：
  - `art/cg/kana_defeat.png` ← `/home/ubuntu/game/wdnmd_02_defeat_wide_00001_.png`
  - `art/cg/victory_climax.png` ← `/home/ubuntu/game/wdnmd_03_from_behind_bed_00001_.png`
- 执行 `godot --headless --import` 生成 `.godot` 缓存及新增 PNG `.import` 文件。

### Phase 3 & Phase 4（UI 锁定、Cut-in 特写、CG 结算与完整回归）
- 更新 `OverloadGodot/scripts/card.gd` 与 `OverloadGodot/scripts/card_face.gd`：
  - 新增 `locked_reason` 锁定状态；未满足姿态/装备/压制条件时卡面灰显并绘制机能锁徽章，悬停 Tooltip 显示红色限制提示 `⚠ ...`；
  - 保留前 8 张 `cards.webp` 图集绘制，新增卡（ID `8~18`）实现 Q 版程序矢量插画（`7` 为频率超载自定义绘制），并全部支持 `res://art/cards/card_{id}.png` 热替换。
- 更新 `OverloadGodot/scenes/Battle.tscn`、`OverloadGodot/scripts/battle.gd` 与 `OverloadGodot/scripts/hud.gd`：
  - 新增 `CutinPlayer` 节点（`z_index = 85`）与 `trigger_cutin()` / `draw_cutin()`，打出黑丝践踏、强制推倒、连贯抽插、核心内射时触发斜切特写弹窗与镜头微缩放 `_trigger_camera_zoom()`；
  - 接入压制倒计时警报条 `PINNED: N TURNS REMAINING · 挣脱 X%`，支持直接点击加奈/拖放释放求生卡，敌方压制者自动骑乘叠位；
  - 适配能量槽上限显示（`2` 或 `3`）、双列 `deck/discard` 面板展示 17 张主卡；
  - 结算弹窗 `result` 接入 `res://art/cg/victory_climax.png` 与 `res://art/cg/kana_defeat.png`。
- 重写 `OverloadGodot/tests/smoke.gd`：整合 36 项规则 + `Battle.tscn` 全场景交互回归测试。

### Phase 2（立绘多图层管线与原生 Tween 动效）
- 更新 `OverloadGodot/scenes/Fighter.tscn`：在 `$Sockets` 下新增 `$Sockets/Interact` 子节点。
- 更新 `OverloadGodot/scripts/fighter.gd`：
  - 新增 `_resolve_art()` 自动检测 `ASSET_PATHS` 与 `res://art/{characters,costumes,sockets,interact,face}/` 热替换资源；
  - 扩充程序渲染：换装紧身漆皮拘束衣（`outfit_bound`）、鞭痕（`whip`）、导电蓝光粒子（`cond`）、催眠爱心眼与涎水、跳蛋高频微颤；
  - 实现 `$Sockets/Interact` 绘制（`kana_pinned`、`footjob_poseC`、`penetration_poseD`、`creampie_poseD`）；
  - 新增 `play_interact_anim(kind)` 与 `set_pinned_ride(active, target_pos)` 原生 Tween 动效。

### Phase 1（规则引擎与首关牌组重构）
- 重写 `OverloadGodot/scripts/rules.gd`：
  - 扩充 `CARDS` 为 17 张主卡（ID `0~16`，覆盖全部 8 大派系）+ 2 张临时求生卡（ID `17~18`，`temp: true` 不入牌堆）；
  - 扩展 `unit()` 状态字段：`cond`, `hypno`, `stun`, `down`, `weak`, `whip`, `outfit_bound`, `in_penetration`, `pinned`, `pinner`, `struggle`, `endure`；
  - 新增 `check_card_available()`、`card_blocked_for_all()`、`clear_penetration()`、`release_pin()`、`inject_survival_cards()`、`stack_count()` 与 `interact` 信号；
  - 实现姿态机（`D` > `C` > `B` > `A`）、单目标插入独占、催眠 3 层掠夺行动权、换装永久减攻/增伤、导电 ×1.5 暴击、3 回合反向压制倒计时与求生脱困/沦陷结算。
- 重写 `OverloadGodot/levels/01.json`：
  - 配置 22 张主卡实战牌组（覆盖 ID `0~16` 全部主卡），固定开局 5 张 `[1,0,5,10,6]`，平衡意图循环 `[12, 14, 0, 18, 14, 0]`。
- 新增 `OverloadGodot/tests/smoke_rules_p1.gd`：58 项规则与边界单元测试。

---

## 六、测试验证记录

- **Phase 3 & 4 完整回归测试（2026-12-27）**：
  - 场景端到端回归：`/home/ubuntu/.local/bin/godot --headless --path /home/ubuntu/Sheji/papa-you-tata/OverloadGodot --script res://tests/smoke.gd` → **36 项全 PASS，`FAILURES: 0`**。
  - 规则全覆盖单测：`/home/ubuntu/.local/bin/godot --headless --path /home/ubuntu/Sheji/papa-you-tata/OverloadGodot --script res://tests/smoke_rules_p1.gd` → **58 项全 PASS，`FAILURES: 0`**。
- **Phase 1 规则引擎测试（2026-12-27）**：
  - 命令：`/home/ubuntu/.local/bin/godot --headless --path /home/ubuntu/Sheji/papa-you-tata/OverloadGodot --script res://tests/smoke_rules_p1.gd`
  - 结果：**58 项断言全部 PASS，`FAILURES: 0`**（覆盖 17 主卡+2 求生卡、姿态 C/D 转换、单目标插入独占、催眠 3 层控场、换装永久减攻增伤、3 回合压制求生与主牌堆守恒）。
- **Phase 0 基线测试（2026-12-27）**：
  - 命令：`/home/ubuntu/.local/bin/godot --headless --path /home/ubuntu/Sheji/papa-you-tata/OverloadGodot --script res://tests/smoke.gd`
  - 结果：**全部 PASS，`FAILURES: 0`**（无 Godot 4.3 兼容报错）。

---

## 七、更新日志

- **2026-12-27（Phase 3 & Phase 4 完成）**：完成卡牌锁定反馈、19 张卡视觉补齐、斜切 Cut-in、压制 HUD 与骑乘叠位、全屏胜败 CG 结算弹窗及 `tests/smoke.gd` 全套扩展回归；Godot 4.3 headless 下 `smoke.gd`（36 项）与 `smoke_rules_p1.gd`（58 项）均 `FAILURES: 0`，全部阶段完成。
- **2026-12-27（Phase 2 完成）**：完成 `Fighter.tscn` 与 `fighter.gd` 多图层管线、热替换路径探测、新增状态渲染及体位/骑乘 Tween 动效扩展；准备进入 Phase 3（`card.gd`、`card_face.gd`、`battle.gd`、`hud.gd` UI 锁定与压制反馈）。
- **2026-12-27（Phase 1 完成）**：完成 `scripts/rules.gd` 与 `levels/01.json` 重构，全部 17 张主卡 + 2 张临时求生卡、姿态机、单目标插入独占与 3 回合反向压制求生机制通过 58 项 headless 断言验证（`FAILURES: 0`）；准备进入 Phase 2（`fighter.gd` 与 `Fighter.tscn` 多图层与体位 Tween 动效扩展）。
- **2026-12-27（Phase 0 完成）**：完成上游仓库拉取、Godot 4.3 适配、热替换美术目录与默认胜败 CG 接入，并跑通原始 `smoke.gd` 基线（`FAILURES: 0`）；准备进入 Phase 1（`rules.gd` 与 `levels/01.json` 规则重构）。
- **2026-12-27（初始化）**：完成需求文档（`RESTRAINT_PROTOCOL_REQUIREMENTS.md`）、系统设计文档（`NSFW_SYSTEM_DESIGN.md`）与上游仓库 `Apermanent11/papa-you-tata` (`v0.1.0`) 的全面对齐；完成深度访谈并定盘 17 主卡 + 2 求生卡体系、反向压制 3 回合求生规则、防雪球姿态边界、资源热替换规范及 5 阶段实施计划，创建本交接文档。
