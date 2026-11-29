extends Node2D

const MALL_SIZE := Vector2(2400, 1600)
const STREET_SIZE := Vector2(2000, 1200)
const CAMERA_ZOOM: float = 1.25
const MALL_SPAWN := Vector2(1200, 470)
const ALT_GIRL_POS := Vector2(2000, 1290)
const STREET_FROM_MALL := Vector2(150, 600)
const MALL_FROM_STREET := Vector2(150, 800)

# Шейдер: всё в сером, кроме игрока
const GRAY_SHADER_CODE: String = """
shader_type canvas_item;
void fragment() {
	float g = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	g = clamp((g - 0.5) * 1.2 + 0.55, 0.0, 1.0);
	COLOR.rgb = vec3(g);
}
"""

const MALL_NPCS: Array = [
	{
		"name": "Охранник", "pos": Vector2(880, 740), "color": "3a5aa0",
		"lines": [
			"Охранник: Стоять. Шутка. Просто у меня обход через четыре часа, хочется постоять с кем-то.",
			"Охранник: ТЦ после закрытия — совсем другой ТЦ. Тихо. Ну... почти.",
			"Охранник: Выход я закрыл. Пока Альтушка буянит на фудкорте, никого не выпускаю.",
			"Охранник: Услышишь звон цепей со стороны фудкорта — это не призрак. Это она. Хуже.",
		],
		"lines_done": [
			"Охранник: Слышал, ты с Альтушкой разобрался. Респект. Выход открыт, подыши воздухом.",
			"Охранник: Только в переулке за ТЦ не бери трубку у таксофона. Серьёзно.",
		],
	},
	{
		"name": "Продавец", "pos": Vector2(330, 330), "color": "2f8fa0",
		"lines": [
			"Продавец: Добро пожаловать в ТЕХНОМИР! Закрыто, но я тут сплю, так что спрашивай.",
			"Продавец: Вот смартфон: восемь ядер, пять камер, ноль смысла. Берёшь?",
			"Продавец: Не берёшь? Правильно. Зато у меня кассеты с лоу-фаем завалялись. Не продаю, они мои.",
		],
	},
	{
		"name": "Тётя Люда", "pos": Vector2(1500, 680), "color": "c0a030",
		"lines": [
			"Тётя Люда: Куда по мокрому! Я только помыла!",
			"Тётя Люда: Хотя ладно. Ты в таком худи, что им весь пол вытрешь. Проходи.",
			"Тётя Люда: Увидишь на фудкорте сломанный поднос — это её. Она их об стену, как гитары.",
		],
	},
	{
		"name": "Пацан", "pos": Vector2(200, 1370), "color": "a05a3a",
		"lines": [
			"Пацан: Тсс! Не толкай, у меня рекорд на «Космических енотах»!",
			"Пацан: ...Проиграл. Ты виноват. С тебя жетон.",
			"Пацан: Нет жетона? Тогда слушай: в переулке за ТЦ орёт таксофон. Говорят, он сам звонит. Я не проверял.",
		],
	},
	{
		"name": "Продавщица", "pos": Vector2(2010, 1395), "color": "8a4aff",
		"lines": [
			"Продавщица: Ты с Альтушкой знаком?",
			"Продавщица: Передай, пусть вернёт семнадцать стаканов. И шарики, они не бесплатные.",
			"Продавщица: Хотя нет, не передавай. Она сегодня на взводе.",
		],
		"lines_done": [
			"Продавщица: Она вернула стаканы?! Ты волшебник. Или просто страшный.",
			"Продавщица: Бабл-ти за счёт заведения. Ну... в следующий раз.",
		],
	},
]

