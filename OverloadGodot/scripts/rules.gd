extends RefCounted

# 无渲染依赖的回合模型。每个敌人的行动拆成步骤，允许播放动画或用测试直接推进。
signal effect(unit: Dictionary, message: String, color: Color, strength: int)
signal interact(unit: Dictionary, kind: String, card_id: int)

const SLOTS = ["HEAD", "TOP", "UNDER", "BOTTOM", "LEGS", "ACC"]
const PARTS = ["发夹", "外套", "内衣", "短裙", "黑丝", "拘束带"]
const MAIN_CARD_COUNT = 17
const CARD_STRUGGLE = 17
const CARD_ENDURE = 18

# [0:name, 1:cost, 2:type, 3:icon, 4:color, 5:line1, 6:line2, 7:desc]
const CARDS = [
	["微型共振跳蛋", 1, "器具", "wave", "63dafa", "每回合负荷 +6", "命中率 −25%", "挂载至下身插槽，回合初每层造成 6 点负荷并使命中率降低 25%，最多叠加 3 层。导电态暴击 ×1.5。"],
	["高分子拘束绳", 2, "拘束", "chain", "c196ff", "强制跪地 2 回合", "防御减半 · 封攻", "全身缠绕拘束绳压制为 Pose C（跪姿），防御减半并封锁下一次攻击。"],
	["乳夹电极贴片", 1, "器具", "bolt", "ffd455", "攻击时反噬", "50% 攻击负荷", "挂载至胸部插槽，目标攻击时每层反噬相当于 50% 攻击力的负荷，最多 3 层。导电态暴击 ×1.5。"],
	["媚药增敏针剂", 1, "感度", "heart", "ff94bf", "高感度 ×2", "所受负荷翻倍", "施加高感度状态 2 回合，目标后续受到的所有负荷数值翻倍。"],
	["史莱姆寄生凝块", 1, "寄生", "gel", "58e9af", "短裙黑丝 −30", "偷取最多 8 防御", "挂载寄生史莱姆，腐蚀短裙与黑丝各 30 耐久，并偷取目标最多 8 点防御转为己方护甲。"],
	["外骨骼削衣冲击", 1, "破甲", "break", "ff9959", "击碎耐久最低", "的 1 件装备", "精准击碎目标剩余耐久最低的一件装备，直接进入大破差分（对应部位负荷 ×1.5）。"],
	["弱点探寻挑弄", 1, "支配", "target", "ff8871", "负荷 +8，跪/卧", "+15 抽 2 阻断", "对 Pose C/D 目标穿透造成 15 点负荷、抽 2 张牌并阻断本轮反向扑倒意图。"],
	["频率超载", 1, "器具", "bolt", "3ee8ff", "引爆跳蛋与电极", "每层 +10 负荷", "需要目标存在跳蛋或电极，瞬间拉满震动频率造成 (跳蛋+电极)×10 负荷，导电态暴击 ×1.5。"],
	["皮质环状口塞", 1, "拘束", "chain", "d48cff", "阻断 2 回合", "所受负荷 +30%", "挂载嘴部口塞，封锁反向扑倒与特殊指令 2 回合，同时降低快感抗性（所受负荷 +30%）。"],
	["紧身皮鞭抽打", 1, "调教", "attack", "ff5e78", "跪/卧可用 +10", "每层状态 +5", "需要目标处于 Pose C/D。抽打受缚目标造成 10 基础负荷，目标每有 1 层配件或状态追加 5 负荷。"],
	["导电润滑凝胶", 1, "感度", "gel", "46f0d2", "清空全部防御", "器具电击 ×1.5", "泼洒导电凝胶，清除目标全部防御并施加 2 回合导电状态，跳蛋/电极/频率超载暴击 ×1.5。"],
	["催眠怀表", 1, "催眠", "heart", "ff77d6", "叠加催眠层数", "满 3 层掠夺回合", "摇晃怀表叠加催眠 1 层；叠满 3 层立即清空层数，令目标陷入爱心眼失神并跳过下次行动。"],
	["拘束服换装协议", 2, "剥离", "crown", "e178ff", "跪/卧+大破可用", "永久减攻增伤", "需要目标处于 Pose C/D 且至少一件装备大破。强行换上紧身拘束皮衣，永久攻击 −40%、所受负荷 +25%。"],
	["黑丝践踏戏弄", 2, "体位", "legs", "ff7ca8", "跪姿+黑丝未破", "负荷 +22 · 减攻", "需要目标处于 Pose C 且加奈黑丝未大破。黑丝美腿踩踏抚弄，造成 22 负荷并令下回合攻击 −50%。"],
	["强制推倒压制", 1, "姿态", "bottom", "ff6b8b", "跪姿转为仰卧", "清防 + 1回合失神", "需要目标处于 Pose C。将目标强行推倒为 Pose D（仰卧），清除全部防御并施加 1 回合硬失神。"],
	["连贯抽插挺进", 2, "体位", "heart", "ff4d88", "仰卧+下装大破", "敌+28 己+6 插入", "需要目标处于 Pose D 且短裙大破。进入单目标独占插入态，造成 28 负荷（加奈 +6）并阻断反抗。"],
	["深度核心超载内射", 3, "终结", "bolt", "ff3366", "插入或跪/卧大破", "引爆全层绝顶", "目标处于插入态，或处于 Pose C/D 且任一装备大破时可用。引爆全部层数触发全屏白光与绝顶 CG。"],
	["拼死反抗 / 挣脱", 1, "求生", "break", "ffad42", "被压制专属", "挣脱进度 +50%", "临时求生卡（不入牌堆）。挣脱进度满 100 时立刻推开压制者并解除压制态。"],
	["咬牙忍耐 / 意志稳固", 1, "求生", "shield", "62d8ff", "被压制专属", "反榨−60% 护甲+15", "临时求生卡（不入牌堆）。本回合所受反向榨取负荷降低 60%，并获得 15 点意志护甲。"]
]

