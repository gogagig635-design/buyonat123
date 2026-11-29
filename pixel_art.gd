class_name PixelArt
extends RefCounted


## Строит картинку из текстовой сетки и палитры.
static func make_texture(rows: Array, palette: Dictionary) -> ImageTexture:
	var h: int = rows.size()
	var w: int = String(rows[0]).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = rows[y]
		if row.length() != w:
			push_warning("Строка %d: длина %d, нужно %d" % [y, row.length(), w])
		for x in mini(w, row.length()):
			var ch: String = row[x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return ImageTexture.create_from_image(img)


static func make_sprite(rows: Array, palette: Dictionary, pixel_scale: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = make_texture(rows, palette)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # чёткие пиксели
	sprite.scale = Vector2(pixel_scale, pixel_scale)
	return sprite


## Палитра с подменой отдельных цветов (для «успокоенного» вида).
static func merged(base: Dictionary, override: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate()
	result.merge(override, true)
	return result