const STREET_NPCS: Array = [
	{
		"name": "Курьер", "pos": Vector2(700, 560), "color": "d06020",
		"lines": [
			"Курьер: Заказ на фудкорт, а там... Альтушка. Я лучше постою здесь, на воздухе.",
			"Курьер: Знаешь, что самое страшное в ночной доставке? Не тёмные дворы. Клиенты.",
			"Курьер: Если захочешь послушать таксофон, он вон там. Я сам к нему не подхожу.",
		],
	},
	{
		"name": "Бабушка", "pos": Vector2(1050, 620), "color": "8a6a9a",
		"lines": [
			"Бабушка: Семечки будешь? Нет? Ну и иди, не мешай смотреть на машины.",
			"Бабушка: Раньше тут был рынок. Теперь вот ТЦ. Зато лавочка осталась.",
			"Бабушка: А таксофон по ночам звонит сам себе. Я уже привыкла.",
		],
	},
	{
		"name": "Таксофон", "kind": "phone", "pos": Vector2(1650, 640), "color": "3a5aa0",
		"lines": [
			"* Таксофон тихо шипит. Трубка тёплая, будто кто-то только что её положил.",
			"* Из динамика пробивается далёкий лоу-фай бит.",
			"* На экране мигает: «ПОЗВОНИ МНЕ». Ты не решаешься. Пока.",
		],
	},
]

@onready var player: Player = $Player
@onready var dialog_frame: ColorRect = $DialogLayer/DialogBorder
@onready var dialog_text: Label = $DialogLayer/DialogBorder/DialogBox/DialogText

var world_size: Vector2 = MALL_SIZE
var transitioning: bool = false
var enemies: Array[EnemyNPC] = []
var talkers: Array[MallNpc] = []
var active_enemy: EnemyNPC = null
var lines: Array = []
var line_index: int = 0
var dialog_open: bool = false
var typing_tween: Tween
var shapes: Array = []


func _ready() -> void:
	world_size = MALL_SIZE if Game.zone == "mall" else STREET_SIZE
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.add_theme_font_size_override("font_size", 24)
	dialog_frame.hide()

	# Убираем всё старое из сцены, кроме игрока, врага и окна диалога
	for child in get_children():
		if child != player and child != $DialogLayer and not (child is EnemyNPC):
			child.queue_free()

	if Game.zone == "mall":
		_build_mall()
	else:
		_build_street()
	_spawn_talkers()

	for child in get_children():
		if child is EnemyNPC:
			var npc := child as EnemyNPC
			if Game.zone != "mall" or Game.is_killed(npc.enemy_id):
				npc.queue_free()
			else:
				if npc.enemy_id == "alt_girl":
					npc.position = ALT_GIRL_POS
				enemies.append(npc)

	var spawn: Vector2 = MALL_SPAWN if Game.zone == "mall" else STREET_FROM_MALL
	player.position = Game.player_pos if Game.has_pos else spawn
	_setup_camera()

	for e in enemies:
		move_child(e, -1)
	for t in talkers:
		move_child(t, -1)
	move_child(player, -1)

	_apply_grayscale()
	queue_redraw()


func _apply_grayscale() -> void:
	var shader := Shader.new()
	shader.code = GRAY_SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	material = mat  # сам мир: пол, стены, мебель
	player.use_parent_material = false  # игрок остаётся цветным
	for child in get_children():
		if child == player or child is CanvasLayer:
			continue
		_inherit_material(child)


func _inherit_material(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).use_parent_material = true
	for c in node.get_children():
		_inherit_material(c)


func _setup_camera() -> void:
	var cam: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		cam = Camera2D.new()
		player.add_child(cam)
	cam.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(world_size.x)
	cam.limit_bottom = int(world_size.y)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.make_current()
	cam.reset_smoothing()


func _spawn_talkers() -> void:
	var defs: Array = MALL_NPCS if Game.zone == "mall" else STREET_NPCS
	for def in defs:
		var npc := MallNpc.new()
		npc.npc_name = String(def["name"])
		npc.kind = String(def.get("kind", "human"))
		npc.body_color = Color(String(def["color"]))
		var key: String = "lines"
		if Game.alt_girl_done() and def.has("lines_done"):
			key = "lines_done"
		npc.lines = def[key]
		npc.position = def["pos"]
		add_child(npc)
		talkers.append(npc)


# ---------- Переходы между зонами ----------

