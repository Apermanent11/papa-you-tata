extends SceneTree

# godot --headless --path OverloadGodot --script res://tests/smoke.gd
const Model = preload("res://scripts/rules.gd")
const LEVEL = "res://levels/01.json"
var fails := 0
var game := Model.new()
var scene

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
	return game.play(game.hand.size() - 1, target)

func click(p: Vector2, down := true):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = down
	scene._input(e)

func run():
	seed(401)
	# 一、核心规则模型：17 主卡 + 2 求生卡 + 姿态 + 单目标插入 + 3 回合压制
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
	check(game.hand.size() == 5 and game.deck.size() == 17 and covered and u.power == 12, "opening_and_full_17_cards")

	check(game.play(0, u) == "", "bind_rope")
	check(Model.pose(u) == "C" and u.shield == 6, "pose_C_and_half_shield")
	check(game.play(0, u) == "", "probe_mounted")
	game.energy = 3
	check(game.play(1, u) == "", "conductive_gel")
	check(u.shield == 0 and u.cond == 2, "shield_cleared_cond")
	var lb = u.load
	check(play_id(7, u) == "", "freq_overload")
	check(u.load == lb + 15, "freq_overload_crit")
	check(game.play(1, u) == "", "weakness_combo")
	check(u.mute >= 1, "mute_applied")
	advance()
	check(game.hand.size() + game.deck.size() + game.discard.size() == 23, "deck_conserved")

	# 催眠 3 层掠夺回合
	game.start(LEVEL)
	u = game.foes[0]
	game.energy = 10
	check(play_id(11, u) == "" and play_id(11, u) == "" and u.hypno == 2, "hypno_stacking")
	check(play_id(11, u) == "" and u.hypno == 0 and u.stun == 1, "hypno_3_stun")
	var pl_before = game.player.load
	advance()
	check(game.player.load == pl_before, "stun_skipped_enemy_attack")

	# 体位、换装与单目标插入独占
	game.start(LEVEL, 2)
	var u0 = game.foes[0]
	var u1 = game.foes[1]
	game.energy = 20
	check(play_id(1, u0) == "" and play_id(13, u0) == "" and u0.weak == 1, "footjob_on_poseC")
	check(play_id(5, u0) == "" and play_id(5, u0) == "" and u0.armor[3] == 0, "strip_bottom_broken")
	check(play_id(12, u0) == "" and u0.outfit_bound and play_id(12, u0) != "", "outfit_bound_once")
	check(play_id(14, u0) == "" and Model.pose(u0) == "D" and u0.stun == 1, "pushdown_poseD")
	check(play_id(15, u0) == "" and u0.in_penetration, "penetration_u0")
	check(play_id(1, u1) == "" and play_id(5, u1) == "" and play_id(5, u1) == "" and play_id(14, u1) == "", "pushdown_u1")
	check(not u0.in_penetration, "single_target_penetration_exclusive")
	game.energy = 20
	check(play_id(16, u0) == "" and play_id(16, u1) == "" and game.phase == "won", "creampie_victory_2_foes")

	# 反向压制 3 回合求生与主牌堆守恒
	game.start(LEVEL)
	u = game.foes[0]
	u.power = 0
	advance()
	check(game.player.pinned == 3 and game.energy == 2, "pinned_3_turns_energy_2")
	var normal_idx = -1
	var struggle_idx = -1
	for i in range(game.hand.size()):
		if game.hand[i].id == Model.CARD_STRUGGLE:
			struggle_idx = i
		elif not Model.is_survival_card(game.hand[i].id) and normal_idx < 0:
			normal_idx = i
	check(normal_idx >= 0 and struggle_idx >= 0, "survival_cards_injected")
	check(game.invalid(normal_idx, u) != "", "normal_cards_locked_when_pinned")
	check(game.play(struggle_idx, game.player) == "" and game.player.struggle == 50, "struggle_50")
	advance()
	var main_count = game.deck.size() + game.discard.size()
	for c in game.hand:
		if not c.get("temp", false):
			main_count += 1
	check(game.player.pinned == 2 and main_count == 22, "survival_cards_do_not_pollute_deck")
	for i in range(game.hand.size()):
		if game.hand[i].id == Model.CARD_STRUGGLE:
			struggle_idx = i
			break
	check(game.play(struggle_idx, game.player) == "" and game.player.pinned == 0, "pin_released")

	# 二、Battle.tscn 完整场景交互、Cut-in、CG 弹窗与重开
	scene = load("res://scenes/Battle.tscn").instantiate()
	root.add_child(scene)
	await create_timer(0.45).timeout
	scene.rate = 3
	# 拖放第 0 张（高分子拘束绳，2 费）至敌人
	var p = scene.cards[0].position + Vector2(94, 141)
	scene.motion(p)
	click(p)
	scene.motion(Vector2(1460, 420))
	check(scene.dragging and scene.target == 0, "scene_drag_aim")
	click(Vector2(1460, 420), false)
	await create_timer(0.32).timeout
	check(scene.game.energy == 1 and scene.game.foes[0].bind == 2, "scene_drag_drop_bind")
	# 选牌点击敌人（剩余第 2 张：导电凝胶，1 费）
	scene.choose(2)
	click(Vector2(1460, 412))
	await create_timer(0.30).timeout
	check(scene.game.foes[0].cond == 2 and scene.game.foes[0].shield == 0, "scene_click_play")
	await scene.end_turn()
	check(scene.game.turn == 2, "scene_enemy_turn")
	# 注入终结技并触发 Cut-in 与胜利 CG 结算弹窗（需 Pose C/D + 任一装备大破）
	scene.game.foes[0].bind = 2
	scene.game.foes[0].armor[4] = 0
	scene.game.hand[0].id = 16
	scene.sync()
	await scene.use_card(0, 0)
	check(scene.overlay.modal == "result" and scene.game.phase == "won", "scene_result_cg_modal")
	scene.action("logs")
	scene.close_panel()
	scene.action("restart")
	check(scene.game.phase == "player" and not scene.overlay.modal and scene.game.gold == 320, "scene_restart")
	scene.action("settings")
	check(not scene.nude_mode, "scene_nude_default_off")
	var player_armor_before = scene.game.player.armor.duplicate()
	var foe_armor_before = scene.game.foes[0].armor.duplicate()
	scene.action("nude")
	check(scene.nude_mode and scene.actors.all(func(a): return a.nude_mode and a.snapshot.contains("|nude=true")), "scene_nude_toggle_instant")
	check(scene.game.player.armor == player_armor_before and scene.game.foes[0].armor == foe_armor_before, "scene_nude_preserves_armor")
	scene.game.foes[0].bind = 2
	check(scene.game.check_card_available(13, scene.game.foes[0]) == "", "scene_nude_keeps_footjob_card_available")
	scene.action("mode2")
	scene.action("restart")
	check(scene.nude_mode and scene.actors.all(func(a): return a.nude_mode), "scene_nude_persists_across_restart")
	check(scene.game.foes.size() == 2 and scene.game.foes[0].power == 9, "scene_duo")
	scene.action("nude")
	check(not scene.nude_mode and scene.actors.all(func(a): return not a.nude_mode and a.snapshot.contains("|nude=false")), "scene_nude_toggle_back_off")
	scene.action("unit1")
	scene.action("pin")
	check(scene.hud.tracked == 1, "scene_target_tracking")
	await create_timer(0.2).timeout
	print("FAILURES: ", fails)
	quit(fails)
