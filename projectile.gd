class_name Projectile
extends Area2D

signal hit

var velocity: Vector2 = Vector2.ZERO
var life_rect: Rect2 = Rect2()
var kind: String = ""

var is_beam: bool = false
var armed: bool = true
var warn_time: float = 0.0
var beam_time: float = 0.0

var homing_target: Node2D = null
var homing_speed: float = 0.0
var homing_time: float = 0.0

var shape: CollisionShape2D
var body: ColorRect


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func setup(new_kind: String, new_size: Vector2, new_velocity: Vector2, new_life: Rect2) -> void:
	kind = new_kind
	velocity = new_velocity
	life_rect = new_life

	body = ColorRect.new()
	body.size = new_size
	body.position = -new_size / 2.0
	body.color = _color_for(kind)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)

	if kind == "tray":
		var inner := ColorRect.new()
		inner.size = new_size - Vector2(4, 4)
		inner.position = -inner.size / 2.0
		inner.color = Color("d8dae6")
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(inner)

	shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = new_size - Vector2(2, 2)
	shape.shape = rs
	add_child(shape)


func make_beam(warn: float, duration: float) -> void:
	is_beam = true
	armed = false
	warn_time = warn
	beam_time = duration
	shape.set_deferred("disabled", true)
	body.modulate.a = 0.25


func make_homing(target: Node2D, speed: float, time: float) -> void:
	homing_target = target
	homing_speed = speed
	homing_time = time


func _color_for(k: String) -> Color:
	match k:
		"cola":
			return Color("c0302f")
		"fries":
			return Color("f0c040")
		"pearl":
			return Color("a8693f")
		"tray":
			return Color("9aa0b0")
		"pager":
			return Color("ff3fa0")
		"beam":
			return Color.WHITE
		_:
			return Color.from_hsv(0.0, 0.0, randf_range(0.7, 1.0))


func _physics_process(delta: float) -> void:
	if is_beam:
		_update_beam(delta)
		return
	if homing_time > 0.0 and homing_target != null and is_instance_valid(homing_target):
		homing_time -= delta
		var dir: Vector2 = (homing_target.global_position - global_position).normalized()
		velocity = velocity.lerp(dir * homing_speed, minf(1.0, 4.0 * delta))
	position += velocity * delta
	if not life_rect.has_point(global_position):
		queue_free()


func _update_beam(delta: float) -> void:
	if not armed:
		warn_time -= delta
		body.modulate.a = 0.25 if int(warn_time * 16.0) % 2 == 0 else 0.5
		if warn_time <= 0.0:
			armed = true
			body.modulate.a = 1.0
			shape.set_deferred("disabled", false)
		return
	beam_time -= delta
	for b in get_overlapping_bodies():
		if b is Soul:
			hit.emit()
	if beam_time <= 0.0:
		queue_free()


func _on_body_entered(b: Node2D) -> void:
	if armed and b is Soul:
		hit.emit()
