class_name MallNpc
extends Area2D

@export var npc_name: String = "Прохожий"
@export var body_color: Color = Color("5fd3c8")
@export var kind: String = "human"
var lines: Array = []

var player_near: bool = false
var busy: bool = false
var visual: Node2D
var prompt: Label
var bob_t: float = 0.0


func _ready() -> void:
	bob_t = randf() * 6.0

	visual = Node2D.new()
	add_child(visual)
	if kind == "phone":
		_build_phone()
	else:
		_build_human()

	var name_label := Label.new()
	name_label.text = npc_name
	name_label.position = Vector2(-60, -52)
	name_label.size = Vector2(120, 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	add_child(name_label)

	prompt = Label.new()
	prompt.text = "[E]"
	prompt.position = Vector2(-20, -72)
	prompt.size = Vector2(40, 20)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 16)
	prompt.add_theme_color_override("font_color", Color("f0d020"))
	prompt.hide()
	add_child(prompt)

	var zone := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 60.0
	zone.shape = circle
	add_child(zone)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var solid := StaticBody2D.new()
	var solid_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 16)
	solid_shape.shape = rect
	solid_shape.position = Vector2(0, 18)
	solid.add_child(solid_shape)
	add_child(solid)


func _build_human() -> void:
	_part(Vector2(-10, -26), Vector2(20, 8), Color("201a18"))
	_part(Vector2(-9, -20), Vector2(18, 14), Color("f0c8a0"))
	_part(Vector2(-5, -15), Vector2(3, 3), Color("101010"))
	_part(Vector2(2, -15), Vector2(3, 3), Color("101010"))
	_part(Vector2(-12, -6), Vector2(24, 22), body_color)
	_part(Vector2(-9, 16), Vector2(7, 10), Color("202030"))
	_part(Vector2(2, 16), Vector2(7, 10), Color("202030"))


func _build_phone() -> void:
	_part(Vector2(-16, -32), Vector2(32, 62), body_color.darkened(0.5))
	_part(Vector2(-14, -30), Vector2(28, 58), body_color.darkened(0.2))
	var screen: ColorRect = _part(Vector2(-11, -26), Vector2(22, 14), Color("5fd3c8"))
	for i in 9:
		_part(
			Vector2(-9.0 + (i % 3) * 7.0, -6.0 + floori(i / 3.0) * 7.0),
			Vector2(5, 5), Color("c8ccd8")
		)
	_part(Vector2(-21, -14), Vector2(6, 28), Color("20202a"))
	var tw := create_tween().set_loops()
	tw.tween_property(screen, "modulate:a", 0.3, 0.45)
	tw.tween_property(screen, "modulate:a", 1.0, 0.45)


func _part(pos: Vector2, part_size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = part_size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(r)
	return r


func _process(delta: float) -> void:
	bob_t += delta
	visual.position.y = sin(bob_t * 3.0) * 1.5


func set_busy(value: bool) -> void:
	busy = value
	_refresh_prompt()


func _refresh_prompt() -> void:
	prompt.visible = player_near and not busy


func _on_body_entered(b: Node2D) -> void:
	if b is Player:
		player_near = true
		_refresh_prompt()


func _on_body_exited(b: Node2D) -> void:
	if b is Player:
		player_near = false
		_refresh_prompt()
