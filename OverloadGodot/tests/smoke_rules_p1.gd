extends SceneTree

# godot --headless --path OverloadGodot --script res://tests/smoke.gd
const Model = preload("res://scripts/rules.gd")
const LEVEL = "res://levels/01.json"
var fails := 0
var game := Model.new()

func _initialize():
	call_deferred("run")

func check(ok: bool, title: String):
	if not ok:
		fails += 1
		push_error(title)
	else:
		print("PASS ", title)

func advance():
	game.end_hand()
	for u in game.foes:
		for step in range(3):
			game.resolve(u, step)
	game.new_turn()

func play_id(card_id: int, target):
	game.hand.append({"id": card_id, "uid": 9000 + card_id, "temp": false})
	var idx = game.hand.size() - 1
	return game.play(idx, target)

func run():
	seed(401)
	# 1. 开局牌组与 17 主卡全覆盖检查
	game.start(LEVEL)
	var u = game.foes[0]
	var all_ids = []
	for c in game.hand:
		all_ids.append(c.id)
	for id in game.deck:
		all_ids.append(id)
	var covered = true
	for mid in range(Model.MAIN_CARD_COUNT):
		if mid not in all_ids:
			covered = false
	check(game.hand.size() == 5 and game.deck.size() == 17 and covered and u.power == 12, "p1_opening_and_full_17_cards")

	# 2. 拘束绳(1) + 跳蛋(0) + 导电(10) + 频率超载(7) + 弱点挑弄(6)
	check(game.play(0, u) == "", "p1_bind_rope") # id 1: 高分子拘束绳 (cost 2, energy -> 1)
	check(Model.pose(u) == "C" and u.shield == 6, "p1_pose_C_and_half_shield")
	check(game.play(0, u) == "", "p1_probe") # id 0: 跳蛋 (cost 1, energy -> 0)
	game.energy = 3
	check(game.play(1, u) == "", "p1_conductive") # id 10: 导电润滑凝胶 (cost 1, shield -> 0, cond = 2)
	check(u.shield == 0 and u.cond == 2, "p1_shield_cleared_cond")
	var load_before = u.load
	check(play_id(7, u) == "", "p1_freq_overload") # 1*10 * 1.5(cond) = 15
	check(u.load == load_before + 15, "p1_freq_overload_crit")
	check(game.play(1, u) == "", "p1_weakness_combo") # id 6: pose C -> +15(or*1.5), draw 2, mute >= 1
	check(u.mute >= 1, "p1_mute_applied")

	# 3. 回合推进与牌堆守恒（注意 play_id(7) 额外追加过 1 张临时测试牌）
	advance()
	check(game.hand.size() + game.deck.size() + game.discard.size() == 23, "p1_deck_conserved_normal")

	# 4. 口塞(8) + 史莱姆(4) + 皮鞭(9) + 催眠怀表(11) 3 层掠夺行动权
	game.start(LEVEL)
	u = game.foes[0]
	game.energy = 10
	check(play_id(1, u) == "", "p1_rebind")
	check(play_id(8, u) == "", "p1_mouth_gag") # mute = 2
	check(play_id(4, u) == "", "p1_slime_steal_shield") # steal up to 8 shield, wear 3 & 4 by 30
	check(game.player.shield == 6 and u.armor[3] == 35 and u.armor[4] == 15, "p1_slime_effects")
	check(play_id(11, u) == "", "p1_hypno_1")
	check(play_id(11, u) == "", "p1_hypno_2")
	check(u.hypno == 2 and u.stun == 0, "p1_hypno_stacking")
	check(play_id(11, u) == "", "p1_hypno_3_trigger")
	check(u.hypno == 0 and u.stun == 1, "p1_hypno_stun")
	var hp_before_enemy = game.player.load
	advance()
	check(game.player.load == hp_before_enemy, "p1_stun_skipped_enemy_attack")

	# 5. 黑丝践踏(13)、换装协议(12)、强制推倒(14)、单目标插入独占(15)、核心内射(16)
	game.start(LEVEL, 2)
	var u0 = game.foes[0]
	var u1 = game.foes[1]
	game.energy = 20
	check(play_id(13, u0) != "", "p1_footjob_blocked_without_poseC")
	check(play_id(12, u0) != "", "p1_costume_blocked_without_broken")
	check(play_id(1, u0) == "", "p1_bind_u0")
	check(play_id(13, u0) == "", "p1_footjob_on_poseC")
	check(u0.weak == 1, "p1_footjob_weak")
	check(play_id(5, u0) == "", "p1_strip_u0_legs") # armor[4]=45 is lowest -> broken
	check(play_id(5, u0) == "", "p1_strip_u0_bottom") # armor[3]=65 is next lowest -> broken
	check(u0.armor[3] == 0, "p1_bottom_broken")
	check(play_id(12, u0) == "", "p1_outfit_bound_u0")
	check(u0.outfit_bound and play_id(12, u0) != "", "p1_outfit_once_only")
	check(play_id(15, u0) != "", "p1_penetration_blocked_without_poseD")
	check(play_id(14, u0) == "", "p1_pushdown_u0_poseD")
	check(Model.pose(u0) == "D" and u0.stun == 1 and u0.shield == 0, "p1_poseD_stun_noshield")
	check(play_id(15, u0) == "", "p1_penetration_u0")
	check(u0.in_penetration and game.player.load > 0, "p1_penetration_active_and_recoil")

	# 测试单目标插入独占：推倒并插入 u1 会结束 u0 的插入态
	check(play_id(1, u1) == "", "p1_bind_u1")
	check(play_id(5, u1) == "", "p1_strip_u1_legs")
	check(play_id(5, u1) == "", "p1_strip_u1_bottom")
	check(play_id(14, u1) == "", "p1_pushdown_u1")
	check(not u0.in_penetration, "p1_single_target_penetration_exclusive_on_pushdown")
	check(play_id(15, u1) == "", "p1_penetration_u1")
	check(u1.in_penetration and not u0.in_penetration, "p1_single_target_penetration_u1")

	# 终结技内射击倒 u0 与 u1（u0 已被推倒且下装大破；u1 处于插入态）
	game.energy = 20
	var c0 = play_id(16, u0)
	var c1 = play_id(16, u1)
	check(c0 == "", "p1_creampie_u0: " + c0)
	check(c1 == "", "p1_creampie_u1: " + c1)
	check(game.phase == "won" and game.gold == 480, "p1_victory_2_foes")

	# 6. 加奈黑丝大破后不可使用黑丝践踏
	game.start(LEVEL)
	u = game.foes[0]
	game.energy = 10
	game.player.armor[4] = 0
	check(play_id(1, u) == "", "p1_bind_for_legs_check")
	check(play_id(13, u) != "", "p1_footjob_blocked_when_kana_legs_broken")

	# 7. 反向压制 3 回合倒计时：正常卡锁定 + 临时求生卡不污染主牌堆 + 挣脱成功
	game.start(LEVEL)
	u = game.foes[0]
	u.power = 0 # 模拟反向约束扑倒意图
	game.end_hand()
	for s in range(3):
		game.resolve(u, s)
	game.new_turn()
	check(game.player.pinned == 3 and game.energy == 2, "p1_pinned_3_turns_energy_2")
	# 常规牌应被锁定，临时求生卡可用
	var normal_idx = -1
	var struggle_idx = -1
	var endure_idx = -1
	for i in range(game.hand.size()):
		var cid = game.hand[i].id
		if cid == Model.CARD_STRUGGLE:
			struggle_idx = i
		elif cid == Model.CARD_ENDURE:
			endure_idx = i
		elif normal_idx < 0:
			normal_idx = i
	check(normal_idx >= 0 and struggle_idx >= 0 and endure_idx >= 0, "p1_survival_cards_injected")
	check(game.invalid(normal_idx, u) != "", "p1_normal_cards_locked_when_pinned")
	check(game.play(endure_idx, game.player) == "", "p1_play_endure")
	# 找回 struggle 索引（因 hand.pop_at 位置变化）
	for i in range(game.hand.size()):
		if game.hand[i].id == Model.CARD_STRUGGLE:
			struggle_idx = i
			break
	check(game.play(struggle_idx, game.player) == "", "p1_play_struggle_50")
	check(game.player.struggle == 50 and game.player.pinned == 3, "p1_struggle_progress_50")

	# 推进 1 回合承受一次忍耐减免的反榨，验证主牌堆数量仍严格等于 22
	game.end_hand()
	for s in range(3):
		game.resolve(u, s)
	game.new_turn()
	check(game.player.pinned == 2, "p1_pinned_countdown_2")
	var main_cards_count = game.deck.size() + game.discard.size()
	for c in game.hand:
		if not c.get("temp", false):
			main_cards_count += 1
	check(main_cards_count == 22, "p1_survival_cards_do_not_pollute_deck")

	# 第二次挣脱达到 100，解除压制
	for i in range(game.hand.size()):
		if game.hand[i].id == Model.CARD_STRUGGLE:
			struggle_idx = i
			break
	check(game.play(struggle_idx, game.player) == "", "p1_play_struggle_100")
	check(game.player.pinned == 0 and game.player.struggle == 0, "p1_pin_released")

	# 8. 压制 3 回合耗尽强制败北
	game.start(LEVEL)
	u = game.foes[0]
	u.power = 0
	game.end_hand()
	for s in range(3):
		game.resolve(u, s)
	game.new_turn()
	for _r in range(3):
		if game.phase != "player":
			break
		advance()
	check(game.phase == "lost" and game.player.dead, "p1_pinned_timeout_defeat")

	print("FAILURES: ", fails)
	quit(fails)
