extends Control

const Rules = preload("res://scripts/rules.gd")
const Actor = preload("res://scenes/Fighter.tscn")
const Card = preload("res://scenes/Card.tscn")

@export_file("*.json") var first_level = "res://levels/01.json"
var game = Rules.new()
@onready var hud = $HUD
@onready var interact_duo = $InteractDuo
@onready var cutin = $CutinPlayer
@onready var overlay = $Overlay
@onready var fx = $Effects
var rate = 1
var reduced = false
var sound = true
var nude_mode := false
var actors = []
var cards = []
var hover = -1
var selected = -1
var held = -1
var target = -1
var dragging = false
var cursor = Vector2.ZERO
var origin = Vector2.ZERO
var start_pointer = Vector2.ZERO
var last_select = -1
var stage = ""
var time = 0.0
var frozen = false
var lock = false
var quake = 0.0
var tones = {}
var zoom_tween: Tween
var dash_tween: Tween
var duo_seq := 0
var duo_returning := false

func _ready():
	game.effect.connect(on_effect)
	game.interact.connect(on_interact)
	$Rain.draw.connect(weather)
	var shade = Node2D.new()
	$Rain.add_child(shade)
	shade.draw.connect(draw_shade.bind(shade))
	begin(first_level)

func begin(path, count = 0, carry = -1):
	stage = path
	duo_seq += 1
	duo_returning = false
	if dash_tween and dash_tween.is_valid():
		dash_tween.kill()
	interact_duo.clear_duo()
	for obj in actors + cards:
		obj.visible = false
		obj.queue_free()
	actors.clear()
	cards.clear()
	hud.tracked = -1
	game.start(path, count, carry)
	$Background.texture = load(game.level.background)
	overlay.modal = ""
	overlay.mode = game.foes.size()
	cutin.cutin_timer = 0.0
	cutin.cutin_kind = ""
	fx.fx.clear()
	fx.flash = 0.0
	fx.timer = 0.0
	quake = 0.0
	scale = Vector2.ONE
	pivot_offset = Vector2(960, 540)
	position = Vector2.ZERO
	frozen = false
	lock = false
	for u in [game.player] + game.foes:
		var obj = Actor.instantiate()
		$Fighters.add_child(obj)
		obj.setup(u, game.foes.size())
		actors.append(obj)
	cancel()
	sync()

func _duo_scale_for(defender_idx: int) -> float:
	if defender_idx == 0 or game.foes.size() <= 1:
		return 1.0
	return [1.0, 0.88, 0.78][clampi(game.foes.size() - 1, 0, 2)]

func _sync_duo_visibility() -> void:
	for idx in range(actors.size()):
		var hidden = interact_duo.is_unit_in_duo(idx)
		actors[idx].set_duo_hidden(hidden)
		if not hidden and not duo_returning:
			actors[idx].position = actors[idx].base_pos

func _clear_duo_and_return() -> void:
	if not interact_duo.active:
		_sync_duo_visibility()
		return
	var atk_idx = interact_duo.attacker_idx
	var def_pos = interact_duo.anchor_pos
	interact_duo.clear_duo()
	for idx in range(actors.size()):
		actors[idx].set_duo_hidden(false)
		if idx != atk_idx:
			actors[idx].position = actors[idx].base_pos
	if atk_idx >= 0 and atk_idx < actors.size():
		var atk = actors[atk_idx]
		if reduced or atk.base_pos.distance_to(def_pos) < 8.0:
			atk.position = atk.base_pos
			duo_returning = false
		else:
			if dash_tween and dash_tween.is_valid():
				dash_tween.kill()
			duo_returning = true
			atk.position = def_pos + Vector2(-120 if atk_idx == 0 else 120, 0)
			dash_tween = create_tween()
			dash_tween.tween_property(atk, "position", atk.base_pos, 0.20 / rate).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await dash_tween.finished
			duo_returning = false

