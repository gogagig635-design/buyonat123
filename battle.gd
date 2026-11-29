extends Node2D

enum State { MENU, SUBMENU, ATTACK, TEXT, DODGE, END }

const MAX_HP: int = 20
const MAX_CHILL: int = 100
const DODGE_TIME: float = 5.0
const SPAWN_INTERVAL: float = 0.4
const HIT_DAMAGE: int = 3
const INVULN_TIME: float = 0.8
const SOUL_START := Vector2(200, 85)
const BOX_SIZE := Vector2(400, 170)
const CHILL_BAR_WIDTH: float = 300.0
const HP_BAR_WIDTH: float = 100.0
const ENEMY_BAR_WIDTH: float = 300.0
const ENEMY_SCALE: float = 5.0
const PATTERN_INTERVAL: Dictionary = {
	"boba": 0.22, "trays": 1.15, "pager": 1.4, "flash": 1.0, "combo": 0.55,
}

# Атака на тайминг
const ATTACK_WIDTH: float = 392.0
const ATTACK_SPEED: float = 420.0
const CURSOR_W: float = 6.0
const PERFECT_ZONE: float = 12.0
const MAX_ATTACK_DAMAGE: int = 20

var data: Dictionary
var enemy_sprite: Sprite2D
var tex_normal: ImageTexture
var tex_calm: ImageTexture
var is_calm: bool = false

var state: State = State.MENU
var hp: int = MAX_HP
var chill: int = 0
var items_left: int = 1
var enemy_max_hp: int = 40
var enemy_hp: int = 40
var attack_x: float = 0.0
var dodge_left: float = 0.0
var spawn_cd: float = 0.0
var invuln: float = 0.0
var t: float = 0.0
var current_pattern: String = ""
var turn_count: int = 0
var last_event: String = ""
var said_phase2: bool = false
var beam_vertical: bool = false

# Узлы (создаются в _build_ui)
var enemy: Node2D
var name_label: Label
var chill_fill: ColorRect
var chill_label: Label
var hp_label: Label
var hp_fill: ColorRect
var enemy_hp_back: ColorRect
var enemy_hp_fill: ColorRect
var message_label: Label
var sub_menu: VBoxContainer
var main_menu: HBoxContainer
var attack_ui: Node2D
var attack_cursor: ColorRect
var battle_box: Node2D
var soul: Soul
var projectiles: Node2D
var speech_box: Node2D
var speech_label: Label
var attack_btn: Button
var vibe_btn: Button
var item_btn: Button
var flee_btn: Button
var spare_btn: Button
var dial_btn: Button
var tape_btn: Button
var back_btn: Button


func _ready() -> void:
	_build_ui()

	# --- Загружаем врага из данных ---
	data = Game.enemy_data(Game.current_enemy)
	enemy_max_hp = int(data.get("hp", 40))
	enemy_hp = enemy_max_hp
	name_label.text = data["name"]
	enemy_sprite = PixelArt.make_sprite(data["sprite"], data["palette"], ENEMY_SCALE)
	enemy.add_child(enemy_sprite)
	tex_normal = enemy_sprite.texture as ImageTexture
	tex_calm = PixelArt.make_texture(
		data["sprite"], PixelArt.merged(data["palette"], data["calm_palette"])
	)
	dial_btn.text = data["vibe1"]["label"]
	tape_btn.text = data["vibe2"]["label"]

	attack_btn.pressed.connect(_on_attack_pressed)
	vibe_btn.pressed.connect(_on_vibe_pressed)
	item_btn.pressed.connect(_on_item_pressed)
	flee_btn.pressed.connect(_on_flee_pressed)
	spare_btn.pressed.connect(_on_spare_pressed)
	dial_btn.pressed.connect(_on_dial_pressed)
	tape_btn.pressed.connect(_on_tape_pressed)
	back_btn.pressed.connect(_on_back_pressed)

	soul.active = false
	state = State.TEXT
	_set_main_enabled(false)
	_update_ui()
	await _show_message(data["intro"])
	_start_menu()


# ---------- Построение интерфейса кодом ----------

