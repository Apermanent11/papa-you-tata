extends "res://scripts/paint.gd"

# 图集与锚点与网页版一致，左上角原点。所有部位、配件、体位与表情均支持 res://art/ 同名 PNG 热替换。
const SHEETS = {
	"A": preload("res://art/A.webp"),
	"B": preload("res://art/B.webp"),
	"C": preload("res://art/C.webp"),
	"D": preload("res://art/D.webp")
}
const ASSET_PATHS = {
	"body": {},
	"costume": {},
	"sockets": {},
	"interact": {},
	"face": {}
}

static var frames = {}
var u: Dictionary
var team: Color
var aimed := false
var still := false
var frozen := false
var nude_mode := false
var has_nude_art := false
var t := 0.0
var shake := 0.0
var pose := ""
var points := []
var source: Rect2
var origin: Vector2
var height: float
var skin := ""
var snapshot := ""

var base_pos := Vector2.ZERO
var interact_kind := ""
var interact_timer := 0.0
var interact_phase := 0.0
var interact_tween: Tween
var ride_offset := Vector2.ZERO

func setup(unit, count):
	u = unit
	if frames.is_empty():
		frames = JSON.parse_string(FileAccess.get_file_as_string("res://art/anchors.json"))
	team = B if u.i < 0 else R
	var multi = u.i >= 0 and count > 1
	var centers = [[1460], [1210, 1650], [920, 1310, 1700]]
	base_pos = Vector2(445 if u.i < 0 else centers[count - 1][u.i], 580 if multi else 730)
	position = base_pos
	scale = Vector2.ONE * ([1.0, 0.71, 0.61][count - 1] if multi else 1.0)
	t = 0.4 * u.i
	refresh()

func _ready():
	for layer in get_children():
		layer.draw.connect(draw_layer.bind(layer))
	if has_node("Sockets/Interact"):
		$Sockets/Interact.draw.connect(draw_interact.bind($Sockets/Interact))

func refresh():
	if not u:
		return
	var s = str(u) + "|nude=" + str(nude_mode)
	if snapshot == s:
		return
	snapshot = s
	if u.i < 0 and u.get("pinned", 0) > 0:
		pose = "D"
	else:
		pose = Game.pose(u)
	skin = ("kana_" if u.i < 0 else "vesper_") + pose
	has_nude_art = nude_mode and not _resolve_art("body", skin + "_nude", "res://art/characters/%s_nude.png" % skin).is_empty()
	var f = frames[pose][int(u.i >= 0)]
	points = f[5]
	source = Rect2(f[0], f[1], f[2], f[3])
	height = f[4]
	var ratio = height / f[3]
	origin = Vector2((-f[2] / 2.0 - (91 if pose == "A" and u.i >= 0 else 0)) * ratio, -height)
	for node in get_children():
		if node != $Shadow:
			node.position = origin
			node.scale = Vector2.ONE * ratio
		node.queue_redraw()
	if has_node("Sockets/Interact"):
		$Sockets/Interact.position = Vector2.ZERO
		$Sockets/Interact.scale = Vector2.ONE
		if u.get("in_penetration", false) and interact_kind == "":
			interact_kind = "penetration"
			interact_timer = 1.2
		elif not u.get("in_penetration", false) and interact_kind == "penetration" and interact_timer <= 0.0:
			interact_kind = ""
		$Sockets/Interact.queue_redraw()
	modulate = Color(1, 1, 1, 0.48 if u.dead else 1.0)