func _sync_duo_state() -> void:
	interact_duo.reduced = reduced
	interact_duo.set_nude_mode(nude_mode)
	if interact_duo.active and interact_duo.kind == "footjob":
		var def_i = interact_duo.defender_idx - 1
		if game.phase != "player" or def_i < 0 or def_i >= game.foes.size() or game.foes[def_i].dead:
			interact_duo.clear_duo()
		else:
			_sync_duo_visibility()
			return
	elif interact_duo.is_temp_playing():
		_sync_duo_visibility()
		return
	if game.player.get("pinned", 0) > 0 and game.player.pinner >= 0 and game.player.pinner < game.foes.size() and not game.foes[game.player.pinner].dead:
		var pinner_idx = game.player.pinner + 1
		var pinner = actors[pinner_idx]
		var kana = actors[0]
		if not interact_duo.active or interact_duo.kind != "pinned" or interact_duo.attacker_idx != pinner_idx:
			interact_duo.start_duo("pinned", pinner_idx, 0, kana.base_pos, 1.0, nude_mode, reduced, 0.0, pinner.u.name, kana.u.name)
		_sync_duo_visibility()
		return
	for f in game.foes:
		if f.get("in_penetration", false) and not f.dead:
			var def_idx = f.i + 1
			var def_actor = actors[def_idx]
			if not interact_duo.active or interact_duo.kind != "penetration" or interact_duo.defender_idx != def_idx:
				interact_duo.start_duo("penetration", 0, def_idx, def_actor.base_pos, _duo_scale_for(def_idx), nude_mode, reduced, 0.0, actors[0].u.name, def_actor.u.name)
			_sync_duo_visibility()
			return
	if interact_duo.active:
		interact_duo.clear_duo()
	_sync_duo_visibility()

func sync():
	for f in actors:
		f.nude_mode = nude_mode
		f.refresh()
		f.still = reduced
	_sync_duo_state()
	var updated = []
	for c in game.hand:
		var node = null
		for old in cards:
			if old.get_meta("uid") == c.uid:
				node = old
		if node == null:
			node = Card.instantiate()
			node.id = c.id
			node.set_meta("uid", c.uid)
			$Hand.add_child(node)
		updated.append(node)
	for old in cards:
		if old not in updated:
			old.visible = false
			old.queue_free()
	cards = updated
	layout()
	hud.queue_redraw()
	cutin.queue_redraw()
	overlay.queue_redraw()
	fx.queue_redraw()

func layout():
	var focus = selected if selected >= 0 else hover
	for i in range(cards.size()):
		if not cards[i].flying:
			var block_reason = game.card_blocked_for_all(i)
			cards[i].place(i, cards.size(), focus, game.energy, reduced, block_reason)

func weather():
	var l = $Rain
	for i in range(120):
		var k = 1 + i % 6
		var p = Vector2(fposmod(i * 163 - time * 58, 1920), fmod(i * 77 + time * (244 + k * 56), 1080))
		l.draw_line(p, p + Vector2(-2, 6 + k * 2), Color("c8f1ff3d"), 1.2, true)

func draw_shade(l):
	for i in range(67, 120):
		l.draw_rect(Rect2(0, i * 9, 1920, 9), Color(0.01, 0.035, 0.08, clampf((i - 66) / 62.0, 0, 0.84)))
	for i in range(52):
		l.draw_line(Vector2(i * 38, 807), Vector2(i * 38, 1080), Color("b4eaff12"))
	for i in range(8):
		l.draw_line(Vector2(0, 807 + i * 38), Vector2(1920, 807 + i * 38), Color("b4eaff12"))

func _process(delta):
	if overlay.modal or frozen:
		return
	time += delta
	if not reduced:
		$Rain.queue_redraw()
	if quake > 0:
		quake = maxf(0, quake - 4 * delta * rate)
		position = Vector2(sin(time * 164), cos(time * 114)) * quake * 10
	if cutin.cutin_timer > 0:
		cutin.cutin_timer = maxf(0.0, cutin.cutin_timer - delta * minf(rate, 1.5))
		cutin.queue_redraw()
	if interact_duo.step_process(delta, rate):
		if game.phase == "player":
			_clear_duo_and_return()
			_sync_duo_state()
	if fx.timer > 0 or fx.flash > 0 or fx.fx:
		fx.timer = maxf(0, fx.timer - delta)
		fx.flash = maxf(0, fx.flash - delta * rate * 2.3)
		for f in fx.fx:
			f.age += delta * minf(rate, 1.55)
		fx.fx = fx.fx.filter(func(f): return f.age < 1.0)
		fx.queue_redraw()

