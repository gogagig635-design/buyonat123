class_name EnemyNPC
extends Area2D

const WORLD_SCALE: float = 3.0

@export var enemy_id: String = "alt_girl"

var player_near: bool = false
var busy: bool = false
var data: Dictionary
var sprite: Sprite2D

@onready var hint: Label = $Hint


func _ready() -> void:
	data = EnemyData.get_enemy(enemy_id)

	# Старые ColorRect-заглушки больше не нужны: рисуем пиксель-арт.
	for child in get_children():
		if child is ColorRect:
			child.queue_free()

	sprite = PixelArt.make_sprite(data["sprite"], data["palette"], WORLD_SCALE)
	add_child(sprite)
	move_child(sprite, 0)  # под подсказкой
	hint.position = Vector2(-50, -76)

	if Game.is_spared(enemy_id):
		sprite.texture = PixelArt.make_texture(
			data["sprite"], PixelArt.merged(data["palette"], data["calm_palette"])
		)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	refresh_hint()


func set_busy(value: bool) -> void:
	busy = value
	refresh_hint()


func refresh_hint() -> void:
	hint.visible = player_near and not busy


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		player_near = true
		refresh_hint()


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		player_near = false
		refresh_hint()
