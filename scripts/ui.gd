class_name UI
## Ayudas de interfaz: números, botones, paneles y etiquetas con los colores del estilo actual.


static func fmt(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out


static func box(bg: Color, radius: int = 32, pad: int = 24, rim: Color = Color.TRANSPARENT, rim_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	if rim_w > 0:
		sb.border_color = rim
		sb.set_border_width_all(rim_w)
	sb.anti_aliasing = true
	return sb


static func label(text: String, size: int, col: Color, art: String = "") -> Label:
	var l := Label.new()
	l.text = text
	var a := art if art != "" else Save.art()
	l.add_theme_font_override("font", Catalog.font(a))
	l.add_theme_font_size_override("font_size", int(size * Catalog.fscale(a)))
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Botón redondeado. kind: "main" (color de acento), "soft" (panel) o "ghost".
static func button(text: String, size: int = 36, kind: String = "main", art: String = "") -> Button:
	var a := art if art != "" else Save.art()
	var accent := Catalog.c(a, "accent")
	var panel := Catalog.c(a, "panel")
	var ink := Catalog.c(a, "ink")
	var bg := accent
	var fg := Color.WHITE
	if kind == "soft":
		bg = panel.lerp(ink, 0.12)
		fg = ink
	elif kind == "ghost":
		bg = Color(panel, 0.0)
		fg = ink
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, maxi(72, size * 2))
	b.add_theme_font_override("font", Catalog.font(a))
	b.add_theme_font_size_override("font_size", int(size * Catalog.fscale(a)))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.5))
	var rim := ink if kind == "ghost" else Color.TRANSPARENT
	b.add_theme_stylebox_override("normal", box(bg, 40, 18, rim, 3 if kind == "ghost" else 0))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.08), 40, 18, rim, 3 if kind == "ghost" else 0))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.12), 40, 18, rim, 3 if kind == "ghost" else 0))
	b.add_theme_stylebox_override("disabled", box(Color(bg, 0.5), 40, 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func(): Sfx.play("tap"))
	return b


static func panel(art: String = "", pad: int = 28) -> PanelContainer:
	var a := art if art != "" else Save.art()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Catalog.c(a, "panel"), 36, pad))
	return p


## Estrellas dibujadas (sin depender de la fuente).
class StarRow extends Control:
	var n := 0
	var total := 3
	var star_size := 40.0

	func _init(p_n: int, p_size: float = 40.0) -> void:
		n = p_n
		star_size = p_size
		custom_minimum_size = Vector2(total * p_size * 2.4, p_size * 2.2)

	func _draw() -> void:
		var w := total * star_size * 2.4
		var x0 := size.x / 2 - w / 2 + star_size * 1.2
		for i in total:
			var c := Color.html("#ffc928") if i < n else Color(0.5, 0.5, 0.5, 0.35)
			draw_colored_polygon(Arts.star_pts(Vector2(x0 + i * star_size * 2.4, size.y / 2), star_size, star_size * 0.45), c)


## Muestra de un estilo: un recorte de su fondo con tres caramelos.
class ArtSwatch extends Control:
	var art := "caramelo"

	func _init(p_art: String) -> void:
		art = p_art
		clip_contents = true
		custom_minimum_size = Vector2(0, 150)

	func _draw() -> void:
		draw_set_transform(Vector2(0, -size.y * 0.2), 0, Vector2(size.x / 720.0, size.x / 720.0))
		Arts.bg(self, art, 0.0)
		draw_set_transform(Vector2.ZERO)
		var r := minf(34.0, size.y * 0.24)
		var cx := size.x / 2
		for i in 3:
			Arts.ball(self, art, Vector2(cx + (i - 1) * r * 2.1, size.y / 2), r, {"c": i, "f": i == 2})
