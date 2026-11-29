class_name Soul
extends CharacterBody2D

const SPEED: float = 200.0
const MIN_POS := Vector2(12, 12)
const MAX_POS := Vector2(388, 158)

var active: bool = false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func _physics_process(_delta: float) -> void:
	if not active:
		velocity = Vector2.ZERO
		return
	velocity = Game.get_move_dir() * SPEED
	move_and_slide()
	position = position.clamp(MIN_POS, MAX_POS)
