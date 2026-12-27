extends "res://scripts/paint.gd"

const SHEET = preload("res://art/cards.webp")
static var dots: ImageTexture
static var custom_cards = {}
@onready var card = get_parent()

func _ready():
	# 所有卡牌共用一张带透明度的网点纹理，绘制时再染色。
	if dots == null:
		var image = Image.create(336, 252, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0))
		for i in range(28):
			for j in range(21):
				image.fill_rect(Rect2i(12 * i + 4, 12 * j + 4, 4, 4), Color.WHITE)
		dots = ImageTexture.create_from_image(image)

func _draw_vector_chibi(id: int, mid: float, accent: Color, ink: Color) -> void:
	var c = Vector2(mid, 114)
	# Q版魔性小人背景光环与动作矢量插画（支持 res://art/cards/card_{id}.png 热替换）
	draw_circle(c, 50, Color(accent, 0.22))
	draw_arc(c, 48, 0, TAU, 36, accent, 2.5, true)
	var head = c + Vector2(0, -18)
	draw_circle(head, 20, Color("fff4eb"))
	draw_arc(head, 20, 0, TAU, 24, ink, 2.5, true)
	# Q版眼睛
	draw_circle(head + Vector2(-7, 1), 3, ink)
	draw_circle(head + Vector2(7, 1), 3, ink)
	# 身体与派系动作道具
	draw_line(head + Vector2(0, 20), c + Vector2(0, 28), ink, 5, true)
	match id:
		7: # 频率超载
			for s in [-1, 1]:
				draw_arc(c + Vector2(s * 24, 4), 16, -0.8, 0.8, 12, Color("3ee8ff"), 3, true)
			icon("bolt", mid, 114, 42, Color("ffea55"))
		8: # 口塞
			draw_line(head + Vector2(-18, 8), head + Vector2(18, 8), ink, 5, true)
			draw_circle(head + Vector2(0, 8), 8, accent)
		9: # 皮鞭
			var whip = PackedVector2Array([c + Vector2(-34, 24), c + Vector2(-4, -10), c + Vector2(32, -26), c + Vector2(44, 6)])
			draw_polyline(whip, accent, 4.5, true)
		10: # 导电凝胶
			for k in range(-1, 2):
				draw_circle(c + Vector2(k * 18, 12 + abs(k) * 8), 11, Color("46f0d2cc"))
			icon("gel", mid, 118, 36, WHITE)
		11: # 催眠怀表
			draw_line(c + Vector2(24, -44), c + Vector2(24, -4), ink, 2.5, true)
			draw_circle(c + Vector2(24, 10), 18, Color("ffe27a"))
			draw_arc(c + Vector2(24, 10), 18, 0, TAU, 24, ink, 2.5, true)
			draw_arc(c + Vector2(24, 10), 10, 0, TAU * 0.75, 16, accent, 2.5, true)
		12: # 拘束皮衣换装
			var suit = PackedVector2Array([c + Vector2(-18, -2), c + Vector2(18, -2), c + Vector2(22, 34), c + Vector2(-22, 34)])
			draw_colored_polygon(suit, Color("1a1026"))
			draw_polyline(suit, accent, 2.5, true)
			icon("crown", mid, 118, 32, accent)
		13: # 黑丝践踏
			var leg = PackedVector2Array([c + Vector2(-22, -32), c + Vector2(4, -32), c + Vector2(14, 24), c + Vector2(36, 30), c + Vector2(32, 42), c + Vector2(-6, 36)])
			draw_colored_polygon(leg, Color("181422"))
			draw_polyline(leg, accent, 2.5, true)
		14: # 强制推倒
			draw_line(c + Vector2(-34, 12), c + Vector2(28, 30), ink, 6, true)
			icon("arrow", mid + 14, 96, 30, accent)
		15: # 连贯抽插
			for k in range(3):
				draw_line(c + Vector2(-36, -6 + k * 14), c + Vector2(28, -6 + k * 14), accent, 4, true)
			icon("heart", mid, 116, 40, accent)
		16: # 深度核心超载内射
			for i in range(8):
				draw_line(c, c + Vector2.RIGHT.rotated(TAU * i / 8.0) * 44, Color("ff9cc2"), 3, true)
			icon("bolt", mid, 114, 44, Color("ff3366"))
		17: # 挣脱
			icon("break", mid, 116, 46, accent)
		18: # 忍耐
			icon("shield", mid, 116, 46, accent)
		_:
			icon(Game.CARDS[id][3], mid, 116, 44, accent)