func tone(freq, duration = 0.11):
	if not sound:
		return
	var key = str(freq) + ":" + str(duration)
	if not tones.has(key):
		var wave = AudioStreamWAV.new()
		wave.mix_rate = 22050
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		var samples = PackedByteArray()
		var n = int(duration * 22050)
		samples.resize(n * 2)
		for i in range(n):
			var t = i / 22050.0
			samples.encode_s16(i * 2, int(sin(TAU * freq * t * (1 - 0.22 * t / duration)) * 4300 * exp(-5 * t / duration)))
		wave.data = samples
		tones[key] = wave
	var audio = AudioStreamPlayer.new()
	add_child(audio)
	audio.stream = tones[key]
	audio.finished.connect(audio.queue_free)
	audio.play()

func note(msg):
	fx.timer = 1.45
	fx.message = msg
	fx.queue_redraw()

func _trigger_camera_zoom(zoom_scale := 1.08, hold := 0.26) -> void:
	if reduced:
		return
	if zoom_tween and zoom_tween.is_valid():
		zoom_tween.kill()
	pivot_offset = Vector2(960, 540)
	zoom_tween = create_tween()
	zoom_tween.tween_property(self, "scale", Vector2.ONE * zoom_scale, 0.10 / rate).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	zoom_tween.tween_interval(hold / rate)
	zoom_tween.tween_property(self, "scale", Vector2.ONE, 0.18 / rate).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _launch_duo_interaction(kind: String, atk_idx: int, def_idx: int, duration := 0.0) -> void:
	if atk_idx < 0 or atk_idx >= actors.size() or def_idx < 0 or def_idx >= actors.size():
		return
	duo_seq += 1
	var my_seq = duo_seq
	var atk = actors[atk_idx]
	var target_actor = actors[def_idx]
	var anchor = target_actor.base_pos
	var d_scale = _duo_scale_for(def_idx)
	# 若已经在同目标常驻互动上，直接播放往复节奏脉冲
	if duration <= 0.0 and interact_duo.active and interact_duo.kind == kind and interact_duo.attacker_idx == atk_idx and interact_duo.defender_idx == def_idx:
		interact_duo.play_pulse(kind)
		_sync_duo_visibility()
		return
	if dash_tween and dash_tween.is_valid():
		dash_tween.kill()
	duo_returning = false
	if not reduced and not interact_duo.active:
		var dash_to = anchor + Vector2(-150 if atk_idx == 0 else 150, 0)
		dash_tween = create_tween()
		dash_tween.tween_property(atk, "position", dash_to, 0.16 / rate).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await dash_tween.finished
		if my_seq != duo_seq:
			return
	interact_duo.start_duo(kind, atk_idx, def_idx, anchor, d_scale, nude_mode, reduced, duration, atk.u.name, target_actor.u.name)
	_sync_duo_visibility()

func on_interact(u, kind: String, card_id: int):
	var actor_idx = u.i + 1
	if kind in ["vibrate_burst", "whip", "pushdown"]:
		if actor_idx >= 0 and actor_idx < actors.size():
			actors[actor_idx].play_interact_anim(kind)
	if kind == "footjob":
		_launch_duo_interaction("footjob", 0, actor_idx, 0.0)
	elif kind == "penetration":
		_launch_duo_interaction("penetration", 0, actor_idx, 0.0)
	elif kind == "creampie":
		_launch_duo_interaction("creampie", 0, actor_idx, 0.0 if game.phase == "won" else 0.95)
	elif kind == "pinned" and game.player.pinner >= 0:
		_launch_duo_interaction("pinned", game.player.pinner + 1, 0, 0.0)
	if kind in ["footjob", "pushdown", "penetration", "creampie"]:
		cutin.trigger_cutin(kind, card_id, u.name)
		_trigger_camera_zoom(1.14 if kind == "creampie" else (1.11 if kind == "penetration" else 1.08), 0.28)
		if kind == "creampie" and not reduced:
			fx.flash = 0.96
			quake = 1.65
		elif not reduced:
			quake = maxf(quake, 0.85)
	elif kind == "pinned" and actors.size() > 0:
		_trigger_camera_zoom(1.09, 0.3)

