class_name EnemyData
extends RefCounted

# ---------- АЛЬТУШКА ----------
const ALT_SPRITE: Array = [
	"....KKKKKKKK....",
	"...KHHHHHHHHK...",
	"..KHHHHHHHHHHK..",
	"..KHHhHHHHHHHK..",
	".KHHHHHHHHHHHHK.",
	".KHHSSSSSSSSHHK.",
	".KHhSSSSSSSShHK.",
	".KHHSEESSEESHHK.",
	".KHHSSSSSSSSHHK.",
	".KHhSSSMMSSShHK.",
	".KHHKSSSSSSKHHK.",
	"..KHKKKKKKKKKHK.",
	".KKTTTTTTTTTTKK.",
	".KsKTTTTTTTTKsK.",
	".KtKTTTTTTTTKtK.",
	".KsKTTTTTTTTKsK.",
	".KtKRRRRRRRRKtK.",
	".KSKRrRRrRRrKSK.",
	"..KKRRrRRrRRKK..",
	"...KRRRRRRRRK...",
	"....KSSKKSSK....",
	"....KSSKKSSK....",
	"...KBBBKKBBBK...",
	"...KBBBKKBBBK...",
	"..KWWWWKKWWWWK..",
	"..KKKKKKKKKKKK..",
]
const ALT_PALETTE: Dictionary = {
	"K": Color("07070d"), "H": Color("26263c"), "h": Color("e8509a"),
	"S": Color("f2d0c0"), "E": Color("111118"), "M": Color("c04060"),
	"T": Color("2a2a3e"), "s": Color("e0e0f0"), "t": Color("111118"),
	"R": Color("b02040"), "r": Color("701028"),
	"B": Color("3a2a50"), "W": Color("e8e8e8"),
}
const ALT_CALM: Dictionary = {
	"h": Color("5fd3c8"),
}

# ---------- ДАННЫЕ ВРАГОВ ----------
const DEFAULT_ID: String = "alt_girl"

const DATA: Dictionary = {
	"alt_girl": {
		"name": "АЛЬТУШКА",
		"sprite": ALT_SPRITE,
		"palette": ALT_PALETTE,
		"calm_palette": ALT_CALM,
		"bullets": ["cola", "fries"],
		"intro": "* Альтушка преградила дорогу. В руках у неё банка колы и пакет картошки фри.",
		"flavor": [
			"* Альтушка закатывает глаза так, что видно затылок.",
			"* Из её наушников орёт что-то очень грустное и очень громкое.",
			"* Альтушка листает ленту и тяжело вздыхает.",
			"* Пахнет колой и картошкой фри.",
		],
		"attack_text": "* Ты ткнул её в чёлку. Альтушка фыркнула: «Ты вообще не шаришь». Чилл -15.",
		"vibe1": {
			"label": "Похвалить её плейлист", "chill": 25,
			"text": "* Ты похвалил её плейлист. Альтушка смущённо поправила чокер. Чилл +25.",
		},
		"vibe2": {
			"label": "Обменяться стикерами", "chill": 35,
			"text": "* Вы обменялись стикерами. Альтушка почти улыбнулась. Чилл +35.",
		},
		"calm_text": "* Альтушка тихо подпевает. Её можно ПОЩАДИТЬ!",
		"calm_flavor": "* Альтушка кивает в такт и забыла про колу.",
		"spare_text": "* Ты пощадил Альтушку. Она угостила тебя картошкой и ушла листать ленту.",
		"flee_text": "* Ты сбежал, пока Альтушка искала в сумке очередную банку колы.",
		"dialog": [
			"* Из-за угла вышла АЛЬТУШКА с банкой колы и пакетом картошки фри.",
			"* «Ты что, не слушаешь пост-панк? Фу.» Она явно собирается в тебя швыряться.",
		],
		"dialog_spared": [
			"* Альтушка листает ленту и кивает в такт твоей музыке.",
			"* «Окей, ты не такой уж скучный».",
		],
	},
}


static func get_enemy(id: String) -> Dictionary:
	var d: Dictionary = DATA.get(id, DATA[DEFAULT_ID])
	return d
