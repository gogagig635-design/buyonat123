class_name Player
extends CharacterBody2D

const SPEED: float = 180.0
const SPRITE_SCALE: float = 3.0

# Пиксель-арт 16x25. Буквы описаны в _palette()
const ROWS: Array = [
	"...HHHHhHHHHH...",
	"..HHHHHHHhHHHHH.",
	".HHHHhHHHHHHHHH.",
	".HHHHHHHhHHHHHH.",
	".HHHHSSHHSSHHHH.",
	".HGGGGGSSGGGGGH.",
	".HGLELGSSGLELGH.",
	".HGGGGGSSGGGGGH.",
	".HHSSSSMMSSSSHH.",
	"..HHSSSSSSSSHH..",
	"..HHhBSSSSBhHH..",
	"..BBBBBBBBBBBB..",
	".BBBBBBbBBbBBBB.",
	"BBBBBBBBBBBBBBBB",
	"BBBBBBBBBBBBBBBB",
	"BBBBBbbbbbbBBBBB",
	"BBBBBBBBBBBBBBBB",
	"SSBBBBBBBBBBBBSS",
	"..bbbbbbbbbbbb..",
	"..JJJJJJJJJJJJ..",
	"..JJJJJjjJJJJJ..",
	"..JJJJJ..JJJJJ..",
	"..JJJJJ..JJJJJ..",
	"..WWWWW..WWWWW..",
	"..wwwww..wwwww..",
]

var can_move: bool = true
var sprite: Sprite2D
var walk_t: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if not _has_shape():
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(22, 12)
		cs.shape = rs
		cs.position = Vector2(0, 28)
		add_child(cs)
	_build_sprite()


func _physics_process(delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		_idle_pose(delta)
		return
	velocity = Game.get_move_dir() * SPEED
	move_and_slide()
	if velocity.length() > 1.0:
		walk_t += delta
		sprite.position.y = -absf(sin(walk_t * 12.0)) * 3.0
	else:
		_idle_pose(delta)


func _idle_pose(delta: float) -> void:
	sprite.position.y = lerpf(sprite.position.y, 0.0, minf(1.0, 12.0 * delta))


func _has_shape() -> bool:
	for c in get_children():
		if c is CollisionShape2D:
			return true
	return false


func _palette() -> Dictionary:
	return {
		"H": Color("14141c"),  # чёрные волосы
		"h": Color("2e2e3c"),  # блики на волосах
		"S": Color("f0c8a0"),  # кожа
		"M": Color("b0605a"),  # рот
		"G": Color("0b0b10"),  # оправа очков
		"L": Color("b8e4ff"),  # стёкла
		"E": Color("101018"),  # глаза
		"B": Color("1c1c24"),  # чёрное худи
		"b": Color("383844"),  # шнурки, карман, резинка худи
		"J": Color("3b63b0"),  # джинсы
		"j": Color("2a4686"),  # шов джинсов
		"W": Color("eeeeee"),  # кроссовки
		"w": Color("9a9aa4"),  # подошва
	}


func _build_sprite() -> void:
	# Прячем любые старые визуальные узлы из сцены
	for c in get_children():
		if c is CanvasItem and not (c is CollisionShape2D) and not (c is Camera2D):
			(c as CanvasItem).hide()

	var pal: Dictionary = _palette()
	var h: int = ROWS.size()
	var w: int = String(ROWS[0]).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = ROWS[y]
		for x in mini(w, row.length()):
			var ch: String = row[x]
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])

	sprite = Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	add_child(sprite)