func _process(delta):
	if frozen or not u:
		return
	t += delta
	shake = maxf(0, shake - delta * 4.2)
	if interact_timer > 0.0:
		interact_timer = maxf(0.0, interact_timer - delta)
		if interact_timer <= 0.0 and not u.get("in_penetration", false):
			interact_kind = ""
		if has_node("Sockets/Interact"):
			$Sockets/Interact.queue_redraw()
	var bob = 1.0 if still or u.dead else 1.0 + 0.005 * sin(t * 2.2)
	var vibe_x = 0.0
	if not still and not u.dead and u.get("probe", 0) > 0:
		vibe_x = sin(t * 78.0) * (1.8 + u.probe * 0.8)
	for child in get_children():
		if child == $Shadow:
			continue
		child.position.y = -height * bob
		child.position.x = origin.x + (sin(t * 127) * shake * 14 if not still else 0.0) + vibe_x
		child.scale.y = height / source.size.y * bob
	var body_tint = Color.WHITE * (1.0 + shake * 0.7 + (0.21 if aimed else 0.0))
	if u.get("sens", 0) > 0:
		body_tint = body_tint.lerp(Color("ffb6db"), 0.25 + 0.12 * sin(t * 4.5))
	elif u.get("cond", 0) > 0:
		body_tint = body_tint.lerp(Color("8ff7ff"), 0.22 + 0.10 * sin(t * 6.0))
	elif nude_mode and not has_nude_art:
		body_tint = body_tint.lerp(Color("ffd9e2"), 0.18)
	$Body.modulate = body_tint
	if not still:
		if u.gel or u.bind or u.probe or u.pulse or u.mute or u.cond or u.hypno or u.whip or u.in_penetration:
			$Sockets.queue_redraw()
			if has_node("Sockets/Interact"):
				$Sockets/Interact.queue_redraw()
		if u.load > 25 or u.gel or u.sens or u.cond or u.in_penetration:
			$Fluids.queue_redraw()

func mark(active):
	if aimed == active:
		return
	aimed = active
	$Shadow.queue_redraw()
	$Body.queue_redraw()

func pt(n):
	return Vector2(points[n][0], points[n][1])

func _resolve_art(category: String, key: String, fallback_path: String) -> String:
	var mapped = ASSET_PATHS.get(category, {}).get(key, "")
	if not mapped.is_empty() and ResourceLoader.exists(mapped):
		return mapped
	if ResourceLoader.exists(fallback_path):
		return fallback_path
	return ""

func override_art(layer, category: String, key: String, fallback_path := "") -> bool:
	var path = _resolve_art(category, key, fallback_path)
	if path.is_empty():
		return false
	layer.draw_texture_rect(load(path), Rect2(Vector2.ZERO, source.size), false)
	return true