var level: Dictionary
var player: Dictionary
var foes := []
var turn := 1
var energy := 3
var max_energy := 3
var gold := 0
var phase := "player"
var deck := []
var hand := []
var discard := []
var logs := []
var uid := 0

func start(path: String, count := 0, carry := -1):
	level = JSON.parse_string(FileAccess.get_file_as_string(path))
	gold = int(level.gold) if carry < 0 else carry
	turn = 1
	phase = "player"
	max_energy = 3
	energy = max_energy
	player = unit(-1)
	foes.clear()
	logs.clear()
	for i in range(count if count > 0 else int(level.target_count)):
		var u = unit(i)
		foes.append(u)
	for u in foes:
		plan(u)
	deck = level.deck.map(func(v): return int(v))
	deck.shuffle()
	var opening = level.opening.duplicate()
	opening.reverse()
	for v in opening:
		deck.append(int(v))
	discard.clear()
	hand.clear()
	draw_cards(opening.size())
	record("进入 %s · %s  /  1 v %d" % [level.floor, level.title, foes.size()])

func unit(i: int) -> Dictionary:
	var armor = level.player_armor if i < 0 else level.enemy_armor
	return {
		"i": i,
		"name": "KANA" if i < 0 else level.enemy_names[i],
		"load": 0,
		"armor": armor.map(func(v): return int(v)),
		"shield": 0 if i < 0 else int(level.defense),
		"probe": 0,
		"pulse": 0,
		"gel": 0,
		"bind": 0,
		"seal": 0,
		"mute": 0,
		"sens": 0,
		"cond": 0,
		"hypno": 0,
		"stun": 0,
		"down": 0,
		"weak": 0,
		"whip": 0,
		"outfit_bound": false,
		"in_penetration": false,
		"pinned": 0,
		"pinner": -1,
		"struggle": 0,
		"endure": false,
		"dead": false,
		"power": 0,
		"slot": 0
	}

func plan(u):
	var t = turn - 1 + u.i
	var raw = int(level.enemy_actions[t % level.enemy_actions.size()])
	var scaled = ceili(raw * [1.0, 0.72, 0.55][foes.size() - 1])
	if scaled > 0 and u.outfit_bound:
		scaled = maxi(1, ceili(scaled * 0.6))
	if scaled > 0 and u.weak > 0:
		scaled = maxi(1, ceili(scaled * 0.5))
	u.power = scaled
	u.slot = int(level.target_slots[t % level.target_slots.size()])