func _make_trigger(r: Rect2, target: String) -> void:
	var a := Area2D.new()
	a.position = r.position + r.size / 2.0
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	a.add_child(cs)
	add_child(a)
	a.body_entered.connect(_on_trigger_entered.bind(target))


func _on_trigger_entered(b: Node2D, target: String) -> void:
	if not (b is Player) or transitioning:
		return
	transitioning = true
	if target == "street":
		_go_zone("street", STREET_FROM_MALL)
	else:
		_go_zone("mall", MALL_FROM_STREET)


func _go_zone(zone_name: String, pos: Vector2) -> void:
	Game.zone = zone_name
	Game.player_pos = pos
	Game.has_pos = true
	get_tree().call_deferred("change_scene_to_file", "res://world.tscn")


# ---------- Строительство ----------

func _solid(r: Rect2, color: Color) -> void:
	shapes.append([r, color])
	var body := StaticBody2D.new()
	body.position = r.position + r.size / 2.0
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	cs.shape = rs
	body.add_child(cs)
	add_child(body)


func _deco(r: Rect2, color: Color) -> void:
	shapes.append([r, color])


func _sign(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)


func _build_mall() -> void:
	var wall := Color("141224")
	_solid(Rect2(0, 0, world_size.x, 60), wall)
	_solid(Rect2(0, world_size.y - 60, world_size.x, 60), wall)
	_solid(Rect2(world_size.x - 60, 0, 60, world_size.y), wall)

	# Левая стена с проёмом выхода (700..900)
	_solid(Rect2(0, 0, 60, 700), wall)
	_solid(Rect2(0, 900, 60, world_size.y - 900.0), wall)
	if Game.alt_girl_done():
		_deco(Rect2(0, 700, 60, 200), Color("3a6a4a"))
		_sign("← ВЫХОД", Vector2(66, 790), 18, Color("5fff8f"))
		_make_trigger(Rect2(0, 700, 50, 200), "street")
	else:
		_solid(Rect2(0, 700, 60, 200), Color("5a1a1a"))
		_sign("ЗАКРЫТО", Vector2(66, 770), 18, Color("ff5f5f"))
		_sign("пока Альтушка на фудкорте", Vector2(66, 796), 14, Color("c08080"))

	var shops: Array = [
		["ТЕХНОМИР", "5fd3c8"], ["МОДА-МАКС", "ff5fb0"], ["ЗООМИР", "8fe08f"],
		["КОМИКСЫ", "f0d020"], ["ОБУВЬ 24", "a08fff"],
	]
	for i in shops.size():
		var x: float = 90.0 + i * 450.0
		var neon := Color(String(shops[i][1]))
		_solid(Rect2(x, 60, 420, 200), Color("1c1a30"))
		_deco(Rect2(x + 20, 100, 380, 110), neon.darkened(0.75))
		for j in 4:
			_deco(Rect2(x + 40.0 + j * 90.0, 160, 50, 40), neon.darkened(0.35))
		_deco(Rect2(x + 170, 215, 80, 45), Color("0e0c1c"))
		_sign(String(shops[i][0]), Vector2(x + 20, 64), 28, neon)

	_solid(Rect2(1090, 720, 220, 220), Color("3a3f5a"))
	_deco(Rect2(1110, 740, 180, 180), Color("2f7fb0"))
	_deco(Rect2(1170, 800, 60, 60), Color("bfe8ff"))
	_sign("не бросать монеты", Vector2(1100, 1000), 16, Color("8f9fc0"))

	_solid(Rect2(1140, 670, 120, 30), Color("7a5a3a"))
	_solid(Rect2(1140, 960, 120, 30), Color("7a5a3a"))
	_solid(Rect2(1030, 770, 30, 120), Color("7a5a3a"))
	_solid(Rect2(1340, 770, 30, 120), Color("7a5a3a"))

	for p in [Vector2(560, 480), Vector2(1760, 480), Vector2(560, 960), Vector2(1760, 960)]:
		var pos: Vector2 = p
		_solid(Rect2(pos.x, pos.y, 80, 80), Color("3a3a52"))
		_deco(Rect2(pos.x + 8, pos.y + 8, 64, 64), Color("4a4a66"))

	_solid(Rect2(620, 700, 200, 70), Color("4a4a6a"))
	_deco(Rect2(630, 708, 180, 20), Color("8f8fb0"))
	_sign("ИНФО", Vector2(690, 736), 20, Color("e0e0ff"))

	_solid(Rect2(2140, 420, 170, 360), Color("55556a"))
	for i in 9:
		_deco(Rect2(2150, 430 + i * 38.0, 150, 10), Color("3a3a4a"))
	_sign("ЭСКАЛАТОР — НЕ РАБОТАЕТ", Vector2(2060, 790), 16, Color("c0a030"))

	for p in [Vector2(140, 400), Vector2(1000, 400), Vector2(1400, 400), Vector2(2220, 900), Vector2(140, 1000)]:
		var pos2: Vector2 = p
		_deco(Rect2(pos2.x - 8, pos2.y - 24, 52, 30), Color("3fa05a"))
		_solid(Rect2(pos2.x, pos2.y, 36, 36), Color("6a3a2a"))

	_sign("ФУДКОРТ", Vector2(1780, 1010), 44, Color("ffb04a"))
	var kiosks: Array = [
		["БУРГЕР-НОЧЬ", "c0502f"], ["ПИЦЦА 24", "d09020"],
		["БАБЛ-ТИ", "a86aff"], ["КАРТОШКА ФРИ", "f0c040"],
	]
	for i in kiosks.size():
		var kx: float = 1520.0 + i * 200.0
		var kc := Color(String(kiosks[i][1]))
		_solid(Rect2(kx, 1420, 180, 120), kc.darkened(0.55))
		_deco(Rect2(kx, 1420, 180, 22), kc)
		_sign(String(kiosks[i][0]), Vector2(kx + 10, 1470), 20, kc.lightened(0.4))

	var tables: Array = [
		Vector2(1580, 1110), Vector2(1800, 1110), Vector2(2020, 1110), Vector2(2220, 1110),
		Vector2(1580, 1270), Vector2(1800, 1270), Vector2(2220, 1270),
	]
	for p in tables:
		var tp: Vector2 = p
		_deco(Rect2(tp.x + 8, tp.y - 20, 28, 16), Color("5a4a3a"))
		_deco(Rect2(tp.x + 64, tp.y - 20, 28, 16), Color("5a4a3a"))
		_deco(Rect2(tp.x + 8, tp.y + 64, 28, 16), Color("5a4a3a"))
		_deco(Rect2(tp.x + 64, tp.y + 64, 28, 16), Color("5a4a3a"))
		_solid(Rect2(tp.x, tp.y, 100, 60), Color("8a6a4a"))
		_deco(Rect2(tp.x + 4, tp.y + 4, 92, 10), Color("a8845c"))

	_sign("АРКАДА", Vector2(200, 1115), 44, Color("ff5fb0"))
	var screens: Array = ["5fd3c8", "ff5fb0", "f0d020", "8fe08f", "a08fff", "ff8a4a", "5fd3c8"]
	for i in screens.size():
		var ax: float = 90.0 + i * 80.0
		_solid(Rect2(ax, 1440, 56, 100), Color("2a2a4a"))
		_deco(Rect2(ax + 8, 1450, 40, 30), Color(String(screens[i])))
		_deco(Rect2(ax + 8, 1490, 40, 8), Color("55557a"))
	_solid(Rect2(340, 1260, 180, 140), Color("3a1a4a"))
	var dance: Array = ["ff5fb0", "5fd3c8", "f0d020", "8fe08f", "a08fff", "ff8a4a", "5fd3c8", "ff5fb0", "f0d020"]
	for k in 9:
		_deco(
			Rect2(350 + (k % 3) * 56.0, 1270 + floori(k / 3.0) * 40.0, 50, 34),
			Color(String(dance[k])).darkened(0.2)
		)