func play_interact_anim(kind: String) -> void:
	interact_kind = kind
	interact_timer = 0.85 if kind != "penetration" else 1.4
	if has_node("Sockets/Interact"):
		$Sockets/Interact.queue_redraw()
	if still:
		return
	if interact_tween and interact_tween.is_valid():
		interact_tween.kill()
	interact_tween = create_tween()
	match kind:
		"footjob":
			interact_phase = 0.0
			interact_tween.tween_property(self, "interact_phase", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			interact_tween.tween_property(self, "interact_phase", 0.25, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			interact_tween.tween_property(self, "interact_phase", 0.0, 0.16)
			shake = maxf(shake, 0.85)
		"penetration":
			interact_phase = 0.0
			for _rep in range(3):
				interact_tween.tween_property(self, "interact_phase", 1.0, 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				interact_tween.tween_interval(0.05)
				interact_tween.tween_property(self, "interact_phase", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			shake = maxf(shake, 1.1)
		"creampie":
			interact_phase = 1.0
			interact_tween.tween_property(self, "interact_phase", 0.0, 0.55)
			shake = 1.4
		"vibrate_burst", "whip", "pushdown":
			shake = 1.15

func set_pinned_ride(active: bool, target_pos := Vector2.ZERO) -> void:
	if still:
		position = target_pos + Vector2(60, 0) if active else base_pos
		return
	var tw = create_tween()
	if active:
		tw.tween_property(self, "position", target_pos + Vector2(68, -12), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(self, "position", base_pos, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func draw_layer(l):
	if not u:
		return
	match str(l.name):
		"Shadow":
			var c = Y if aimed else team
			l.draw_set_transform(Vector2(0, -5), 0, Vector2(1, 0.16))
			l.draw_circle(Vector2.ZERO, 285, Color("040a14ce"))
			for rad in [275, 294]:
				l.draw_arc(Vector2.ZERO, rad, 0, TAU, 110, Color(c, 0.25), 17, true)
				l.draw_arc(Vector2.ZERO, rad, 0, TAU, 110, c, 3, true)
			for i in range(36):
				l.draw_arc(Vector2.ZERO, 308, i * TAU / 36, i * TAU / 36 + 0.11, 6, c, 6, true)
		"Body":
			if nude_mode and override_art(l, "body", skin + "_nude", "res://art/characters/%s_nude.png" % skin):
				return
			if override_art(l, "body", skin, "res://art/characters/%s.png" % skin):
				return
			var rect = Rect2(Vector2.ZERO, source.size)
			var sheet = SHEETS[pose]
			var shade = [Color.WHITE, Color("d7c6ff"), Color("aef5ff")][maxi(u.i, 0)]
			if aimed or u.sens or u.cond:
				var c = Y if aimed else (Color("48f0ff") if u.cond else Color("fa4097"))
				for i in range(8):
					l.draw_texture_rect_region(sheet, Rect2(Vector2.RIGHT.rotated(i * PI / 4) * 12, source.size), source, Color(c, 0.19))
			if pose == "A":
				var cuts = [[0, 0, 680, 710], [0, 710, 637, 175], [0, 885, 680, 139]] if u.i < 0 else [[54, 0, 852, 620], [0, 620, 906, 266], [70, 886, 836, 138]]
				for v in cuts:
					var dest = Rect2(v[0], v[1], v[2], v[3])
					l.draw_texture_rect_region(sheet, dest, Rect2(dest.position + source.position, dest.size), shade)
			else:
				l.draw_texture_rect_region(sheet, rect, source, shade)
		"Costume":
			var prefix = "kana_" if u.i < 0 else "vesper_"
			if u.get("outfit_bound", false):
				var bound_path = _resolve_art("costume", skin + "_bound", "res://art/costumes/%s_bound.png" % skin)
				if not bound_path.is_empty():
					l.draw_texture_rect(load(bound_path), Rect2(Vector2.ZERO, source.size), false)
				else:
					# 紧身漆皮拘束衣程序覆盖层
					var chest = pt(2)
					var hip = pt(3)
					var torso = PackedVector2Array([
						chest + Vector2(-46, -24), chest + Vector2(46, -24),
						hip + Vector2(52, 34), hip + Vector2(-52, 34)
					])
					l.draw_colored_polygon(torso, Color("190e24d8"))
					torso.append(torso[0])
					l.draw_polyline(torso, Color("d46bff"), 4, true)
					l.draw_line(chest + Vector2(-38, -10), hip + Vector2(38, 22), Color("ff66c4cc"), 3, true)
					l.draw_line(chest + Vector2(38, -10), hip + Vector2(-38, 22), Color("ff66c4cc"), 3, true)
			if nude_mode:
				return
			for i in range(6):
				var v = u.armor[i]
				var state = "intact" if v > 50 else ("torn" if v else "broken")
				var key = prefix + pose + "_" + Game.SLOTS[i] + "_"
				var fb = "res://art/costumes/%s%s.png" % [key, state]
				if u.bind and override_art(l, "costume", key + "bound", "res://art/costumes/%sbound.png" % key):
					continue
				if override_art(l, "costume", key + state, fb) or v > 50:
					continue
				for j in range(1 if v else 3):
					var a = pt(4 + i) + Vector2(0, j * 20)
					var vec = Vector2(29 if v else 47, -17)
					if pose == "D":
						vec = vec.rotated(PI / 2)
					l.draw_line(a - vec, a + vec, Color("1b111f"), 9, true)
					l.draw_line(a - vec * 0.9, a + vec * 0.9, Color("ff8448" if i in [0, 5] else "e4a58c"), 5, true)
					for k in [-0.52, -0.3, 0.4]:
						var b = a + k * vec
						l.draw_line(b - Vector2(4, 7), b + Vector2(4, 7), Color("efe6d9"), 1.6, true)
		"Sockets":
			sockets(l)
		"Face":
			var mood = "overload" if u.load >= 90 else ("heart" if (u.load >= 65 or u.get("hypno", 0) > 0 or u.get("stun", 0) > 0) else ("blush" if (u.sens or u.load >= 30) else "cold"))
			if override_art(l, "face", skin + "_" + mood, "res://art/face/%s_%s.png" % [skin, mood]) or mood == "cold":
				return
			l.draw_circle(pt(0) + Vector2(0, 15), 20, Color("ff498352"))
			if mood in ["heart", "overload"]:
				var heart = load("res://art/icons/heart.svg")
				l.draw_texture_rect(heart, Rect2(pt(0) - Vector2(13, 13), Vector2(26, 26)), false, Color("ff2074"))
			if mood == "overload":
				l.draw_circle(pt(1), 8, Color("e96786"))
				l.draw_line(pt(1), pt(1) + Vector2(4, 24), Color("e6f8ffcc"), 3, true)
		"Fluids":
			if u.load > 25 or u.gel or u.sens or u.cond or u.in_penetration:
				for i in [0, 5, 8]:
					var h = fmod(t * 55 + i * 17, 80)
					l.draw_circle(pt(i) + Vector2(18, h), 4, Color(0.9, 1, 1, 1 - h / 80.0))
			if u.cond > 0:
				for j in range(4):
					var p = pt(2 + (j % 2)) + Vector2(sin(t * 7 + j) * 28, cos(t * 5 + j) * 18)
					l.draw_circle(p, 5, Color("6afaffb0"))
			if u.in_penetration or interact_kind == "creampie":
				var hip = pt(3)
				for k in range(5):
					var d = fmod(t * 42 + k * 14, 52)
					l.draw_circle(hip + Vector2(-18 + k * 9, 16 + d), 5, Color(1, 0.98, 1, 0.85 - d / 65.0))

func accessory(l, key: String, p: Vector2, size_px: Vector2) -> bool:
	var path = _resolve_art("sockets", key, "res://art/sockets/%s.png" % key)
	if path.is_empty():
		return false
	l.draw_texture_rect(load(path), Rect2(p - size_px / 2, size_px), false)
	return true

func sockets(l):
	var chest = pt(2)
	var hip = pt(3)
	var mouth = pt(1)
	var mid = (chest + hip) / 2
	if u.gel and not accessory(l, "socket_parasite", hip, Vector2(310, 230)):
		for i in range(-2, 3):
			var q = hip + Vector2(i * 48, 15 * sin(i + t * 3))
			l.draw_circle(q, 55, Color("37fbc05c"))
			l.draw_arc(q, 54, PI, PI * 1.45, 15, Color("c0ffec"), 4, true)
			l.draw_circle(q + Vector2(0, 40 + fmod(t * 70 + i * 23 + 70, 95)), 7, Color("65efcaaf"))
	if u.bind and not accessory(l, "socket_body", mid, Vector2(460, 520)):
		for i in range(6):
			var v = Vector2(170, 90 * (-1 if i % 2 else 1))
			var p = mid + Vector2(0, -110 + i * 52)
			l.draw_line(p - v, p + v, Color("a041ff99"), 17, true)
			l.draw_line(p - v, p + v, Color("e4bcff"), 5, true)
			l.draw_circle(p + v * sin(i + t * 4), 7, WHITE)
		l.draw_circle(mid, 32, Color("361550"))
		l.draw_texture_rect(preload("res://art/icons/chain.svg"), Rect2(mid - Vector2(24, 24), Vector2(48, 48)), false)
	if u.probe and not accessory(l, "socket_groin", hip, Vector2(124, 85)):
		var p = hip + Vector2(sin(t * 105) * (4 + u.probe * 1.5), cos(t * 95) * 3)
		l.draw_circle(p, 34, Color("0c233d"))
		l.draw_circle(p, 32, B, false, 5, true)
		l.draw_circle(p, 16, WHITE)
		for a in [0, PI]:
			l.draw_arc(p, 49 + 5 * sin(t * 16), a - 0.7, a + 0.7, 20, B, 5, true)
	if u.pulse and not accessory(l, "socket_chest", chest, Vector2(180, 150)):
		var wire = PackedVector2Array([chest - Vector2(48, 0), chest + Vector2(-22, 93), chest + Vector2(29, 65), chest + Vector2(48, 0)])
		l.draw_polyline(wire, DARK, 11, true)
		l.draw_polyline(wire, Y, 4, true)
		for j in [-1, 1]:
			var q = chest + Vector2(48 * j, 0)
			l.draw_circle(q, 29, Y)
			l.draw_circle(q, 24, DARK)
			l.draw_circle(q, 14 + 3 * sin(t * 6), Y)
	if u.mute and not accessory(l, "socket_mouth", mouth, Vector2(80, 45)):
		l.draw_line(mouth - Vector2(15, 0), mouth + Vector2(50, -15), DARK, 13, true)
		l.draw_circle(mouth, 18, Color("c971ff"))
		l.draw_circle(mouth, 12, Color("531d50"))
	if u.get("whip", 0) > 0:
		for k in range(3):
			var p = mid + Vector2(-40 + k * 25, -45 + k * 34)
			l.draw_line(p - Vector2(42, 16), p + Vector2(44, -12), Color("ff325acc"), 6, true)

func draw_interact(l):
	if not u:
		return
	var hip = pt(3)
	var chest = pt(2)
	var mid = (chest + hip) * 0.5
	# 加奈被压制态独立层
	if u.i < 0 and u.get("pinned", 0) > 0:
		var pin_path = _resolve_art("interact", "kana_pinned", "res://art/interact/kana_pinned.png")
		if not pin_path.is_empty():
			l.draw_texture_rect(load(pin_path), Rect2(Vector2.ZERO, source.size), false)
		else:
			for i in range(4):
				var p = mid + Vector2(0, -45 + i * 34)
				l.draw_line(p - Vector2(140, 26), p + Vector2(140, -26), Color("ff3b6b99"), 11, true)
		return
	if interact_kind == "footjob":
		var fj_path = _resolve_art("interact", "footjob_poseC", "res://art/interact/footjob_poseC.png")
		var step_offset = Vector2(-28 * (1.0 - interact_phase), -90 * (1.0 - interact_phase))
		if not fj_path.is_empty():
			l.draw_texture_rect(load(fj_path), Rect2(step_offset, source.size), false)
		else:
			var foot = hip + step_offset + Vector2(-10, -10)
			var sock = PackedVector2Array([
				foot + Vector2(-120, -160), foot + Vector2(-65, -180),
				foot + Vector2(36, -12), foot + Vector2(58, 22),
				foot + Vector2(-16, 36), foot + Vector2(-42, 8)
			])
			l.draw_colored_polygon(sock, Color("15111ee8"))
			sock.append(sock[0])
			l.draw_polyline(sock, Color("ff7ca8"), 3.5, true)
			l.draw_circle(foot + Vector2(10, 8), 26, Color("ff7ca844"))
	elif u.get("in_penetration", false) or interact_kind == "penetration":
		var pen_path = _resolve_art("interact", "penetration_poseD", "res://art/interact/penetration_poseD.png")
		var thrust = Vector2(18.0 * interact_phase, 6.0 * interact_phase)
		if not pen_path.is_empty():
			l.draw_texture_rect(load(pen_path), Rect2(thrust, source.size), false)
		else:
			var p = hip + thrust
			l.draw_circle(p, 48, Color("ff4d8842"))
			l.draw_arc(p, 56 + 10 * interact_phase, 0, TAU, 28, Color("ff77aa"), 4, true)
			for r in range(3):
				l.draw_line(p + Vector2(-65, -16 + r * 16), p + Vector2(-24, -10 + r * 10), Color("ff99cc"), 4, true)
	if interact_kind == "creampie":
		var cp_path = _resolve_art("interact", "creampie_poseD", "res://art/interact/creampie_poseD.png")
		if not cp_path.is_empty():
			l.draw_texture_rect(load(cp_path), Rect2(Vector2.ZERO, source.size), false)
		else:
			var p = hip
			for i in range(12):
				var v = Vector2.RIGHT.rotated(TAU * i / 12.0) * (26 + 74 * (1.0 - interact_phase))
				l.draw_line(p, p + v, Color(1, 0.96, 0.99, 0.85 * interact_phase + 0.2), 5, true)
			l.draw_circle(p, 44, Color(1, 0.97, 1, 0.72))
