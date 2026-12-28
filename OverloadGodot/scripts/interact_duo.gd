extends Node2D

# 双人同框真交互层（独立于单人 Fighter anchors.json 1920×409 限制）。
# 约定画布：1280×1024 透明 RGBA PNG，底边（y = 1024）中点对齐被动方 base_pos。
# 路径：res://art/interact_duo/{footjob|penetration|creampie|pinned}_duo[_nude].png
const CANVAS_SIZE := Vector2(1280.0, 1024.0)
const DISPLAY_HEIGHT := 640.0
const ART_DIR := "res://art/interact_duo/"

const B := Color("53d5ff")
const R := Color("ff5066")
const Y := Color("f5d000")
const PINK := Color("ff6aa8")
const DARK := Color("0d1017")
const WHITE := Color("fafcff")

var active := false
var kind := ""
var attacker_idx := -1
var defender_idx := -1
var anchor_pos := Vector2.ZERO
var duo_scale := 1.0
var nude_mode := false
var reduced := false
var frozen := false
var phase := 0.0
var t := 0.0
var temp_timer := 0.0
var temp_duration := 0.0
var current_tex_path := ""
var attacker_name := ""
var defender_name := ""
var pulse_tween: Tween
var _tex_cache := {}
var _font: SystemFont

func _get_font() -> SystemFont:
	if _font == null:
		_font = SystemFont.new()
		_font.font_names = PackedStringArray(["Arial", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "WenQuanYi Zen Hei"])
		_font.font_weight = 700
		_font.allow_system_fallback = true
	return _font

func resolve_texture_path(p_kind: String, p_nude: bool) -> String:
	if p_kind.is_empty():
		return ""
	if p_nude:
		var nude_path = ART_DIR + "%s_duo_nude.png" % p_kind
		if ResourceLoader.exists(nude_path):
			return nude_path
	var normal_path = ART_DIR + "%s_duo.png" % p_kind
	if ResourceLoader.exists(normal_path):
		return normal_path
	return ""

func _load_tex(path: String):
	if path.is_empty():
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

func is_unit_in_duo(actor_idx: int) -> bool:
	return active and (actor_idx == attacker_idx or actor_idx == defender_idx)

func is_temp_playing() -> bool:
	return active and ((temp_timer > 0.0 and kind == "creampie") or kind == "footjob")

func _clamp_visual_pos(p_anchor: Vector2, p_scale: float) -> Vector2:
	var half_w = (CANVAS_SIZE.x * (DISPLAY_HEIGHT / CANVAS_SIZE.y) * p_scale) * 0.5
	var margin = 24.0
	return Vector2(clampf(p_anchor.x, half_w + margin, 1920.0 - half_w - margin), p_anchor.y)

func get_hit_rect() -> Rect2:
	if not active:
		return Rect2()
	var w = 680.0 * duo_scale
	var h = 580.0 * duo_scale
	return Rect2(position.x - w * 0.5, position.y - h, w, h)

func start_duo(
	p_kind: String,
	p_attacker_idx: int,
	p_defender_idx: int,
	p_anchor: Vector2,
	p_scale: float,
	p_nude: bool,
	p_reduced: bool,
	p_duration := 0.0,
	p_attacker_name := "",
	p_defender_name := ""
) -> void:
	active = true
	kind = p_kind
	attacker_idx = p_attacker_idx
	defender_idx = p_defender_idx
	anchor_pos = p_anchor
	duo_scale = p_scale
	nude_mode = p_nude
	reduced = p_reduced
	temp_duration = maxf(0.0, p_duration)
	temp_timer = temp_duration
	attacker_name = p_attacker_name
	defender_name = p_defender_name
	position = _clamp_visual_pos(anchor_pos, duo_scale)
	current_tex_path = resolve_texture_path(kind, nude_mode)
	visible = true
	play_pulse(kind)
	queue_redraw()

