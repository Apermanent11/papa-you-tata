extends Control

const Game = preload("res://scripts/rules.gd")
var id := 0
var hot := false
var flying := false:
	set(value):
		if flying == value:
			return
		flying = value
		face.queue_redraw()
@onready var face = $Face
var poor := false
var locked_reason := ""
var order := 0
var dest := Vector2.ZERO
var angle := 0.0
var zoom := 1.0
var instant := false
var hover_time := 0.0

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(188, 282)
	pivot_offset = size / 2
	position = Vector2(48, 810)
	scale = Vector2(0.4, 0.4)
	rotation = -0.42

func place(i, n, focus, energy, reduced, block_reason := ""):
	var need_cost = Game.CARDS[id][1]
	var changed = hot != (i == focus) or poor != (energy < need_cost) or locked_reason != block_reason
	order = i
	hot = i == focus
	poor = energy < need_cost
	locked_reason = block_reason
	instant = reduced
	var t = i - (n - 1) * 0.5
	var dx = 0 if focus < 0 else signi(i - focus) * 30
	dest = Vector2(866 + t * minf(156.0, 1040.0 / n) + dx, 768 + t * t * 7.5 - (80 if hot else 0))
	angle = deg_to_rad(0.0 if hot else t * 4.2)
	zoom = 1.2 if hot else 1.0
	z_index = 65 if hot else 20 + i
	if not hot:
		hover_time = 0.0
	if changed:
		face.queue_redraw()
	set_process(true)

func _process(delta):
	if flying:
		return
	var k = 1.0 if instant else 1.0 - exp(-delta * 29)
	position = position.lerp(dest, k)
	scale = scale.lerp(Vector2.ONE * zoom, k)
	rotation = lerpf(rotation, angle, k)
	if hot and hover_time < 0.35:
		hover_time += delta
		if hover_time >= 0.35:
			face.queue_redraw()
	if position.distance_squared_to(dest) < 0.01 and absf(scale.x - zoom) < 0.0005 and absf(rotation - angle) < 0.0002:
		position = dest
		rotation = angle
		scale = Vector2.ONE * zoom
		if not hot or hover_time >= 0.35:
			set_process(false)

func contains_point(p):
	var q = get_transform().affine_inverse() * p
	return Rect2(-3, -10, 191, 292 + (62 if hot else 0)).has_point(q)