func on_effect(u, msg, color, strength):
	var obj = actors[u.i + 1]
	var offset = fx.fx.filter(func(f): return f.unit == u.i and f.age < 0.6).size() * 50
	fx.fx.append({
		"unit": u.i,
		"text": msg,
		"p": obj.position - Vector2(0, minf(345, obj.height * 0.62) * obj.scale.x),
		"c": color,
		"s": strength,
		"age": 0.0,
		"side": (170 if u.i < 0 else (-158 if game.foes.size() == 1 else -36)),
		"offset": offset
	})
	if strength:
		if not reduced:
			obj.shake = 1.0
		tone(135, 0.18)
	if strength > 1 and not reduced:
		fx.flash = maxf(fx.flash, 0.93 if strength == 3 else 0.29)
		quake = maxf(quake, 1.6 if strength == 3 else 0.65)

func pause_actors(value):
	for actor in actors:
		actor.frozen = value
	interact_duo.frozen = value

func cancel():
	hover = -1
	selected = -1
	held = -1
	target = -1
	dragging = false
	for c in cards:
		c.flying = false
		c.modulate = Color.WHITE
	for obj in actors:
		obj.mark(false)
	fx.timer = 0
	fx.queue_redraw()
	layout()

func card_at(p):
	if selected >= 0 and cards[selected].contains_point(p):
		return selected
	if hover >= 0 and cards[hover].contains_point(p):
		return hover
	for i in range(cards.size() - 1, -1, -1):
		if cards[i].contains_point(p):
			return i
	return -1

func enemy_at(p):
	var id = hud.at(p)
	if id.begins_with("unit"):
		var n = int(id.substr(4))
		if n >= 0 and not game.foes[n].dead:
			return n
	if interact_duo.active and interact_duo.defender_idx > 0 and interact_duo.get_hit_rect().has_point(p):
		var def_i = interact_duo.defender_idx - 1
		if def_i >= 0 and def_i < game.foes.size() and not game.foes[def_i].dead:
			return def_i
	for obj in actors:
		if obj.u.i < 0 or obj.u.dead:
			continue
		var q = (p - obj.base_pos) / obj.scale.x
		if absf(q.x) < 308 and q.y < 38 and q.y > -655:
			return obj.u.i
	return -1

func player_at(p) -> bool:
	if interact_duo.active and interact_duo.kind == "pinned" and interact_duo.get_hit_rect().has_point(p):
		return true
	if Rect2(195, 115, 503, 602).has_point(p):
		return true
	var id = hud.at(p)
	return id == "unit-1"

func choose(index):
	if index < 0 or index >= cards.size():
		return
	cancel()
	var cid = game.hand[index].id
	if game.player.pinned > 0 and Rules.is_survival_card(cid):
		var why = game.invalid(index, game.player)
		if why:
			note(why)
			tone(165)
			return
		# 求生卡无需再点选敌人，可直接快速选后确认或点玩家区域释放
		selected = index
		layout()
		note("求生卡就绪 · 点击加奈或按 Enter 立即释放")
		return
	if game.foes.all(func(u): return game.invalid(index, u) != ""):
		var reason = game.card_blocked_for_all(index)
		note(reason)
		tone(165)
		return
	selected = index
	layout()
	note("选择敌方目标    ·    右键取消")