func set_nude_mode(p_nude: bool) -> void:
	if nude_mode == p_nude:
		return
	nude_mode = p_nude
	if active:
		current_tex_path = resolve_texture_path(kind, nude_mode)
		queue_redraw()

func clear_duo() -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
	active = false
	kind = ""
	attacker_idx = -1
	defender_idx = -1
	temp_timer = 0.0
	temp_duration = 0.0
	phase = 0.0
	current_tex_path = ""
	visible = false
	queue_redraw()

func play_pulse(p_kind: String) -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
	if reduced:
		phase = 0.0
		queue_redraw()
		return
	pulse_tween = create_tween()
	match p_kind:
		"footjob":
			phase = 0.0
			pulse_tween.tween_property(self, "phase", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			pulse_tween.tween_property(self, "phase", 0.25, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			pulse_tween.tween_property(self, "phase", 0.85, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			pulse_tween.tween_property(self, "phase", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"penetration":
			phase = 0.0
			for _rep in range(3):
				pulse_tween.tween_property(self, "phase", 1.0, 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				pulse_tween.tween_interval(0.05)
				pulse_tween.tween_property(self, "phase", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"creampie":
			phase = 1.0
			pulse_tween.tween_property(self, "phase", 0.12, 0.65).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		"pinned":
			phase = 0.0
			for _rep in range(2):
				pulse_tween.tween_property(self, "phase", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				pulse_tween.tween_property(self, "phase", 0.1, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	queue_redraw()

func step_process(delta: float, rate := 1.0) -> bool:
	# 返回 true 表示临时演出刚刚结束，应由 battle.gd 执行退出回位。
	if not active or frozen:
		return false
	t += delta
	if temp_timer > 0.0:
		temp_timer = maxf(0.0, temp_timer - delta * minf(rate, 2.5))
		if temp_timer <= 0.0:
			return true
	if not reduced or temp_timer > 0.0:
		queue_redraw()
	return false

func _draw() -> void:
	if not active:
		return
	var s = duo_scale
	# 合并双人脚底大光圈阴影
	var ring_col = R if kind == "pinned" else (PINK if kind in ["penetration", "creampie"] else B)
	draw_set_transform(Vector2(0, -6), 0, Vector2(s, 0.16 * s))
	draw_circle(Vector2.ZERO, 390, Color("040a14d8"))
	for rad in [378, 398]:
		draw_arc(Vector2.ZERO, rad, 0, TAU, 108, Color(ring_col, 0.28), 18, true)
		draw_arc(Vector2.ZERO, rad, 0, TAU, 108, ring_col, 3.5, true)
	draw_set_transform(Vector2.ZERO)

	# 优先热替换完整双人透明 PNG（底边 y=1024 对齐 anchor_pos）
	var ratio = (DISPLAY_HEIGHT / CANVAS_SIZE.y) * s
	var draw_w = CANVAS_SIZE.x * ratio
	var draw_h = CANVAS_SIZE.y * ratio
	var anim_offset := Vector2.ZERO
	if not reduced:
		match kind:
			"footjob":
				anim_offset = Vector2(0, 10.0 * phase * s)
			"penetration":
				anim_offset = Vector2((14.0 * phase + sin(t * 4.2) * 3.0) * s, (7.0 * phase) * s)
			"creampie":
				anim_offset = Vector2(sin(t * 88.0) * 8.0 * phase * s, -4.0 * phase * s)
			"pinned":
				anim_offset = Vector2(sin(t * 3.5) * 3.0 * s, (12.0 * phase) * s)

	var tex = _load_tex(current_tex_path)
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2(-draw_w * 0.5, -draw_h) + anim_offset, Vector2(draw_w, draw_h)), false)
		return

	# 无贴图时的清晰双人程序化占位渲染，便于验收位移、朝向、接触点与动作节奏
	_draw_placeholder(s, anim_offset, ring_col)

func _draw_placeholder(s: float, anim_offset: Vector2, ring_col: Color) -> void:
	var f = _get_font()
	var atk_col = R if kind == "pinned" else B
	var def_col = B if kind == "pinned" else R
	var skin_tint = Color("ffd9e2") if nude_mode else Color("f3ebe6")
	var base := anim_offset
	var atk_label = attacker_name if not attacker_name.is_empty() else ("VESPER" if kind == "pinned" else "KANA")
	var def_label = defender_name if not defender_name.is_empty() else ("KANA" if kind == "pinned" else "VESPER")

	# 占位外框虚线标定 1280×1024 标准画布区域
	var ratio = (DISPLAY_HEIGHT / CANVAS_SIZE.y) * s
	var box_w = CANVAS_SIZE.x * ratio
	var box_h = CANVAS_SIZE.y * ratio
	var frame = Rect2(-box_w * 0.5, -box_h, box_w, box_h)
	draw_rect(frame, Color(ring_col.r, ring_col.g, ring_col.b, 0.08), true)
	draw_rect(frame, Color(ring_col.r, ring_col.g, ring_col.b, 0.35), false, 2.0)

	match kind:
		"footjob":
			# 左侧站立前倾的 Kana，右腿伸出踩压右侧跪地 Vesper
			var kana_hip = Vector2(-180 * s, -280 * s)
			var kana_head = Vector2(-160 * s, -520 * s)
			var vesper_hip = Vector2(150 * s, -155 * s)
			var vesper_head = Vector2(210 * s, -345 * s)
			var foot = vesper_hip + Vector2(-40 * s, (-28 + 34 * phase) * s)
			# 被踩方 Vesper（跪姿）
			draw_line(Vector2(220 * s, -20 * s), vesper_hip, Color(def_col, 0.72), 44 * s, true)
			draw_line(vesper_hip, vesper_head + Vector2(0, 36 * s), Color(def_col, 0.85), 54 * s, true)
			draw_circle(vesper_head, 42 * s, skin_tint)
			draw_arc(vesper_head, 42 * s, 0, TAU, 28, def_col, 5 * s, true)
			# 踩踏方 Kana（站姿）
			draw_line(Vector2(-210 * s, -20 * s), kana_hip, Color(atk_col, 0.85), 42 * s, true)
			draw_line(kana_hip, kana_head + Vector2(0, 38 * s), Color(atk_col, 0.92), 54 * s, true)
			draw_circle(kana_head, 44 * s, skin_tint)
			draw_arc(kana_head, 44 * s, 0, TAU, 28, atk_col, 5 * s, true)
			# 伸出的踩踏腿（黑丝/赤足）
			var leg_col = skin_tint if nude_mode else Color("171321")
			draw_line(kana_hip, foot, leg_col, 34 * s, true)
			draw_line(kana_hip, foot, PINK, 4 * s, true)
			draw_circle(foot, 28 * s, Color(PINK, 0.45 + 0.35 * phase))
			draw_arc(foot, 34 * s + 16 * s * phase, 0, TAU, 24, PINK, 4 * s, true)
		"penetration", "creampie":
			# 下方仰卧 Vesper（头朝右）+ 上方前倾压制/抽插 Kana（头朝右）
			var thrust = Vector2(24.0 * phase * s, 10.0 * phase * s) + base
			var def_head = Vector2(270 * s, -120 * s)
			var def_hip = Vector2(10 * s, -95 * s)
			var def_foot = Vector2(-260 * s, -85 * s)
			draw_line(def_foot, def_hip, Color(def_col, 0.72), 40 * s, true)
			draw_line(def_hip, def_head + Vector2(-36 * s, 0), Color(def_col, 0.86), 56 * s, true)
			draw_circle(def_head, 42 * s, skin_tint)
			draw_arc(def_head, 42 * s, 0, TAU, 28, def_col, 5 * s, true)
			# 上位主动方 Kana
			var atk_knee = Vector2(-170 * s, -36 * s) + thrust * 0.3
			var atk_hip = Vector2(-50 * s, -165 * s) + thrust
			var atk_head = Vector2(150 * s, -330 * s) + thrust * 0.7
			draw_line(atk_knee, atk_hip, Color(atk_col, 0.82), 42 * s, true)
			draw_line(atk_hip, atk_head + Vector2(-20 * s, 36 * s), Color(atk_col, 0.92), 56 * s, true)
			draw_circle(atk_head, 44 * s, skin_tint)
			draw_arc(atk_head, 44 * s, 0, TAU, 28, atk_col, 5 * s, true)
			# 交合接触高亮与节奏波纹
			var contact = (def_hip + atk_hip) * 0.5 + Vector2(25 * s, 32 * s)
			draw_circle(contact, (42 + 18 * phase) * s, Color(PINK, 0.45 + 0.3 * phase))
			draw_arc(contact, (54 + 26 * phase) * s, 0, TAU, 28, PINK, 4 * s, true)
			if kind == "creampie":
				for i in range(14):
					var ang = TAU * i / 14.0
					var p2 = contact + Vector2.RIGHT.rotated(ang) * ((55 + 140 * (1.0 - phase * 0.5)) * s)
					draw_line(contact, p2, Color(1, 0.97, 1, 0.88), 7 * s, true)
				draw_circle(contact, 58 * s, Color(1, 0.96, 1, 0.78))
		"pinned":
			# 左侧加奈位置：下方仰卧 Kana + 上位骑乘压制 Vesper
			var squeeze = Vector2(0, 16.0 * phase * s) + base
			var kana_head = Vector2(-250 * s, -115 * s)
			var kana_hip = Vector2(5 * s, -95 * s)
			var kana_foot = Vector2(265 * s, -85 * s)
			draw_line(kana_hip, kana_foot, Color(def_col, 0.72), 40 * s, true)
			draw_line(kana_head + Vector2(36 * s, 0), kana_hip, Color(def_col, 0.86), 56 * s, true)
			draw_circle(kana_head, 42 * s, skin_tint)
			draw_arc(kana_head, 42 * s, 0, TAU, 28, def_col, 5 * s, true)
			# 上位压制者 Vesper
			var v_hip = Vector2(-10 * s, -225 * s) + squeeze
			var v_head = Vector2(-140 * s, -415 * s) + squeeze
			draw_line(Vector2(60 * s, -80 * s), v_hip, Color(atk_col, 0.85), 42 * s, true)
			draw_line(v_hip, v_head + Vector2(18 * s, 40 * s), Color(atk_col, 0.94), 56 * s, true)
			draw_circle(v_head, 44 * s, skin_tint)
			draw_arc(v_head, 44 * s, 0, TAU, 28, atk_col, 5 * s, true)
			# 锁压冲击环
			var lock_pt = (kana_hip + v_hip) * 0.5
			draw_arc(lock_pt, (56 + 24 * phase) * s, 0, TAU, 28, R, 5 * s, true)
			draw_line(kana_head + Vector2(30 * s, -20 * s), v_head + Vector2(10 * s, 48 * s), Color(R, 0.85), 6 * s, true)

	# 顶部状态铭牌（占位调试提示）
	var tag = "DUO: %s  (%s → %s)%s" % [kind.to_upper(), atk_label, def_label, "  [NUDE]" if nude_mode else ""]
	var fsize = int(20 * maxf(0.85, s))
	var tw = f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var pill_w = tw + 36.0
	var pill_y = -box_h + 18.0 * s
	draw_rect(Rect2(-pill_w * 0.5, pill_y, pill_w, 34.0 * maxf(0.85, s)), Color(0.04, 0.06, 0.12, 0.86), true)
	draw_rect(Rect2(-pill_w * 0.5, pill_y, pill_w, 34.0 * maxf(0.85, s)), ring_col, false, 2.0)
	draw_string(f, Vector2(-tw * 0.5, pill_y + 24.0 * maxf(0.85, s)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, WHITE)
