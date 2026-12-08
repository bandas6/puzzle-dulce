class_name Catalog
## Estilos de arte, modos de juego y curva de niveles.

const ARTS := {
	"caramelo": {
		"name": "Caramelo", "cost": 0,
		"pal": ["#ff4f7b", "#ffb020", "#6fcf4f", "#33b5ff", "#9b6bff"],
		"panel": "#fffaf5", "ink": "#7a2140", "accent": "#ff4f7b",
		"hud": "#7a2140", "hudbg": "#ffffffd9", "danger": "#ff4f7b", "guide": "#7a214080",
	},
	"jardin": {
		"name": "Jardín", "cost": 2000,
		"pal": ["#e8574a", "#f2b632", "#5aa846", "#4a8fd6", "#a865c9"],
		"panel": "#fffaee", "ink": "#2c3a1f", "accent": "#3f8a3a",
		"hud": "#2c3a1f", "hudbg": "#fffaeee0", "danger": "#c0392b", "guide": "#3c50288c",
	},
	"noche": {
		"name": "Noche", "cost": 3000,
		"pal": ["#ff8a5b", "#ffd35c", "#7fe0a7", "#7fb2ff", "#d59bff"],
		"panel": "#262b63", "ink": "#e8eaff", "accent": "#e8603a",
		"hud": "#e8eaff", "hudbg": "#0a0c2899", "danger": "#ff8a5b", "guide": "#e8eaff80",
	},
	"arrecife": {
		"name": "Arrecife", "cost": 4500,
		"pal": ["#ff6fa8", "#ffd166", "#3ee0c5", "#5aa2ff", "#c48bff"],
		"panel": "#0b3550", "ink": "#dff7ff", "accent": "#e0457f",
		"hud": "#dff7ff", "hudbg": "#021826b3", "danger": "#ff6fa8", "guide": "#c8f5ff99",
	},
	"pixel": {
		"name": "Pixel", "cost": 6000,
		"pal": ["#ff3b5c", "#ffe14d", "#30e070", "#38a8ff", "#ff8ad0"],
		"panel": "#1a1a33", "ink": "#fff1e8", "accent": "#e02a4a",
		"hud": "#fff1e8", "hudbg": "#000000bf", "danger": "#ff3b5c", "guide": "#fff1e88c",
	},
}
const ART_ORDER := ["caramelo", "jardin", "noche", "arrecife", "pixel"]

const MODES := {
	"niveles": {
		"name": "Niveles", "cost": 0, "mech": {},
		"desc": "Limpia el tablero antes de que baje la plataforma. Los glaseados se derriten al reventar algo a su lado.",
	},
	"marea": {
		"name": "Marea sin fin", "cost": 1500, "mech": {"push": 7, "frost": 0.08},
		"desc": "Cada 7 disparos baja una fila nueva. Aguanta lo que puedas.",
	},
	"cosecha": {
		"name": "Cosecha", "cost": 2500, "mech": {"meter": 10.0, "drop": 8, "frost": 0.1},
		"desc": "Lo que cae llena el frasco. Lleno, te da un disparo Sol que revienta todo alrededor.",
	},
	"racha": {
		"name": "Racha estelar", "cost": 4000, "mech": {"streak": 3, "drop": 8, "frost": 0.1},
		"desc": "Acierta 3 disparos seguidos y cargas una estrella que limpia una fila entera.",
	},
	"reloj": {
		"name": "Contrarreloj", "cost": 6000, "mech": {"timer": 9.0},
		"desc": "Baja una fila cada 9 segundos, dispares o no. Puntos a toda velocidad.",
	},
}
const MODE_ORDER := ["niveles", "marea", "cosecha", "racha", "reloj"]


## Curva de niveles: filas, colores, proporción de glaseados y disparos antes de que baje la plataforma.
static func level_spec(n: int) -> Dictionary:
	return {
		"rows": mini(4 + int((n + 1) / 2), 9),
		"nc": 3 + int(n >= 3) + int(n >= 8),
		"frost": 0.0 if n < 2 else minf(0.28, 0.08 + (n - 2) * 0.02),
		"drop": maxi(7, 11 - int(n / 4)),
	}


static func c(art: String, key: String) -> Color:
	return Color.html(ARTS[art][key])


static func pal(art: String, i: int) -> Color:
	return Color.html(ARTS[art]["pal"][i])


static var _fonts := {}

static func font(art: String) -> Font:
	var path := "res://assets/fonts/Jersey10.ttf" if art == "pixel" else "res://assets/fonts/Fredoka.ttf"
	if not _fonts.has(path):
		var f := FontVariation.new()
		var base: FontFile = load(path)
		f.base_font = base
		var ts := TextServerManager.get_primary_interface()
		if art == "pixel":
			base.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			f.variation_opentype = {ts.name_to_tag("wght"): 500}
		else:
			f.variation_opentype = {ts.name_to_tag("wght"): 600}
		_fonts[path] = f
	return _fonts[path]


static func fscale(art: String) -> float:
	return 1.25 if art == "pixel" else 1.0