func motion(p):
	cursor = p
	if overlay.modal:
		overlay.point_to(p)
		return
	if held < 0:
		hud.point_to(p)
	if lock or game.phase != "player":
		return
	if held >= 0 and (dragging or start_pointer.distance_to(p) > 8):
		var node = cards[held]
		if not dragging:
			dragging = true
			selected = held
			hover = -1
			node.flying = true
			node.rotation = 0.07
			node.scale = Vector2.ONE * 0.62
			node.modulate = Color(1, 1, 1, 0.85)
			node.z_index = 69
			layout()
		node.position = p + Vector2(0, 94) - node.size / 2
		var cid = game.hand[held].id
		if Rules.is_survival_card(cid):
			target = -1
			actors[0].mark(player_at(p) or p.y < 760)
		else:
			var next_target = enemy_at(p)
			if target != next_target:
				target = next_target
				for obj in actors:
					obj.mark(target >= 0 and obj.u.i == target)
		fx.queue_redraw()
		return
	if selected < 0 and held < 0:
		var next = card_at(p)
		if next != hover:
			hover = next
			layout()

func mouse_button(e):
	var p = e.position
	if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		if overlay.modal:
			close_panel()
		elif not lock:
			cancel()
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if overlay.modal:
		if e.pressed:
			overlay.pointer = p
			var cmd = overlay.at(p)
			if cmd:
				action(cmd)
			elif overlay.modal != "result" and not Rect2(585, 186, 750, 708).has_point(p):
				close_panel()
		return
	if lock:
		return
	if e.pressed:
		var cmd = hud.at(p)
		if cmd == "speed":
			rate = rate % 3 + 1
			hud.queue_redraw()
			tone(500)
			return
		if game.phase != "player":
			return
		var index = card_at(p)
		if index >= 0:
			held = index
			last_select = selected
			start_pointer = p
			origin = cards[index].position + cards[index].size / 2
			fx.timer = 0
			fx.queue_redraw()
			return
		if selected >= 0 and Rules.is_survival_card(game.hand[selected].id) and (player_at(p) or enemy_at(p) >= 0):
			use_card(selected, -1)
			return
		var n = enemy_at(p)
		if n >= 0 and selected >= 0:
			use_card(selected, n)
		elif cmd:
			action(cmd)
		elif n >= 0:
			action("unit" + str(n))
		elif Rect2(195, 115, 503, 602).has_point(p):
			action("unit-1")
		else:
			cancel()
	elif held >= 0:
		var idx = held
		held = -1
		if dragging:
			var cid = game.hand[idx].id
			if Rules.is_survival_card(cid):
				if p.y < 760 or player_at(p):
					use_card(idx, -1)
				else:
					cancel()
			else:
				var n = enemy_at(p)
				if n < 0:
					cancel()
				else:
					use_card(idx, n)
		elif last_select == idx:
			cancel()
		else:
			choose(idx)

func _input(e):
	if e is InputEventMouseMotion:
		motion(e.position)
	elif e is InputEventMouseButton:
		mouse_button(e)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
		if e.keycode == KEY_ESCAPE:
			if overlay.modal:
				close_panel()
			elif not lock:
				cancel()
			return
		if lock or overlay.modal or game.phase != "player" or dragging:
			return
		if e.keycode >= KEY_1 and e.keycode <= KEY_8:
			choose(e.keycode - KEY_1)
		match e.keycode:
			KEY_SPACE:
				end_turn()
			KEY_H:
				open_panel("guide")
			KEY_L:
				open_panel("logs")
			KEY_ENTER:
				if selected >= 0:
					if Rules.is_survival_card(game.hand[selected].id):
						use_card(selected, -1)
					else:
						for u in game.foes:
							if not u.dead:
								use_card(selected, u.i)
								break

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not lock:
		cancel()

func action(cmd):
	tone(575)
	if cmd.begins_with("unit") or cmd == "equipment":
		overlay.inspect_id = hud.tracked if cmd == "equipment" else int(cmd.substr(4))
		if overlay.inspect_id < 0 or not game.foes[overlay.inspect_id].dead:
			open_panel("inspect")
	elif cmd.begins_with("mode"):
		overlay.mode = int(cmd.substr(4))
	else:
		match cmd:
			"end":
				end_turn()
			"settings", "logs", "deck", "discard", "guide":
				open_panel(cmd)
			"close":
				close_panel()
			"prev":
				overlay.page -= 1
			"next":
				overlay.page += 1
			"sound":
				sound = not sound
			"motion":
				reduced = not reduced
				position = Vector2.ZERO
				scale = Vector2.ONE
				quake = 0.0
				sync()
			"nude":
				nude_mode = not nude_mode
				sync()
			"pin":
				hud.tracked = overlay.inspect_id if hud.tracked != overlay.inspect_id else -1
				close_panel()
			"unpin":
				hud.tracked = -1
			"restart":
				begin(stage, overlay.mode)
			"advance":
				begin(game.level.next, 0, game.gold)
	overlay.queue_redraw()
	hud.queue_redraw()