func _build_street() -> void:
	var wall := Color("141224")
	_solid(Rect2(0, 0, world_size.x, 60), wall)
	_solid(Rect2(0, world_size.y - 60, world_size.x, 60), wall)
	_solid(Rect2(world_size.x - 60, 0, 60, world_size.y), wall)

	# Левая стена с дверью обратно в ТЦ (500..700)
	_solid(Rect2(0, 0, 60, 500), wall)
	_solid(Rect2(0, 700, 60, world_size.y - 700.0), wall)
	_deco(Rect2(0, 500, 60, 200), Color("3a6a4a"))
	_sign("← В ТЦ", Vector2(70, 580), 18, Color("5fff8f"))
	_make_trigger(Rect2(0, 500, 50, 200), "mall")

	# Задняя стена ТЦ
	_solid(Rect2(60, 60, 1880, 220), Color("3a2a2e"))
	for i in 12:
		var lit: bool = i % 3 == 0
		_deco(Rect2(120.0 + i * 150.0, 110, 70, 60), Color("f0d878") if lit else Color("2a3a5a"))
	_deco(Rect2(900, 200, 120, 80), Color("55556a"))
	_sign("СЛУЖЕБНЫЙ ВХОД", Vector2(870, 176), 16, Color("c0c0d0"))
	_sign("ТЦ «ГАЛАКТИКА»", Vector2(780, 62), 36, Color("ff5fb0"))
	_sign("STATIC NOISE", Vector2(1300, 215), 30, Color("e0e0e0"))

	# Мусорки
	_solid(Rect2(300, 330, 140, 80), Color("2f5a3f"))
	_deco(Rect2(300, 330, 140, 16), Color("3f7a4f"))
	_solid(Rect2(1450, 330, 140, 80), Color("2f5a3f"))
	_deco(Rect2(1450, 330, 140, 16), Color("3f7a4f"))

	# Ящики
	_solid(Rect2(1250, 560, 60, 60), Color("7a5a3a"))
	_solid(Rect2(1310, 590, 60, 60), Color("6a4a2a"))

	# Фонари
	for lx in [420.0, 1200.0, 1700.0]:
		var x: float = lx
		_deco(Rect2(x - 110, 380, 220, 220), Color(1.0, 0.92, 0.55, 0.09))
		_deco(Rect2(x - 4, 400, 8, 130), Color("55556a"))
		_deco(Rect2(x - 12, 392, 24, 10), Color("fff0b0"))
		_solid(Rect2(x - 8, 520, 16, 16), Color("55556a"))

	# Припаркованная машина
	_solid(Rect2(900, 820, 260, 110), Color("4a4a5a"))
	_deco(Rect2(940, 830, 80, 40), Color("2a3a5a"))
	_deco(Rect2(1040, 830, 80, 40), Color("2a3a5a"))
	_deco(Rect2(1150, 850, 12, 14), Color("fff0b0"))

	# Забор справа
	_solid(Rect2(1850, 280, 90, 860), Color("2a2a36"))
	for i in 11:
		_deco(Rect2(1856.0 + i * 8.0, 290, 3, 840), Color("5a5a68"))
	_sign("ДАЛЬШЕ — ПОКА НЕЛЬЗЯ", Vector2(1560, 1100), 18, Color("c0a030"))


