# 《OVERLOAD: PROTOCOL · 神经超载》NSFW 核心玩法与系统架构设计文档

- **版本**：v1.0.0
- **基准工程**：Godot 4.x 原生 2D 工程 (`OverloadGodot/`)
- **对标作品**：《杀戮尖塔》、《Katyusha》、《Last Evil》、《夏日狂想曲》
- **目标平台**：PC 端独立运行 (1920×1080 60FPS Windows EXE / Web 兼容)

---

## 目录
1. [系统定位与整体框架](#一-系统定位与整体框架)
2. [双向负荷与姿态控制系统（Stance & Domination）](#二-双向负荷与姿态控制系统stance--domination)
3. [多图层动态立绘与配件挂载架构（Multi-Layer Socket Pipeline）](#三-多图层动态立绘与配件挂载架构multi-layer-socket-pipeline)
4. [全体系卡牌设计（8 大派系与姿态条件系统）](#四-全体系卡牌设计8-大派系与姿态条件系统)
5. [敌方反向压制与加奈求生博弈机制（Reverse Drain & Struggle）](#五-敌方反向压制与加奈求生博弈机制reverse-drain--struggle)
6. [动效表现、镜头特写与 CG 管线（Tween & Cut-in Pipeline）](#六-动效表现镜头特写与-cg-管线tween--cut-in-pipeline)
7. [代码实现指南（Godot 4 核心模块改造）](#七-代码实现指南godot-4-核心模块改造)
8. [新会话实施路线图（Milestones）](#八-新会话实施路线图milestones)

---

## 一、 系统定位与整体框架

本作是一款融合了**近未来二次元机能风美少女特工题材**与**高深度绅士互动**的 1vN 横版回合制卡牌对战游戏。

### 1.1 核心体验循环
1. **中立对峙**：玩家通过使用拘束具、共振道具、催眠与破甲攻击，剥离敌方防御与服装，压制敌方行动；
2. **姿态压制**：将敌方逼入“姿态 C（双膝跪地）”或“姿态 D（仰卧瘫软）”，进入【玩家支配态】；
3. **体位互动**：解锁并打出专属的“黑丝足交”、“弱点触弄”、“直接插入”等深度体位卡牌，在战场原位通过图层覆盖与物理 Tween 动效展现高冲击力演出；
4. **双向危机**：若敌方成功发动“反向扑倒”，主角加奈转入【被压制态】，开启 3 回合倒计时求生与榨取对抗；
5. **胜负判定**：以快感/负荷值（0~100）决胜，触发全屏绝顶胜利 CG 或加奈沦陷败北 CG。

---

## 二、 双向负荷与姿态控制系统（Stance & Domination）

### 2.1 基础数值体系
- **无传统 HP 概念**，双方以 **Load（负荷值 / 快感值 0~100）** 为唯一胜负指标：
  - 敌方单体 `load >= 100`：该目标彻底绝顶高潮虚脱，失去战斗能力（Dead）；
  - 全体敌方 `dead == true`：战斗胜利，触发全屏白光与【Victory Climax CG】；
  - 加奈 `load >= 100`：主角意志崩溃、意识沦陷，战斗败北，触发【Defeat 堕落榨干 CG】。
- **6 格装备耐久联动（Durability Slots）**：
  - `HEAD`（发夹/目镜）、`TOP`（外套）、`UNDER`（内衣/抹胸）、`BOTTOM`（短裙）、`LEGS`（透肉黑丝）、`ACC`（拘束环/腰带）。
  - 耐久度分为：**完整（>50%）**、**破损（1%~50%）**、**大破（0% BROKEN）**。
  - 耐久归零时，对应部位受到的负荷提升 50% 并解锁对应部位的接触与体位限制。

### 2.2 角色姿态状态机（Stance Machine）
战场上每个角色动态维护一个基础姿态（Pose）：

| 姿态代码 | 状态名称 | 触发条件 | 视觉表现 | 游戏机制影响 |
| :---: | :---: | :--- | :--- | :--- |
| **Pose A** | **中立戒备 (Neutral)** | 负荷 < 40，未受拘束，下装完整 | 经典战斗站姿，手持武器 | 可使用全部常规卡，可正常闪避与防御 |
| **Pose B** | **轻度敏感 (Sensitized)** | 负荷 40~89，或感度翻倍，或任一部位大破 | 双膝微屈内夹，脸颊潮红 | 受到的快感跳字增加，命中率下降 10% |
| **Pose C** | **双膝跪地 (Kneeling)** | 身上有 `bind > 0`（拘束生效中） | 标准跪坐（Seiza），双手被缚 | 防御减半，封锁大招意图，**解锁足交与触弄卡** |
| **Pose D** | **仰卧/瘫软 (Down)** | 负荷 $\ge 90$ 或被击倒/推倒 | 仰卧大开姿态，眼神迷离 | 无法行动，防御归零，**解锁直接插入与终结卡** |

---

## 三、 多图层动态立绘与配件挂载架构（Multi-Layer Socket Pipeline）

继承并扩充 `OverloadGodot/scripts/fighter.gd` 的图元叠加管线。在保持 1vN 战场排布的同时，通过独立层叠实现立绘在战场的实时变化。

### 3.1 复合图层树（Z-Index 排布）
```text
[Fighter Node2D]
 ├── $Shadow        (地面投影与环境光圈)
 ├── $Body          (基础身体姿态: A站姿 / B敏感屈膝 / C双膝跪地 / D仰卧大开)
 ├── $Costume       (6格服装联动: intact / torn / broken)
 ├── $Sockets       (配件挂载插槽)
 │    ├── socket_groin    : 微型跳蛋 / 遥控震动棒 (@Tween 高频抖动)
 │    ├── socket_chest    : 乳夹电极贴片 + 导线
 │    ├── socket_mouth    : 皮质环塞 / 口塞
 │    ├── socket_body     : 高分子发光拘束绳 (龟甲缚)
 │    ├── socket_parasite : 史莱姆果冻流体包裹 + 滴落液滴
 │    └── socket_interact : 局内体位互动图层 (黑丝足部践踏 / 挺进抽插体位)
 ├── $Face          (表情差分: cold / blush / heart / overload)
 └── $Fluids        (体液粒子: 汗珠 / 导电油光泽 / 白浊溅射)
```

### 3.2 资源命名与外挂路径规范（`ASSET_PATHS`）
在 `res://art/` 下组织规范化透明 PNG 资源，支持热替换：
- **身体基础**：
  - 加奈：`art/characters/kana_A.png`, `kana_B.png`, `kana_C.png`, `kana_D.png`
  - 敌人：`art/characters/vesper_A.png`, `vesper_B.png`, `vesper_C.png`, `vesper_D.png`
- **服装破损**：
  - `art/costumes/{char}_{pose}_{slot}_{state}.png`
  - 例如：`vesper_C_BOTTOM_broken.png`, `kana_A_LEGS_torn.png`
- **配件插槽**：
  - `art/sockets/socket_groin_vibrator.png`
  - `art/sockets/socket_chest_clips.png`
  - `art/sockets/socket_mouth_gag.png`
  - `art/sockets/socket_body_rope.png`
  - `art/sockets/socket_parasite_slime.png`
- **体位互动层（`socket_interact`）**：
  - `art/interact/footjob_poseC.png`（加奈黑丝美腿踩踏跪姿目标的独立覆盖层）
  - `art/interact/penetration_poseD.png`（推倒仰卧状态下的交合体位覆盖层）
  - `art/interact/creampie_poseD.png`（终结内射与白浊溢出覆盖层）
  - `art/interact/kana_pinned.png`（加奈被反向扑倒压制的独立立绘层）

---

## 四、 全体系卡牌设计（8 大派系与姿态条件系统）

统一在主抽牌堆流转。卡牌引擎 `rules.gd` 增加 **条件检查函数 `check_card_available(card_id, target)`**，未满足条件时卡面灰显并锁定。

### 4.1 卡牌配置表（完整 12 张卡牌）

| ID | 卡名 | 费 | 类型 | 前置激活条件 | 核心效果 | 视觉表现 |
| :---: | :--- | :---: | :---: | :--- | :--- | :--- |
| **0** | **微型共振跳蛋** | 1 | 器具 | 无 | 挂载 `socket_groin`，每回合初造成 6 点负荷跳字，目标命中率 -25%（最多3层） | 下身挂载配件，持续 `@Tween` 高频微颤 |
| **1** | **高分子拘束绳** | 2 | 拘束 | 无 | 强行将目标压制为 **Pose C（跪姿）**，防御减半，封锁下回合大招，持续 2 回合 | 全身缠绕发光紫色光带，立绘切为跪地 |
| **2** | **乳夹电极贴片** | 1 | 器具 | 无 | 挂载 `socket_chest`，目标每次攻击自身反噬受到相当于 50% 攻击力的负荷刺激 | 胸部挂载电极片，攻击时红电闪烁 |
| **3** | **媚药增敏针剂** | 1 | 感度 | 无 | 施加【高感度】状态，持续 2 回合，后续受到的所有负荷数值翻倍 | 目标立绘体表泛起粉红呼吸晕光 Shader |
| **4** | **史莱姆寄生凝块**| 1 | 寄生 | 无 | 挂载 `socket_parasite`，腐蚀短裙与黑丝各 30 耐久，偷取防御 | 腹部包裹半透明绿色凝胶，滴落粘液粒子 |
| **5** | **外骨骼削衣冲击**| 1 | 破甲 | 目标装备未全大破 | 击碎目标当前耐久最低的一件装备（直接大破） | 破碎刀光打击音效，对应部位爆衣立绘 |
| **6** | **弱点探寻挑弄** | 1 | 接触 | **目标处于 Pose C / D** | 造成 15 点负荷，抽 2 张牌，阻断本轮敌方的反向约束意图 | 特写拉近，指尖触碰敏感点，身体微颤 |
| **7** | **黑丝践踏戏弄** | 2 | 体位 | **目标处于 Pose C 且加奈 LEGS 未破** | 加奈伸腿踩踏抚弄，造成 22 点高额负荷，削减目标下回合 50% 攻击力（羞辱） | 出现 `footjob_poseC` 图层，伴随踩踏动效 |
| **8** | **紧身皮鞭抽打** | 1 | 调教 | **目标处于 Pose C / D** | 抽打受缚目标，基础 10 负荷；目标身上每有 1 层配件/状态额外追加 5 负荷 | 鞭笞音效 + 身体红色抽打伤痕 Shader |
| **9** | **强制推倒压制** | 1 | 姿态 | **目标处于 Pose C** | 强行将目标推倒转为 **Pose D（仰卧）**，清除其全部防御，施加 1 回合失神 | 目标倾倒切换为 Pose D 立绘，震屏 |
| **10**| **连贯抽插挺进** | 2 | 体位 | **目标处于 Pose D 且下装大破** | 双方同时获得负荷（加奈+6，目标+28），目标立绘剧烈撞击微震，阻断反抗 | 激活 `penetration_poseD` 图层，往复冲击 Tween |
| **11**| **深度核心超载内射**| 3 | 终结 | **处于插入态 或 (Pose C/D + 任一装备大破)** | 终极大招！引爆全部配件层数，造成致命过载负荷，触发全屏泛白与绝顶胜利 CG | 全屏泛白爆闪，`creampie` 特效与结算弹窗 |

---

## 五、 敌方反向压制与加奈求生博弈机制（Reverse Drain & Struggle）

### 5.1 敌方行动意图（Intent）扩展
敌方意图池包含：
- **普通反击（Attack）**：攻击加奈，造成负荷并磨损加奈指定部位装备耐久；
- **反向约束扑倒（Reverse Drain / 0 号意图）**：当敌方未被束缚或封锁时，有几率预告该意图。

### 5.2 骑乘压制与 3 回合倒计时机制
一旦敌方的“反向约束”命中加奈：
1. **战场姿态切换**：
   - 加奈立绘切换为 `kana_pinned`（被扑倒压制在身下，衣服凌乱呼吸急促）；
   - 敌方角色移动至加奈上方重叠，播放骑乘/压制待机动效。
2. **压制惩罚规则**：
   - 启动 **3 回合求生倒计时**（界面显示鲜红警报 `PINNED: 3 TURNS REMAINING`）；
   - 玩家每回合基础能量被削减至 2 ⚡；
   - 每回合开始前，加奈强制遭受持续反向榨取（每回合负荷 $+15 \sim 25$）；
   - 加奈 6 格装备每回合随机一件耐久 $-30$。
3. **专属求生卡牌（受制时手牌自动获得/激活）**：
   - **【拼死反抗 / 挣脱】（1⚡）**：累积 50 点挣脱值。挣脱进度达到 100 时，强行推开敌人，恢复中立对峙态；
   - **【咬牙忍耐 / 意志稳固】（1⚡）**：本回合所受的反向榨取负荷降低 60%，并获得 15 点意志护甲。
4. **沦陷结算**：
   - 若 3 回合内未成功挣脱，或加奈负荷达到 100：立即触发意志崩溃，弹出全屏【加奈沦陷败北 Defeat CG】。

---

## 六、 动效表现、镜头特写与 CG 管线（Tween & Cut-in Pipeline）

### 6.1 物理动效（Tween Pipeline）
无需引入庞大的第三方骨骼插件，利用 Godot 原生 `Tween` 实现细腻手感：
1. **跳蛋/震动棒高频震颤**：
   ```gdscript
   var tw = create_tween().set_loops()
   tw.tween_property(socket_node, "position:x", 3.0, 0.03).as_relative()
   tw.tween_property(socket_node, "position:x", -3.0, 0.03).as_relative()
   ```
2. **足交踩踏动效**：
   - 卡牌释放时，加奈黑丝足部覆盖层（`socket_interact`）沿贝塞尔曲线自上而下快速下踏（0.12s），随后慢速回弹（0.25s），伴随目标身体受击凹陷与呻吟飘字。
3. **抽插往复冲击动效**：
   - `penetration` 覆盖层与目标身体绑定，执行周期性挺进位移（`x += 18px, y += 6px`），每达到峰值执行 0.05s 的 Hit Stop 并触发屏幕微晃（Screenshake）。

### 6.2 关键特写与全屏 CG 管线（Cut-in & Fullscreen CG）
1. **斜切特写弹窗（Cut-in CanvasLayer）**：
   - 当打出【黑丝践踏】、【强制推倒】、【深度插入】时，镜头瞬间 Zoom-in（`1.0 -> 1.15`，持续 0.3s），并在屏幕对角线划过带有高光边框的半身特写切片。
2. **终结全屏 CG 弹窗系统（`ResultOverlay.tscn`）**：
   - 根节点为全屏 `CanvasLayer (z-index: 100)`；
   - **胜利绝顶 CG**：加载 `res://art/cg/victory_climax.png`，画面附带全屏过载白光 Shader 爆闪、急促心跳暗角脉动与战后支配日志；
   - **加奈败北 CG**：加载 `res://art/cg/kana_defeat.png`（支持使用已有的 `kana_defeat_cg_00001_.png`），带有大面积爆衣与绝顶失神差分。

---

## 七、 代码实现指南（Godot 4 核心模块改造）

在接下来的代码实现会话中，重点改造以下 4 个核心文件：

### 7.1 `OverloadGodot/scripts/rules.gd`（回合模型扩充）
- **扩充数据结构**：
  ```gdscript
  # unit 字典扩充字段
  "pinned": 0,         # 被压制倒计时 (0未受制, 1~3受制中)
  "struggle": 0,       # 挣脱进度 (0~100)
  "in_penetration": false, # 是否处于插入状态
  ```
- **新增 12 张卡牌数据与姿态校验**：
  - 重写 `CARDS` 常量矩阵；
  - 在 `invalid(i, u)` 中增加姿态与爆衣前置校验。
- **重写回合流结算**：
  - `resolve(u, step)` 增加压制态处理：每回合开始前扣减玩家负荷与倒计时；
  - 增加挣脱值判定与成功脱困逻辑。

### 7.2 `OverloadGodot/scripts/fighter.gd`（图层与配件管线扩充）
- **节点树增加 `$Sockets/Interact` 节点**，用于承载足交、插入等覆盖层；
- **扩充 `ASSET_PATHS`**，接入体位图层与动效播放方法：
  ```gdscript
  func play_interact_anim(type: String) -> void:
      match type:
          "footjob":
              # 播放踩踏 Tween
          "penetration":
              # 播放抽插循环 Tween
          "creampie":
              # 喷溅与白光
  ```
- **扩充 `Face` 表情与体液 Shader**：支持根据 `load` 阶段实时显示潮红、爱心眼、阿黑颜。

### 7.3 `OverloadGodot/scripts/card.gd` 与 `card_face.gd`（卡牌手感与条件显示）
- 当 `rules.invalid(index, target)` 存在前置限制时：
  - 卡牌执行半透明变暗（`modulate = Color(0.6, 0.6, 0.6, 0.7)`）；
  - 卡牌中央浮现一把机能锁图标或红色提示标语。

### 7.4 `OverloadGodot/scenes/Battle.tscn`（新增 CG 弹窗层与特写组件）
- 挂载 `CutinPlayer` 与 `ResultOverlay`；
- 连接 `rules.effect` 信号，在触发大招时播放全屏视觉冲击演出。

---

## 八、 新会话实施路线图（Milestones）

在新会话中，我们按照以下 4 个阶段有序落地编码与资产接入：

- [ ] **Phase 1：规则引擎与卡牌体系重构（`rules.gd`）**
  - 扩充 12 张卡牌配置、姿态前置判定、反向压制 3 回合倒计时与挣脱结算。
  - 运行 headless 测试验证牌堆守恒与逻辑闭环。
- [ ] **Phase 2：立绘容器与体位插槽扩展（`fighter.gd` & `anchors.json`）**
  - 挂载 `socket_interact` 图层，编写足交踩踏、抽插往复与跳蛋微震的 Tween 动效函数。
- [ ] **Phase 3：卡牌 UI 灰度锁定与提示反馈（`card.gd` & `battle.gd`）**
  - 实现未达条件时的卡牌灰显锁定、悬停红字提示与出牌吸附校验。
- [ ] **Phase 4：终结技特写、全屏 CG 弹窗与音画贯通**
  - 接入 Cut-in 斜切特写动画；
  - 接入加奈败北 CG 与敌方绝顶胜利 CG 弹窗层；
  - 完整导出测试并提供 Windows 64 位 EXE 运行验证。

---

*文档说明：本设计文档已完成所有细节对齐与架构定义，在新会话中可直接作为开发实施的唯一权威蓝本。*