func open_panel(id):
	cancel()
	overlay.page = 0
	if id == "settings":
		overlay.mode = game.foes.size()
	overlay.pointer = cursor
	overlay.modal = id
	pause_actors(true)
	overlay.queue_redraw()

func close_panel():
	if game.phase in ["won", "lost"]:
		open_panel("result")
		return
	overlay.modal = ""
	hud.point_to(cursor)
	pause_actors(false)
	overlay.queue_redraw()

func wait_for(seconds):
	await get_tree().create_timer((minf(0.08, seconds) if reduced else seconds) / rate).timeout

func use_card(index, n):
	var u = game.player if n < 0 else game.foes[n]
	var why = game.invalid(index, u)
	cancel()
	if why:
		note(why)
		tone(135)
		return
	var cid = game.hand[index].id
	if interact_duo.active and interact_duo.kind == "footjob" and cid != 13:
		await _clear_duo_and_return()
	lock = true
	var c = cards[index]
	c.flying = true
	c.z_index = 70
	tone(835)
	if not reduced:
		var dest_pos = actors[0 if n < 0 else n + 1].base_pos - Vector2(94, 365)
		var tween = create_tween().set_parallel()
		tween.tween_property(c, "position", dest_pos, 0.145 / rate)
		tween.tween_property(c, "scale", Vector2.ONE * 0.18, 0.145 / rate)
		tween.tween_property(c, "modulate:a", 0.0, 0.145 / rate)
		await tween.finished
	game.play(index, u)
	sync()
	if await finish():
		return
	lock = false

func finish():
	if game.phase not in ["won", "lost"]:
		return false
	lock = true
	frozen = true
	pause_actors(true)
	fx.queue_redraw()
	tone(720 if game.phase == "won" else 145, 0.6)
	await get_tree().create_timer(0.3).timeout
	frozen = false
	pause_actors(false)
	await wait_for(0.68)
	position = Vector2.ZERO
	scale = Vector2.ONE
	quake = 0
	fx.flash = 0
	fx.fx.clear()
	open_panel("result")
	return true

func end_turn():
	if lock or game.phase != "player":
		return
	cancel()
	lock = true
	if interact_duo.active and interact_duo.kind == "footjob":
		await _clear_duo_and_return()
	game.end_hand()
	sync()
	tone(410)
	for u in game.foes:
		if u.dead:
			continue
		await wait_for(0.46)
		for k in range(3):
			if u.dead:
				break
			if k == 0 and not u.probe:
				continue
			if k == 1 and (not u.pulse or u.seal or u.stun or not u.power):
				continue
			if k == 2 and u.power and not u.seal and not u.stun and not reduced and not (game.player.pinned > 0 and game.player.pinner == u.i):
				var obj = actors[u.i + 1]
				var base = obj.position
				var motion_tween = create_tween()
				motion_tween.tween_property(obj, "position", base - Vector2(100, 0), 0.13 / rate)
				motion_tween.tween_property(obj, "position", base, 0.19 / rate)
				await wait_for(0.13)
			game.resolve(u, k)
			if k == 2 and interact_duo.active and interact_duo.kind == "pinned" and interact_duo.attacker_idx == u.i + 1:
				interact_duo.play_pulse("pinned")
			sync()
			if await finish():
				return
			await wait_for(0.375)
	game.new_turn()
	lock = false
	sync()
	tone(610)
	if game.player.pinned > 0:
		note("被压制倒计时 · 剩余 %d 回合（仅限求生卡）" % game.player.pinned)