func record(msg):
	logs.append("T%02d   %s" % [turn, msg])

func draw_cards(n):
	var total = 0
	for k in range(n):
		if hand.size() >= 8:
			break
		if deck.is_empty():
			if discard.is_empty():
				break
			deck = discard.duplicate()
			deck.shuffle()
			discard.clear()
			record("弃牌重新洗入抽牌堆")
		uid += 1
		hand.append({"id": deck.pop_back(), "uid": uid, "temp": false})
		total += 1
	return total

func inject_survival_cards():
	remove_temp_cards()
	for sid in [CARD_STRUGGLE, CARD_ENDURE]:
		uid += 1
		hand.append({"id": sid, "uid": uid, "temp": true})

func remove_temp_cards():
	hand = hand.filter(func(c): return not c.get("temp", false))

static func is_survival_card(card_id: int) -> bool:
	return card_id == CARD_STRUGGLE or card_id == CARD_ENDURE

static func pose(u) -> String:
	if u.dead:
		return "D"
	if u.get("down", 0) > 0 or u.load >= 90:
		return "D"
	if u.bind > 0:
		return "C"
	if u.load >= 40 or u.sens > 0 or 0 in u.armor:
		return "B"
	return "A"

static func stack_count(u) -> int:
	return (
		u.probe + u.pulse + u.gel + int(u.bind > 0) + int(u.mute > 0)
		+ int(u.sens > 0) + int(u.cond > 0) + u.hypno + int(u.outfit_bound)
		+ int(u.in_penetration)
	)

static func states(u) -> Array:
	var result = []
	for e in [
		["probe", 0, "跳蛋"],
		["pulse", 2, "电极"],
		["bind", 1, "拘束"],
		["mute", 8, "口塞"],
		["sens", 3, "高感"],
		["gel", 4, "寄生"],
		["cond", 10, "导电"],
		["hypno", 11, "催眠"],
		["stun", 14, "失神"],
		["weak", 13, "羞辱"]
	]:
		if u.get(e[0], 0):
			result.append([e[2], u[e[0]], CARDS[e[1]][4], CARDS[e[1]][3]])
	if u.get("outfit_bound", false):
		result.append(["皮衣", 1, CARDS[12][4], CARDS[12][3]])
	if u.get("in_penetration", false):
		result.append(["插入", 1, CARDS[15][4], CARDS[15][3]])
	if u.get("pinned", 0) > 0:
		result.append(["压制", u.pinned, "ff4268", "chain"])
	if u.get("endure", false):
		result.append(["忍耐", 1, CARDS[18][4], CARDS[18][3]])
	return result

func clear_penetration(except_unit = null):
	for f in foes:
		if f != except_unit and f.in_penetration:
			f.in_penetration = false

func release_pin(reason_msg := "挣脱压制"):
	if player.pinned <= 0:
		return
	player.pinned = 0
	player.pinner = -1
	player.struggle = 0
	player.endure = false
	player.bind = 0
	player.mute = 0
	remove_temp_cards()
	record("加奈%s · 恢复中立对峙态" % reason_msg)
	effect.emit(player, reason_msg, Color("62f5b8"), 2)

func check_card_available(card_id: int, u) -> String:
	if CARDS[card_id][1] > energy:
		return "能量不足"
	if player.pinned > 0:
		if not is_survival_card(card_id):
			return "被压制中 · 常规卡牌锁定"
		return ""
	if is_survival_card(card_id):
		return "仅在被压制时可用"
	if not u or u.dead:
		return "目标不可用"
	var p = pose(u)
	match card_id:
		0:
			if u.probe >= 3:
				return "跳蛋已挂满 3 层"
		2:
			if u.pulse >= 3:
				return "电极已挂满 3 层"
		5:
			if u.armor.max() == 0:
				return "该目标装备已全部大破"
		7:
			if u.probe + u.pulse <= 0:
				return "需要目标挂载跳蛋或电极"
		9:
			if p not in ["C", "D"]:
				return "需要目标处于跪姿或仰卧"
		12:
			if u.outfit_bound:
				return "已穿戴拘束皮衣"
			if p not in ["C", "D"] or 0 not in u.armor:
				return "需要跪/卧且至少一件装备大破"
		13:
			if p != "C":
				return "需要目标处于跪姿 (Pose C)"
			if player.armor[4] <= 0:
				return "加奈黑丝已大破无法施展"
		14:
			if p != "C":
				return "需要目标处于跪姿 (Pose C)"
		15:
			if p != "D":
				return "需要目标处于仰卧 (Pose D)"
			if u.armor[3] > 0:
				return "需要目标短裙(BOTTOM)大破"
		16:
			if not u.in_penetration and not (p in ["C", "D"] and 0 in u.armor):
				return "需要插入态或跪/卧且装备大破"
	return ""