func _rect(parent: Node, pos: Vector2, rect_size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = rect_size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(parent: Node, pos: Vector2, label_size: Vector2, text: String, font_size: int, centered: bool) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = label_size
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, font_size: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", font_size)
	parent.add_child(b)
	return b


func _build_backdrop() -> void:
	# Контейнер с чёрно-белым шейдером: серый только фон
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	float g = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	g = clamp((g - 0.5) * 1.2 + 0.55, 0.0, 1.0);
	COLOR.rgb = vec3(g);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var bd := Node2D.new()
	bd.material = mat
	add_child(bd)

	# Стена и пол торгового центра
	_rect(bd, Vector2.ZERO, Vector2(1152, 648), Color("0b0914"))
	_rect(bd, Vector2.ZERO, Vector2(1152, 330), Color("1a1630"))
	_rect(bd, Vector2(0, 330), Vector2(1152, 318), Color("141026"))

	# Потолочные лампы
	for i in 8:
		_rect(bd, Vector2(30.0 + i * 144.0, 16), Vector2(84, 10), Color(1.0, 0.94, 0.7, 0.1))
		_rect(bd, Vector2(40.0 + i * 144.0, 8), Vector2(64, 8), Color("fff0b0"))

	# Витрины
	var shops: Array = [
		["ТЕХНОМИР", "5fd3c8"], ["МОДА-МАКС", "ff5fb0"], ["ЗООМИР", "8fe08f"],
		["КОМИКСЫ", "f0d020"], ["ФУДКОРТ", "ffb04a"],
	]
	var last_sign: Label = null
	for i in shops.size():
		var x: float = 24.0 + i * 224.0
		var neon := Color(String(shops[i][1]))
		_rect(bd, Vector2(x, 60), Vector2(200, 270), Color("0e0c1c"))
		_rect(bd, Vector2(x + 8, 96), Vector2(184, 190), neon.darkened(0.8))
		for j in 3:
			_rect(bd, Vector2(x + 20.0 + j * 56.0, 240), Vector2(40, 40), Color(neon.r, neon.g, neon.b, 0.3))
		last_sign = _label(bd, Vector2(x, 62), Vector2(200, 30), String(shops[i][0]), 20, true)
		last_sign.add_theme_color_override("font_color", neon)

	# Мигающая вывеска «ФУДКОРТ»
	var flicker := create_tween().set_loops()
	flicker.tween_property(last_sign, "modulate:a", 0.4, 0.12)
	flicker.tween_property(last_sign, "modulate:a", 1.0, 0.12)
	flicker.tween_interval(1.4)

	# Неон у основания стены
	_rect(bd, Vector2(0, 322), Vector2(1152, 3), Color("5fd3c8"))
	_rect(bd, Vector2(0, 326), Vector2(1152, 3), Color("ff5fb0"))

	# Разметка пола и блики
	for y in [345, 372, 408, 456, 520, 600]:
		_rect(bd, Vector2(0, y), Vector2(1152, 2), Color(1.0, 1.0, 1.0, 0.07))
	for i in 9:
		_rect(bd, Vector2(i * 128.0, 330), Vector2(2, 318), Color(1.0, 1.0, 1.0, 0.05))
	for i in 4:
		_rect(bd, Vector2(120.0 + i * 288.0, 360), Vector2(140, 10), Color(1.0, 0.94, 0.7, 0.08))

	# Затемнение, чтобы интерфейс читался
	_rect(bd, Vector2.ZERO, Vector2(1152, 648), Color(0.0, 0.0, 0.0, 0.35))


func _build_ui() -> void:
	# Фон: торговый центр
	_build_backdrop()

	# Имя врага и сам враг
	name_label = _label(self, Vector2(376, 14), Vector2(400, 30), "", 24, true)
	enemy = Node2D.new()
	enemy.position = Vector2(576, 130)
	add_child(enemy)

	# Облачко речи врага
	speech_box = Node2D.new()
	speech_box.position = Vector2(740, 50)
	add_child(speech_box)
	_rect(speech_box, Vector2(-10, 40), Vector2(12, 12), Color.WHITE)
	_rect(speech_box, Vector2.ZERO, Vector2(330, 110), Color.WHITE)
	speech_label = _label(speech_box, Vector2(12, 8), Vector2(306, 96), "", 18, false)
	speech_label.add_theme_color_override("font_color", Color.BLACK)
	speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_box.hide()

	# Шкала «Чилл»
	_rect(self, Vector2(426, 205), Vector2(CHILL_BAR_WIDTH, 14), Color("333333"))
	chill_fill = _rect(self, Vector2(426, 205), Vector2(1, 14), Color("5fd3c8"))
	chill_label = _label(self, Vector2(426, 222), Vector2(300, 24), "", 18, true)

	# Полоска HP врага (показывается после удара)
	enemy_hp_back = _rect(self, Vector2(426, 252), Vector2(ENEMY_BAR_WIDTH, 12), Color("b00020"))
	enemy_hp_fill = _rect(self, Vector2(426, 252), Vector2(ENEMY_BAR_WIDTH, 12), Color("40d040"))
	enemy_hp_back.hide()
	enemy_hp_fill.hide()

	# Текст боя
	message_label = _label(self, Vector2(392, 306), Vector2(368, 140), "", 22, false)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Меню ВАЙБ
	sub_menu = VBoxContainer.new()
	sub_menu.position = Vector2(392, 306)
	sub_menu.size = Vector2(368, 140)
	add_child(sub_menu)
	dial_btn = _button(sub_menu, "", 20, Vector2(0, 40))
	tape_btn = _button(sub_menu, "", 20, Vector2(0, 40))
	back_btn = _button(sub_menu, "← Назад", 20, Vector2(0, 40))
	sub_menu.hide()

	# Шкала атаки (тайминг)
	attack_ui = Node2D.new()
	attack_ui.position = Vector2(376, 340)
	add_child(attack_ui)
	_rect(attack_ui, Vector2.ZERO, Vector2(ATTACK_WIDTH + 8.0, 80), Color.WHITE)
	_rect(attack_ui, Vector2(4, 4), Vector2(ATTACK_WIDTH, 72), Color.BLACK)
	var mid: float = 4.0 + ATTACK_WIDTH / 2.0
	_rect(attack_ui, Vector2(mid - 150.0, 8), Vector2(300, 64), Color("2a3a2a"))
	_rect(attack_ui, Vector2(mid - 80.0, 8), Vector2(160, 64), Color("3f7a3f"))
	_rect(attack_ui, Vector2(mid - PERFECT_ZONE, 8), Vector2(PERFECT_ZONE * 2.0, 64), Color("f0d020"))
	attack_cursor = _rect(attack_ui, Vector2(4, 8), Vector2(CURSOR_W, 64), Color.WHITE)
	attack_ui.hide()

	# Рамка боя и кассета-душа
	battle_box = Node2D.new()
	battle_box.position = Vector2(376, 290)
	add_child(battle_box)
	_rect(battle_box, Vector2.ZERO, BOX_SIZE, Color.WHITE)
	_rect(battle_box, Vector2(4, 4), BOX_SIZE - Vector2(8, 8), Color.BLACK)
	soul = Soul.new()
	soul.position = SOUL_START
	battle_box.add_child(soul)
	_rect(soul, Vector2(-9, -6), Vector2(18, 12), Color("5fd3c8"))
	_rect(soul, Vector2(-6, -2), Vector2(4, 4), Color("101010"))
	_rect(soul, Vector2(2, -2), Vector2(4, 4), Color("101010"))
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(12, 8)
	shape.shape = rect_shape
	soul.add_child(shape)
	battle_box.hide()

	# Снаряды
	projectiles = Node2D.new()
	add_child(projectiles)

	# Шкала HP игрока
	hp_label = _label(self, Vector2(366, 470), Vector2(90, 24), "", 18, false)
	_rect(self, Vector2(456, 474), Vector2(HP_BAR_WIDTH, 18), Color("b00020"))
	hp_fill = _rect(self, Vector2(456, 474), Vector2(HP_BAR_WIDTH, 18), Color("f0d020"))

	# Главное меню
	main_menu = HBoxContainer.new()
	main_menu.position = Vector2(128, 530)
	main_menu.size = Vector2(896, 64)
	main_menu.add_theme_constant_override("separation", 24)
	add_child(main_menu)
	attack_btn = _button(main_menu, "АТАКА", 22, Vector2(0, 64))
	vibe_btn = _button(main_menu, "ВАЙБ", 22, Vector2(0, 64))
	item_btn = _button(main_menu, "ВЕЩЬ", 22, Vector2(0, 64))
	flee_btn = _button(main_menu, "СБЕЖАТЬ", 22, Vector2(0, 64))
	spare_btn = _button(main_menu, "ПОЩАДИТЬ", 22, Vector2(0, 64))
	spare_btn.hide()


func _process(delta: float) -> void:
	t += delta
	enemy.position.x = 576.0 + sin(t * 2.0) * 6.0  # покачивание врага

	# Бегущая полоска атаки
	if state == State.ATTACK:
		attack_x += ATTACK_SPEED * delta
		attack_cursor.position.x = 4.0 + attack_x
		if attack_x >= ATTACK_WIDTH - CURSOR_W:
			_resolve_attack(true)  # не успел нажать: промах
		return

	if state != State.DODGE:
		return

	dodge_left -= delta
	spawn_cd -= delta

	if invuln > 0.0:
		invuln -= delta
		soul.modulate.a = 0.35 if int(t * 20.0) % 2 == 0 else 1.0
	else:
		soul.modulate.a = 1.0

	if spawn_cd <= 0.0:
		spawn_cd = float(PATTERN_INTERVAL.get(current_pattern, SPAWN_INTERVAL))
		_spawn_for_pattern(current_pattern)

	if dodge_left <= 0.0:
		_end_dodge()


func _unhandled_input(event: InputEvent) -> void:
	if state != State.ATTACK:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.physical_keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			_resolve_attack(false)


# ---------- UI ----------

func _update_ui() -> void:
	hp_label.text = "HP %d/%d" % [hp, MAX_HP]
	hp_fill.size.x = HP_BAR_WIDTH * float(hp) / float(MAX_HP)
	chill_fill.size.x = maxf(1.0, CHILL_BAR_WIDTH * float(chill) / float(MAX_CHILL))
	chill_label.text = "ЧИЛЛ %d/%d" % [chill, MAX_CHILL]
	spare_btn.visible = chill >= MAX_CHILL
	var calm: bool = chill >= MAX_CHILL
	if calm != is_calm:
		is_calm = calm
		enemy_sprite.texture = tex_calm if calm else tex_normal


func _set_main_enabled(enabled: bool) -> void:
	for node in main_menu.get_children():
		(node as Button).disabled = not enabled


func _show_message(text: String) -> void:
	message_label.show()
	message_label.text = text
	message_label.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(message_label, "visible_ratio", 1.0, maxf(0.3, text.length() * 0.02))
	await tw.finished


func _start_menu() -> void:
	state = State.MENU
	_set_main_enabled(true)
	if spare_btn.visible:
		spare_btn.grab_focus()
	else:
		attack_btn.grab_focus()


# ---------- Ход игрока ----------

func _on_attack_pressed() -> void:
	if state != State.MENU:
		return
	state = State.ATTACK
	_set_main_enabled(false)
	message_label.hide()
	attack_x = 0.0
	attack_cursor.position.x = 4.0
	attack_cursor.color = Color.WHITE
	attack_ui.show()


func _resolve_attack(missed: bool) -> void:
	state = State.TEXT  # сразу, чтобы не сработало дважды
	var damage: int = 0
	var perfect: bool = false
	if not missed:
		var dist: float = absf(attack_x + CURSOR_W / 2.0 - ATTACK_WIDTH / 2.0)
		perfect = dist <= PERFECT_ZONE
		var factor: float = 1.0
		if not perfect:
			factor = clampf(1.0 - dist / (ATTACK_WIDTH / 2.0), 0.15, 1.0)
		damage = maxi(1, roundi(MAX_ATTACK_DAMAGE * factor))
		attack_cursor.color = Color("f0d020")

	await get_tree().create_timer(0.35).timeout
	attack_ui.hide()

	if damage <= 0:
		_end_player_turn("* Ты замахнулся, но промахнулся.")
		return

	enemy_hp = maxi(0, enemy_hp - damage)
	chill = maxi(0, chill - 10)
	last_event = "hurt"
	_update_ui()
	await _hit_effect(damage)

	if enemy_hp <= 0:
		_kill_enemy()
		return

	var text: String = "* Удар попал в цель. Урон: %d. Чилл -10." % damage
	if perfect:
		text = "* ТОЧНОЕ ПОПАДАНИЕ! Урон: %d. Чилл -10." % damage
	_end_player_turn(text)


func _hit_effect(damage: int) -> void:
	# Число урона над врагом
	var dmg := _label(self, Vector2(536, 60), Vector2(80, 40), "-%d" % damage, 32, true)
	dmg.add_theme_color_override("font_color", Color("ff4040"))
	var tw_num := create_tween()
	tw_num.set_parallel(true)
	tw_num.tween_property(dmg, "position:y", 20.0, 0.8)
	tw_num.tween_property(dmg, "modulate:a", 0.0, 0.8)
	tw_num.chain().tween_callback(dmg.queue_free)

	# Полоска HP врага
	enemy_hp_back.show()
	enemy_hp_fill.show()
	var tw_hp := create_tween()
	tw_hp.tween_property(
		enemy_hp_fill, "size:x", ENEMY_BAR_WIDTH * float(enemy_hp) / float(enemy_max_hp), 0.5
	)

	# Тряска и покраснение врага
	enemy_sprite.modulate = Color(1.0, 0.5, 0.5)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(enemy_sprite, "position:x", 8.0 if i % 2 == 0 else -8.0, 0.05)
	tw.tween_property(enemy_sprite, "position:x", 0.0, 0.05)
	await tw.finished
	enemy_sprite.modulate = Color.WHITE
	await get_tree().create_timer(0.5).timeout


func _kill_enemy() -> void:
	state = State.END
	Game.set_killed(Game.current_enemy)
	var tw := create_tween()
	tw.tween_property(enemy_sprite, "modulate:a", 0.0, 1.0)
	await tw.finished
	var kill_text: String = data.get("kill_text", "* Враг рассыпался на пиксели белого шума.")
	await _show_message(kill_text)
	await get_tree().create_timer(1.5).timeout
	_go_to_world()


func _on_vibe_pressed() -> void:
	if state != State.MENU:
		return
	state = State.SUBMENU
	_set_main_enabled(false)
	message_label.hide()
	sub_menu.show()
	dial_btn.grab_focus()


func _on_back_pressed() -> void:
	if state != State.SUBMENU:
		return
	sub_menu.hide()
	message_label.show()
	_start_menu()


func _on_dial_pressed() -> void:
	_vibe_action(data["vibe1"])


func _on_tape_pressed() -> void:
	_vibe_action(data["vibe2"])


func _vibe_action(vibe: Dictionary) -> void:
	if state != State.SUBMENU:
		return
	chill = mini(MAX_CHILL, chill + int(vibe["chill"]))
	_update_ui()
	var text: String = vibe["text"]
	if chill >= MAX_CHILL:
		text += "\n" + String(data["calm_text"])
	_end_player_turn(text)


func _on_item_pressed() -> void:
	if state != State.MENU:
		return
	if items_left <= 0:
		message_label.text = "* Карманы пусты."
		message_label.visible_ratio = 1.0
		return
	items_left -= 1
	hp = mini(MAX_HP, hp + 10)
	_update_ui()
	_end_player_turn("* Ты выпил энергетик «Полночь». HP +10.")


func _on_flee_pressed() -> void:
	if state != State.MENU:
		return
	state = State.END
	_set_main_enabled(false)
	await _show_message(data["flee_text"])
	await get_tree().create_timer(0.8).timeout
	_go_to_world()


func _on_spare_pressed() -> void:
	if state != State.MENU:
		return
	state = State.END
	_set_main_enabled(false)
	Game.set_spared(Game.current_enemy)
	await _show_message(data["spare_text"])
	await get_tree().create_timer(1.2).timeout
	_go_to_world()


func _end_player_turn(text: String) -> void:
	state = State.TEXT
	_set_main_enabled(false)
	sub_menu.hide()
	await _show_message(text)
	await get_tree().create_timer(0.9).timeout
	_start_dodge()


# ---------- Ход врага: уворот ----------

func _start_dodge() -> void:
	message_label.hide()
	enemy_hp_back.hide()
	enemy_hp_fill.hide()
	_choose_pattern()
	var line: String = _pick_speech()
	last_event = ""
	if line != "":
		await _enemy_say(line)
	battle_box.show()
	soul.position = SOUL_START
	soul.active = true
	dodge_left = DODGE_TIME
	spawn_cd = 0.3
	invuln = 0.0
	state = State.DODGE


func _end_dodge() -> void:
	state = State.TEXT  # сразу, чтобы _process не вызвал конец повторно
	soul.active = false
	soul.modulate.a = 1.0
	_clear_projectiles()
	battle_box.hide()
	if hp <= 0:
		return
	var flavor: Array = data["flavor"]
	var line: String = flavor.pick_random()
	if chill >= MAX_CHILL:
		line = data["calm_flavor"]
	await _show_message(line)
	_start_menu()


# ---------- Атаки Альтушки и её реплики ----------

func _choose_pattern() -> void:
	var list: Array = data.get("patterns", [])
	if list.is_empty():
		current_pattern = ""
		return
	if turn_count < list.size():
		current_pattern = String(list[turn_count])
	else:
		current_pattern = String(list.pick_random())
	if enemy_hp <= enemy_max_hp * 0.5 and randf() < 0.5:
		current_pattern = "combo"
	turn_count += 1


func _pick_speech() -> String:
	var speech: Dictionary = data.get("speech", {})
	if speech.is_empty():
		return ""
	var pool: Array = []
	if chill >= MAX_CHILL:
		pool = speech.get("calm", [])
	elif last_event == "hurt" and randf() < 0.6:
		pool = speech.get("hurt", [])
	elif enemy_hp <= enemy_max_hp * 0.5 and not said_phase2:
		said_phase2 = true
		pool = speech.get("phase2", [])
	else:
		pool = speech.get(current_pattern, [])
	if pool.is_empty():
		return ""
	return String(pool.pick_random())


func _enemy_say(text: String) -> void:
	speech_label.text = text
	speech_label.visible_ratio = 0.0
	speech_box.show()
	var tw := create_tween()
	tw.tween_property(speech_label, "visible_ratio", 1.0, maxf(0.3, text.length() * 0.035))
	await tw.finished
	await get_tree().create_timer(1.0).timeout
	speech_box.hide()


func _make_proj(kind: String, proj_size: Vector2, pos: Vector2, vel: Vector2) -> Projectile:
	var origin: Vector2 = battle_box.global_position
	var life := Rect2(origin - Vector2(80, 80), BOX_SIZE + Vector2(160, 160))
	var proj := Projectile.new()
	projectiles.add_child(proj)
	proj.setup(kind, proj_size, vel, life)
	proj.global_position = pos
	proj.hit.connect(_on_soul_hit)
	return proj


func _spawn_for_pattern(p: String) -> void:
	match p:
		"boba":
			_spawn_boba()
		"trays":
			_spawn_tray()
		"pager":
			_spawn_pager()
		"flash":
			_spawn_flash()
		"combo":
			match randi() % 3:
				0:
					_spawn_boba()
				1:
					_spawn_pager()
				_:
					_spawn_flash()
		_:
			_spawn_projectile()


func _spawn_boba() -> void:
	var o: Vector2 = battle_box.global_position
	var x: float = randf_range(14.0, BOX_SIZE.x - 14.0)
	var vel := Vector2(randf_range(-25.0, 25.0), randf_range(170.0, 230.0))
	_make_proj("pearl", Vector2(14, 14), o + Vector2(x, -20.0), vel)


func _spawn_tray() -> void:
	var o: Vector2 = battle_box.global_position
	var gap_w: float = 110.0
	var gap_x: float = randf_range(gap_w / 2.0 + 20.0, BOX_SIZE.x - gap_w / 2.0 - 20.0)
	var left_w: float = gap_x - gap_w / 2.0
	var right_w: float = BOX_SIZE.x - (gap_x + gap_w / 2.0)
	var vel := Vector2(0.0, 150.0)
	_make_proj("tray", Vector2(left_w, 16), o + Vector2(left_w / 2.0, -20.0), vel)
	_make_proj("tray", Vector2(right_w, 16), o + Vector2(BOX_SIZE.x - right_w / 2.0, -20.0), vel)


func _spawn_pager() -> void:
	var o: Vector2 = battle_box.global_position
	var from_left: bool = randi() % 2 == 0
	var x: float = -25.0 if from_left else BOX_SIZE.x + 25.0
	var pos: Vector2 = o + Vector2(x, randf_range(20.0, BOX_SIZE.y - 20.0))
	var vel := Vector2(110.0 if from_left else -110.0, 0.0)
	var p: Projectile = _make_proj("pager", Vector2(20, 12), pos, vel)
	p.make_homing(soul, 140.0, 1.5)


func _spawn_flash() -> void:
	var o: Vector2 = battle_box.global_position
	beam_vertical = not beam_vertical
	var p: Projectile
	if beam_vertical:
		var x: float = clampf(soul.global_position.x, o.x + 24.0, o.x + BOX_SIZE.x - 24.0)
		p = _make_proj("beam", Vector2(34.0, BOX_SIZE.y - 8.0), Vector2(x, o.y + BOX_SIZE.y / 2.0), Vector2.ZERO)
	else:
		var y: float = clampf(soul.global_position.y, o.y + 24.0, o.y + BOX_SIZE.y - 24.0)
		p = _make_proj("beam", Vector2(BOX_SIZE.x - 8.0, 30.0), Vector2(o.x + BOX_SIZE.x / 2.0, y), Vector2.ZERO)
	p.make_beam(0.7, 0.25)


# Запасная атака для врагов без своих паттернов
func _spawn_projectile() -> void:
	var bullets: Array = data["bullets"]
	var kind: String = bullets.pick_random()
	var origin: Vector2 = battle_box.global_position
	var pos: Vector2
	var vel: Vector2
	var proj_size: Vector2

	match kind:
		"cola":
			proj_size = Vector2(12, 22)
			pos = origin + Vector2(randf_range(12.0, BOX_SIZE.x - 12.0), -30.0)
			vel = Vector2(randf_range(-30.0, 30.0), randf_range(190.0, 260.0))
		"fries":
			proj_size = Vector2(14, 20)
			var y: float = randf_range(0.0, 70.0)
			var dx: float = randf_range(150.0, 210.0)
			var dy: float = randf_range(60.0, 110.0)
			if randi() % 2 == 0:
				pos = origin + Vector2(-30.0, y)
				vel = Vector2(dx, dy)
			else:
				pos = origin + Vector2(BOX_SIZE.x + 30.0, y)
				vel = Vector2(-dx, dy)
		_:
			proj_size = Vector2(randf_range(10.0, 26.0), randf_range(10.0, 26.0))
			var speed: float = randf_range(140.0, 220.0)
			match randi() % 4:
				0:
					pos = origin + Vector2(-30.0, randf_range(10.0, BOX_SIZE.y - 10.0))
					vel = Vector2(speed, 0.0)
				1:
					pos = origin + Vector2(BOX_SIZE.x + 30.0, randf_range(10.0, BOX_SIZE.y - 10.0))
					vel = Vector2(-speed, 0.0)
				2:
					pos = origin + Vector2(randf_range(10.0, BOX_SIZE.x - 10.0), -30.0)
					vel = Vector2(0.0, speed)
				_:
					pos = origin + Vector2(randf_range(10.0, BOX_SIZE.x - 10.0), BOX_SIZE.y + 30.0)
					vel = Vector2(0.0, -speed)

	_make_proj(kind, proj_size, pos, vel)


func _clear_projectiles() -> void:
	for p in projectiles.get_children():
		p.queue_free()


func _on_soul_hit() -> void:
	if state != State.DODGE or invuln > 0.0:
		return
	hp = maxi(0, hp - HIT_DAMAGE)
	invuln = INVULN_TIME
	_update_ui()
	if hp <= 0:
		_game_over()


func _game_over() -> void:
	state = State.END
	soul.active = false
	_clear_projectiles()
	battle_box.hide()
	await _show_message("* Ты отключился... Но город ночью не спит. Попробуй ещё раз.")
	await get_tree().create_timer(2.0).timeout
	_go_to_world()


func _go_to_world() -> void:
	get_tree().change_scene_to_file("res://world.tscn")