func _draw() -> void:
	if Game.zone == "street":
		draw_rect(Rect2(Vector2.ZERO, world_size), Color("1e1e28"))
		draw_rect(Rect2(60, 280, 1790, 620), Color("23232f"))
		for i in 30:
			draw_rect(Rect2(60.0 + i * 60.0, 280, 2, 620), Color(1.0, 1.0, 1.0, 0.04))
		draw_rect(Rect2(60, 900, 1790, 240), Color("17171f"))
		for i in 14:
			draw_rect(Rect2(100.0 + i * 130.0, 1015, 70, 8), Color("9a9aa8"))
		draw_rect(Rect2(480, 700, 140, 36), Color("2a3a5a"))
		draw_rect(Rect2(1320, 780, 100, 30), Color("2a3a5a"))
		for s in shapes:
			var sr: Rect2 = s[0]
			var sc: Color = s[1]
			draw_rect(sr, sc)
		return

	draw_rect(Rect2(Vector2.ZERO, world_size), Color("26233b"))
	var tile: float = 100.0
	for cy in int(world_size.y / tile):
		for cx in int(world_size.x / tile):
			if (cx + cy) % 2 == 0:
				draw_rect(Rect2(cx * tile, cy * tile, tile, tile), Color("2b2845"))

	draw_rect(Rect2(960, 590, 480, 480), Color("33264a"))
	draw_rect(Rect2(980, 610, 440, 440), Color("2c2142"))

	draw_rect(Rect2(1500, 1000, 840, 540), Color("3a2a2e"))
	for cy in 6:
		for cx in 9:
			if (cx + cy) % 2 == 0:
				draw_rect(Rect2(1500 + cx * 100.0, 1000 + cy * 100.0, 100, 100), Color("43323a"))

	draw_rect(Rect2(60, 1100, 640, 440), Color("1c1230"))
	for cy in 6:
		for cx in 8:
			if (cx + cy) % 2 == 0:
				draw_rect(Rect2(60 + cx * 80.0, 1100 + cy * 80.0, 80, 80), Color("231838"))

	for s in shapes:
		var r: Rect2 = s[0]
		var c: Color = s[1]
		draw_rect(r, c)