func _draw():
	var id = card.id
	var hot = card.hot
	var poor = card.poor
	var locked_reason = card.locked_reason
	var flying = card.flying
	var hover_time = card.hover_time
	var d = Game.CARDS[id]
	var a = Color(d[4])
	var ink = Color("11151b")
	var paper = Color("faf7f0")
	var mid = 94 if hot else 87
	if hot and not flying:
		plate(-5, -5, 198, 292, Y if locked_reason.is_empty() else R, 15)
	plate(3, 6, 188, 282, Color("03061188"), 13)
	plate(0, 0, 188, 282, ink, 10, Color("efe7d8"), 2)
	plate(5, 5, 178, 272, paper, 7)
	plate(9, 9, 170, 264, paper, 5, ink, 1.5)
	center(d[0], 94, 30, 14 if d[0].length() >= 7 else (16 if d[0].length() >= 5 else 18), ink)
	draw_texture_rect(dots, Rect2(10, 49, 168, 126), false, Color(a, 0.7))
	line(9, 47, 179, 47, ink)
	line(9, 182, 179, 182, ink)

	# 优先检测 res://art/cards/card_{id}.png 热替换；否则前 8 张复用 cards.webp，其余使用 Q 版程序绘制
	var custom_path = "res://art/cards/card_%d.png" % id
	if not custom_cards.has(id):
		custom_cards[id] = load(custom_path) if ResourceLoader.exists(custom_path) else null
	if custom_cards[id] != null:
		draw_texture_rect(custom_cards[id], Rect2(mid - 64, 51, 128, 128), false)
	elif id < 8:
		var cell = SHEET.get_size() / Vector2(4, 2)
		var rect = Rect2(Vector2(id % 4, floori(id / 4.0)) * cell, cell)
		draw_texture_rect_region(SHEET, Rect2(mid - 64, 51, 128, 128), rect)
	else:
		_draw_vector_chibi(id, mid, a, ink)

	plate(mid - 42, 172, 84, 28, a, 5, ink, 3)
	icon(d[3], mid - 25, 186, 18, ink)
	center(d[2], mid + 10, 186, 16, ink)
	center(d[5], mid, 221, 15 if d[5].length() > 8 else 17, ink)
	center(d[6], mid, 247, 15 if d[6].length() > 8 else 17, Color("a92929") if id in [0, 3, 4, 15, 16] else ink)

	var is_blocked = poor or not locked_reason.is_empty()
	if is_blocked:
		plate(0, 0, 188, 282, Color("0d121cb0"))
		if not locked_reason.is_empty():
			# 机能锁徽章
			plate(44, 98, 100, 34, Color("2a0f1ae8"), 6, R, 2)
			icon("chain", 64, 115, 20, R)
			center("LOCK", 104, 115, 15, R, true)
	var hex = PackedVector2Array()
	for j in range(6):
		hex.append(Vector2(14, 8) + Vector2.UP.rotated(j * PI / 3) * 25)
	draw_colored_polygon(hex, R if poor else (Color("808899") if is_blocked else Y))
	hex.append(hex[0])
	draw_polyline(hex, ink, 4, true)
	center(d[1], 14, 8, 29, ink, true)

	if hot and hover_time >= 0.35 and not flying:
		var box_h = 114 if not locked_reason.is_empty() else 92
		plate(-38, -box_h - 27, 264, box_h, Color("09101eef"), 9, R if not locked_reason.is_empty() else a, 1.6)
		var rows = ceili(d[7].length() / 15.0)
		wrapped(d[7], -25, -box_h - 6, 15, ceili(float(d[7].length()) / maxi(1, rows)))
		if not locked_reason.is_empty():
			txt("⚠ " + locked_reason, -25, -43, 14, R)