func invalid(i: int, u) -> String:
	if phase != "player" or i < 0 or i >= hand.size():
		return "不可操作"
	var id = hand[i].id
	if player.pinned > 0 and is_survival_card(id):
		return check_card_available(id, player)
	if not u or u.dead:
		return "目标不可用"
	return check_card_available(id, u)

func card_blocked_for_all(i: int) -> String:
	if phase != "player" or i < 0 or i >= hand.size():
		return "不可操作"
	var id = hand[i].id
	if player.pinned > 0:
		return check_card_available(id, player)
	if is_survival_card(id):
		return "仅在被压制时可用"
	var last_reason = "无可用目标"
	for u in foes:
		if u.dead:
			continue
		var r = check_card_available(id, u)
		if r == "":
			return ""
		last_reason = r
	return last_reason

func wear(u, slot: int, amount: int):
	var old = u.armor[slot]
	if old <= 0:
		return
	u.armor[slot] = maxi(0, old - amount)
	record("%s · %s耐久 %d → %d" % [u.name, PARTS[slot], old, u.armor[slot]])
	if not u.armor[slot]:
		effect.emit(u, SLOTS[slot] + "  //  BROKEN", Color("ff5165"), 2)

func hit(u, power: int, slot: int, why: String, pierce := true, electric := false):
	var mult = 1.0
	if not u.armor[slot]:
		mult *= 1.5
	if u.sens > 0:
		mult *= 2.0
	if u.mute > 0 and u.i >= 0:
		mult *= 1.3
	if u.outfit_bound:
		mult *= 1.25
	if electric and u.cond > 0:
		mult *= 1.5
	var value = ceili(power * mult)
	if not pierce:
		var block = mini(value, u.shield)
		u.shield -= block
		value -= block
	value = mini(value, 100 - u.load)
	u.load += value
	record("%s · %s  +%d  (%d/100)" % [u.name, why, value, u.load])
	if u.load >= 100:
		u.dead = true
		for key in ["bind", "seal", "mute", "pulse", "probe", "gel", "sens", "cond", "hypno", "stun", "down", "weak"]:
			u[key] = 0
		u.in_penetration = false
		if u.i >= 0 and player.pinned > 0 and player.pinner == u.i:
			release_pin("击溃压制者")
	var col = Color("ff85c8") if mult > 1.01 else (Color("ff7062") if u.i < 0 else Color("ffe38a"))
	effect.emit(u, ("+%d  %s" % [value, why]) if value else "防御抵消", col, 3 if u.dead else (2 if mult > 1.01 else 1))
	if player.dead:
		phase = "lost"
		record("加奈负荷崩溃 · 战斗败北")
	elif foes.all(func(v): return v.dead):
		phase = "won"
		gold += int(level.reward) * foes.size()
		record("全员绝顶过载 · 金币 +%d" % (int(level.reward) * foes.size()))