# ---------- Ввод и диалоги ----------

func _unhandled_input(event: InputEvent) -> void:
	if not Game.is_confirm(event):
		return
	var vp: Viewport = get_viewport()
	if dialog_open:
		_advance_dialog()
	else:
		var enemy_target: EnemyNPC = _find_near_enemy()
		if enemy_target != null:
			_start_dialog(enemy_target)
		else:
			var talker: MallNpc = _find_near_talker()
			if talker == null:
				return
			_start_talk(talker)
	vp.set_input_as_handled()


func _find_near_enemy() -> EnemyNPC:
	for e in enemies:
		if e.player_near and not e.busy:
			return e
	return null


func _find_near_talker() -> MallNpc:
	for t in talkers:
		if t.player_near and not t.busy:
			return t
	return null


func _set_busy(value: bool) -> void:
	for e in enemies:
		e.set_busy(value)
	for t in talkers:
		t.set_busy(value)


func _start_dialog(target: EnemyNPC) -> void:
	active_enemy = target
	var key: String = "dialog_spared" if Game.is_spared(target.enemy_id) else "dialog"
	_open_lines(Game.enemy_data(target.enemy_id)[key])


func _start_talk(talker: MallNpc) -> void:
	active_enemy = null
	_open_lines(talker.lines)


func _open_lines(new_lines: Array) -> void:
	dialog_open = true
	player.can_move = false
	_set_busy(true)
	lines = new_lines
	line_index = 0
	dialog_frame.show()
	_show_line()


func _show_line() -> void:
	var text: String = lines[line_index]
	dialog_text.text = text
	dialog_text.visible_ratio = 0.0
	if typing_tween:
		typing_tween.kill()
	typing_tween = create_tween()
	typing_tween.tween_property(dialog_text, "visible_ratio", 1.0, text.length() * 0.03)


func _advance_dialog() -> void:
	if typing_tween and typing_tween.is_running():
		typing_tween.kill()
		dialog_text.visible_ratio = 1.0
		return
	line_index += 1
	if line_index >= lines.size():
		_close_dialog()
	else:
		_show_line()


func _close_dialog() -> void:
	dialog_open = false
	dialog_frame.hide()
	if active_enemy == null or Game.is_spared(active_enemy.enemy_id):
		player.can_move = true
		_set_busy(false)
	else:
		Game.current_enemy = active_enemy.enemy_id
		Game.player_pos = player.global_position
		Game.has_pos = true
		get_tree().change_scene_to_file("res://battle.tscn")
