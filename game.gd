extends Node

var current_enemy: String = "alt_girl"
var spared: Dictionary = {}
var killed: Dictionary = {}
var player_pos: Vector2 = Vector2.ZERO
var has_pos: bool = false
var zone: String = "mall"


func is_spared(enemy_id: String) -> bool:
	return bool(spared.get(enemy_id, false))


func set_spared(enemy_id: String) -> void:
	spared[enemy_id] = true


func is_killed(enemy_id: String) -> bool:
	return bool(killed.get(enemy_id, false))


func set_killed(enemy_id: String) -> void:
	killed[enemy_id] = true


func alt_girl_done() -> bool:
	return is_spared("alt_girl") or is_killed("alt_girl")


func enemy_data(enemy_id: String) -> Dictionary:
	var d: Dictionary = EnemyData.get_enemy(enemy_id).duplicate(true)
	if enemy_id == "alt_girl":
		d.merge(AltGirlLines.DATA, true)
	return d


func get_move_dir() -> Vector2:
	var right: bool = Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var left: bool = Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var down: bool = Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var up: bool = Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var dir := Vector2(float(right) - float(left), float(down) - float(up))
	return dir.normalized()


func is_confirm(event: InputEvent) -> bool:
	if event is InputEventKey:
		var k := event as InputEventKey
		return k.pressed and not k.echo and k.physical_keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER]
	return false