func play(i: int, u) -> String:
	var reason = invalid(i, u)
	if reason:
		return reason
	var card_entry = hand.pop_at(i)
	var id = card_entry.id
	var is_temp = card_entry.get("temp", false)
	var d = CARDS[id]
	energy -= d[1]
	if not is_temp and not is_survival_card(id):
		discard.append(id)
	var target_name = player.name if is_survival_card(id) else u.name
	record("使用「%s」 → %s  /  −%d 能量" % [d[0], target_name, d[1]])
	match id:
		0:
			u.probe += 1
			effect.emit(u, "跳蛋植入 +1", Color(d[4]), 1)
		1:
			u.bind = 2
			u.seal = 1
			u.shield = floori(u.shield * 0.5)
			effect.emit(u, "拘束跪地 · 防御减半", Color(d[4]), 1)
		2:
			u.pulse += 1
			effect.emit(u, "乳夹电极 +1", Color(d[4]), 1)
		3:
			u.sens = 2
			effect.emit(u, "高感度 ×2", Color(d[4]), 1)
		4:
			u.gel += 1
			wear(u, 3, 30)
			wear(u, 4, 30)
			var stolen = mini(u.shield, 8)
			if stolen > 0:
				u.shield -= stolen
				player.shield += stolen
				record("寄生吸收防御 %d → 加奈护甲 %d" % [stolen, player.shield])
			effect.emit(u, "史莱姆寄生" + (" 窃防+%d" % stolen if stolen else " −30"), Color(d[4]), 1)
		5:
			var low = u.armor.filter(func(v): return v > 0).min()
			wear(u, u.armor.find(low), 100)
		6:
			var p = pose(u)
			var dom = p in ["C", "D"]
			hit(u, 15 if dom else 8, 4 if u.armor[3] else 3, "弱点挑弄", dom)
			if dom:
				if not u.dead:
					u.mute = maxi(u.mute, 1)
				record("支配连携 · 抽取 %d 张牌" % draw_cards(2))
		7:
			var base = (u.probe + u.pulse) * 10
			hit(u, base, 3, "频率超载", true, true)
			interact.emit(u, "vibrate_burst", id)
		8:
			u.mute = maxi(u.mute, 2)
			effect.emit(u, "口塞阻断 · 抗性−30%", Color(d[4]), 1)
		9:
			var bonus = stack_count(u) * 5
			u.whip = 2
			hit(u, 10 + bonus, 2, "皮鞭抽打", true)
			interact.emit(u, "whip", id)
		10:
			u.shield = 0
			u.cond = 2
			effect.emit(u, "防御归零 · 导电 ×1.5", Color(d[4]), 1)
		11:
			u.hypno += 1
			if u.hypno >= 3:
				u.hypno = 0
				u.stun = maxi(u.stun, 1)
				record("%s 催眠满层 · 掠夺下回合行动权" % u.name)
				effect.emit(u, "催眠失神 · 跳过回合", Color("ff66dd"), 2)
			else:
				effect.emit(u, "催眠 %d/3" % u.hypno, Color(d[4]), 1)
		12:
			u.outfit_bound = true
			plan(u)
			record("%s 强制换装紧身拘束皮衣（攻−40%% / 负荷+25%%）" % u.name)
			effect.emit(u, "拘束皮衣换装", Color(d[4]), 2)
		13:
			u.weak = maxi(u.weak, 1)
			plan(u)
			interact.emit(u, "footjob", id)
			hit(u, 22, 3, "黑丝践踏", true)
		14:
			clear_penetration(u)
			u.down = maxi(u.down, 1)
			u.stun = maxi(u.stun, 1)
			u.shield = 0
			interact.emit(u, "pushdown", id)
			effect.emit(u, "强制推倒 · 仰卧失神", Color(d[4]), 2)
		15:
			clear_penetration(u)
			u.in_penetration = true
			u.down = maxi(u.down, 1)
			u.mute = maxi(u.mute, 1)
			interact.emit(u, "penetration", id)
			hit(u, 28, 3, "连贯抽插", true)
			if phase == "player" and not player.dead:
				hit(player, 6, 3, "余韵反冲", true)
		16:
			var stacks = stack_count(u)
			record("核心超载内射 · 引爆 %d 层状态" % stacks)
			interact.emit(u, "creampie", id)
			hit(u, 100 + stacks * 12, 3, "核心内射", true)
		17:
			player.struggle = mini(100, player.struggle + 50)
			record("加奈拼死挣扎 · 挣脱进度 %d/100" % player.struggle)
			if player.struggle >= 100:
				release_pin("挣脱压制")
			else:
				effect.emit(player, "挣脱 %d%%" % player.struggle, Color(d[4]), 1)
		18:
			player.endure = true
			player.shield += 15
			record("加奈咬牙忍耐 · 反榨−60%% · 护甲 +15")
			effect.emit(player, "忍耐 · 护甲+15", Color(d[4]), 1)
	return ""

func end_hand():
	if phase != "player":
		return
	phase = "enemy"
	for c in hand:
		if not c.get("temp", false) and not is_survival_card(c.id):
			discard.append(c.id)
	hand.clear()
	energy = 0
	record("敌方回合")

func _apply_reverse_drain(pinner_unit):
	var raw = randi_range(15, 25)
	if player.endure:
		raw = ceili(raw * 0.4)
	hit(player, raw, 3, "反向榨取", false)
	if phase != "enemy":
		return
	# 随机磨损一件未大破装备 -30
	var intact_slots = []
	for s in range(6):
		if player.armor[s] > 0:
			intact_slots.append(s)
	if not intact_slots.is_empty():
		var picked = intact_slots[randi() % intact_slots.size()]
		wear(player, picked, 30)
	player.pinned -= 1
	player.endure = false
	if player.pinned <= 0 and not player.dead:
		player.load = 100
		player.dead = true
		phase = "lost"
		record("3 回合未能挣脱 · 加奈意志沦陷")
		effect.emit(player, "意志沦陷 · 榨干败北", Color("ff3366"), 3)
	else:
		record("加奈仍受 %s 压制 · 剩余 %d 回合" % [pinner_unit.name, player.pinned])

func resolve(u, step: int):
	if u.dead or phase != "enemy":
		return
	match step:
		0:
			if u.probe:
				hit(u, u.probe * 6, 3, "跳蛋震颤", true, true)
		1:
			if u.power and not u.seal and not u.stun and u.pulse and not (player.pinned > 0 and player.pinner == u.i):
				hit(u, ceili(u.power * 0.5 * u.pulse), 2, "电极反噬", true, true)
		2:
			if player.pinned > 0 and player.pinner == u.i:
				if u.stun > 0:
					u.stun = maxi(0, u.stun - 1)
					record("%s 失神跳过本轮榨取" % u.name)
					effect.emit(u, "失神停滞", Color("ff80df"), 0)
				else:
					_apply_reverse_drain(u)
			elif u.stun > 0:
				u.stun = maxi(0, u.stun - 1)
				record("%s 失神无法行动" % u.name)
				effect.emit(u, "失神跳过", Color("ff80df"), 0)
			elif (u.power and u.seal) or (not u.power and u.mute):
				if u.power:
					u.seal = 0
				record(u.name + " 行动被封锁")
				effect.emit(u, "行动封锁", Color("d9aaff"), 0)
			elif not u.power:
				if player.pinned > 0:
					# 多人战不可叠加二次压制，改为辅助磨损攻击
					hit(player, 8, u.slot, "压制追击", false)
					wear(player, u.slot, 20)
				else:
					player.pinned = 3
					player.pinner = u.i
					player.struggle = 0
					player.endure = false
					player.bind = 1
					wear(player, u.slot, 30)
					record("%s 反向扑倒压制加奈！3 回合求生倒计时开启" % u.name)
					effect.emit(player, "反向压制 · 3回合倒计时", Color("ff4268"), 2)
					interact.emit(player, "pinned", -1)
			elif randf() < u.probe * 0.25:
				record(u.name + " 攻击失手")
				effect.emit(player, "MISS", Color("78eaff"), 0)
			else:
				hit(player, u.power, u.slot, "反击", false)
				wear(player, u.slot, 45)
			if not u.dead:
				for key in ["bind", "sens", "mute", "cond", "down", "weak", "whip"]:
					u[key] = maxi(0, u[key] - 1)
				if u.in_penetration and pose(u) != "D":
					u.in_penetration = false

func new_turn():
	if phase != "enemy":
		return
	turn += 1
	phase = "player"
	player.endure = false
	if player.pinned > 0 and (player.pinner < 0 or player.pinner >= foes.size() or foes[player.pinner].dead):
		release_pin("压制解除")
	max_energy = 2 if player.pinned > 0 else 3
	energy = max_energy
	for u in foes:
		if not u.dead:
			plan(u)
	var drawn = draw_cards(5)
	if player.pinned > 0:
		inject_survival_cards()
		record("玩家回合（被压制 剩余 %d 回合）· 能量 %d · 注入求生卡" % [player.pinned, energy])
	else:
		record("玩家回合 · 抽取 %d 张牌" % drawn)
