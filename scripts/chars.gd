class_name Chars
## Personajes junto al lanzador: el operador gira la manivela y el ayudante sostiene el siguiente caramelo.
## Cambian de cara según la partida: tranquilos, contentos, preocupados, tristes o celebrando.

const OPERATOR := Vector2(214, 1180)
const HELPER := Vector2(84, 1188)
const GEAR := Vector2(298, 1192)

## Cuerpo, panza y accesorio de cada estilo [operador, ayudante].
const LOOK := {
	"caramelo": [["#fff3f6", "#ffd6e2", "chef"], ["#ff8fb1", "#ffe0ea", "cherry"]],
	"jardin": [["#8bc34a", "#c5e1a5", "sprout"], ["#e53935", "#212121", "dots"]],
	"noche": [["#8d6e63", "#d7ccc8", "tufts"], ["#ffe082", "#fff8e1", "cap"]],
	"arrecife": [["#9575cd", "#d1c4e9", "tentacles"], ["#ffd54f", "#fff3c4", "spikes"]],
	"pixel": [["#9e9e9e", "#cfd8dc", "antenna"], ["#29adff", "#b3e5fc", "antenna"]],
}


static func mood(b: Board) -> String:
	if b.over:
		return "sad"
	if b.won or b._regen > 0.0:
		return "cheer"
	if b.happy_t > 0.0:
		return "happy"
	var low := 0.0
	for r in b.grid.size():
		if b.grid[r].any(func(v): return v != null):
			low = b.cell_pos(r, 0).y
	if low + Board.R > Board.DANGER - Board.RH * 2.2:
		return "worried"
	return "idle"


static func draw(ci: CanvasItem, art: String, b: Board) -> void:
	var m := mood(b)
	var look: Array = LOOK[art]
	var t := b.t
	# Engranaje y manivela unidos al lanzador.
	var gear_c := Color.html("#6d4c41") if art != "pixel" else Color.html("#5f574f")
	var rot := b.angle * 4.0
	for i in 8:
		var a := rot + TAU * i / 8
		ci.draw_line(GEAR + Vector2.from_angle(a) * 18, GEAR + Vector2.from_angle(a) * 30, gear_c, 9)
	ci.draw_circle(GEAR, 22, gear_c)
	ci.draw_circle(GEAR, 8, gear_c.lightened(0.35))
	var handle := GEAR + Vector2.from_angle(rot) * 18
	ci.draw_line(GEAR, handle, gear_c.lightened(0.2), 6)
	# Operador: la mano en la manivela y empuja al disparar.
	var push := 6.0 if b.shooting else 0.0
	var bob := sin(t * (9.0 if m == "cheer" else 2.5)) * (6.0 if m == "cheer" else 2.0)
	var op := OPERATOR + Vector2(push, -bob)
	var look_dir := Vector2.from_angle(b.angle)
	_body(ci, art, op, look[0], m, t, look_dir, 1.0)
	var hand := handle if m != "cheer" else op + Vector2(40, -70)
	ci.draw_line(op + Vector2(30, -6), hand, Color.html(look[0][0]).darkened(0.25), 10)
	ci.draw_circle(hand, 9, Color.html(look[0][0]).darkened(0.1))
	var hand2 := op + Vector2(-44, -10 if m != "cheer" else -70)
	ci.draw_line(op + Vector2(-30, -6), hand2, Color.html(look[0][0]).darkened(0.25), 10)
	ci.draw_circle(hand2, 9, Color.html(look[0][0]).darkened(0.1))
	# Ayudante: sostiene el siguiente caramelo sobre la cabeza.
	var hb := sin(t * (9.0 if m == "cheer" else 3.0) + 1.0) * (6.0 if m == "cheer" else 2.0)
	var hp := HELPER + Vector2(0, -hb)
	_body(ci, art, hp, look[1], m, t + 1.3, (Board.LAUNCH - hp).normalized(), 0.8)
	var col := Color.html(look[1][0]).darkened(0.25)
	ci.draw_line(hp + Vector2(-26, -10), b.next_pos() + Vector2(-22, 14), col, 9)
	ci.draw_line(hp + Vector2(26, -10), b.next_pos() + Vector2(22, 14), col, 9)


static func _body(ci: CanvasItem, art: String, p: Vector2, look: Array, m: String, t: float, dir: Vector2, s: float) -> void:
	var body := Color.html(look[0])
	var belly := Color.html(look[1])
	var acc: String = look[2]
	var rx := 44.0 * s
	var ry := 48.0 * s
	var shade := body.darkened(0.25)
	# Pies.
	ci.draw_colored_polygon(Arts.ell(p + Vector2(-20 * s, ry - 4), 16 * s, 9 * s, 0, 12), shade)
	ci.draw_colored_polygon(Arts.ell(p + Vector2(20 * s, ry - 4), 16 * s, 9 * s, 0, 12), shade)
	if acc == "tentacles":
		for i in 4:
			var x := (-30 + i * 20) * s
			ci.draw_line(p + Vector2(x, ry * 0.6), p + Vector2(x + sin(t * 4 + i) * 8, ry + 10), shade, 9 * s)
	# Cuerpo.
	if art == "pixel":
		ci.draw_rect(Rect2(p - Vector2(rx, ry), Vector2(rx * 2, ry * 2)), body)
		ci.draw_rect(Rect2(p + Vector2(-rx * 0.6, ry * 0.05), Vector2(rx * 1.2, ry * 0.75)), belly)
	else:
		ci.draw_colored_polygon(Arts.ell(p, rx, ry, 0, 28), body)
		ci.draw_colored_polygon(Arts.ell(p + Vector2(0, ry * 0.35), rx * 0.62, ry * 0.5, 0, 22), belly)
	if acc == "dots":
		for d in [Vector2(-0.5, -0.1), Vector2(0.45, 0.0), Vector2(0, 0.55)]:
			ci.draw_circle(p + Vector2(d.x * rx, d.y * ry), 7 * s, belly)
	# Accesorios.
	match acc:
		"chef":
			var w := Color.WHITE
			ci.draw_rect(Rect2(p + Vector2(-24, -ry - 14), Vector2(48, 18)), w)
			ci.draw_circle(p + Vector2(-16, -ry - 22), 15, w)
			ci.draw_circle(p + Vector2(0, -ry - 30), 18, w)
			ci.draw_circle(p + Vector2(16, -ry - 22), 15, w)
		"cherry":
			ci.draw_line(p + Vector2(0, -ry), p + Vector2(8, -ry - 22), Color.html("#5d4037"), 4)
			ci.draw_circle(p + Vector2(0, -ry - 4), 11 * s, Color.html("#e53935"))
		"sprout":
			ci.draw_line(p + Vector2(0, -ry), p + Vector2(0, -ry - 16), Color.html("#558b2f"), 5)
			ci.draw_colored_polygon(Arts.ell(p + Vector2(-14, -ry - 18), 16, 8, -0.5, 14), Color.html("#7cb342"))
			ci.draw_colored_polygon(Arts.ell(p + Vector2(14, -ry - 18), 16, 8, 0.5, 14), Color.html("#7cb342"))
		"tufts":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-34, -ry + 14), p + Vector2(-30, -ry - 18), p + Vector2(-14, -ry + 4)]), body)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(34, -ry + 14), p + Vector2(30, -ry - 18), p + Vector2(14, -ry + 4)]), body)
		"cap":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-22, -ry + 8), p + Vector2(22, -ry + 8), p + Vector2(4, -ry - 28)]), Color.html("#5c6bc0"))
			ci.draw_circle(p + Vector2(4, -ry - 28), 6, Color.html("#ffe082"))
		"spikes":
			for i in 7:
				var a := -PI * 0.95 + i * PI * 0.9 / 6
				ci.draw_line(p + Vector2(cos(a) * rx * 0.9, sin(a) * ry * 0.9), p + Vector2(cos(a) * (rx + 10), sin(a) * (ry + 10)), body.darkened(0.2), 5)
		"antenna":
			ci.draw_line(p + Vector2(0, -ry), p + Vector2(0, -ry - 20), shade, 4)
			ci.draw_circle(p + Vector2(0, -ry - 22), 7, Color.html("#ff3b5c") if int(t * 2) % 2 else Color.html("#ffe14d"))
	# Cara.
	var eye_y := -ry * 0.3
	var ex := 15.0 * s
	var ink := Color.html("#3b2a2f")
	var blink := fmod(t, 3.4) < 0.12 and m == "idle"
	for side in [-1, 1]:
		var e := p + Vector2(side * ex, eye_y)
		match m:
			"happy", "cheer":
				ci.draw_arc(e + Vector2(0, 4), 8 * s, PI * 1.1, PI * 1.9, 10, ink, 4)
			"sad":
				ci.draw_circle(e, 9 * s, Color.WHITE)
				ci.draw_circle(e + Vector2(0, 3), 4.5 * s, ink)
				ci.draw_line(e + Vector2(-9 * side, -14) * s, e + Vector2(7 * side, -18) * s, ink, 3)
			_:
				if blink:
					ci.draw_line(e + Vector2(-8, 0) * s, e + Vector2(8, 0) * s, ink, 4)
				else:
					ci.draw_circle(e, 10 * s, Color.WHITE)
					var pr := 3.5 if m == "worried" else 5.0
					ci.draw_circle(e + dir * 3.5 * s, pr * s, ink)
					if m == "worried":
						ci.draw_line(e + Vector2(-9 * side, -18) * s, e + Vector2(8 * side, -12) * s, ink, 3)
	if m == "sad":
		ci.draw_circle(p + Vector2(ex + 6, eye_y + 18), 5 * s, Color.html("#64b5f6"))
	# Mejillas.
	if art != "pixel":
		var cheek := Color(1, 0.4, 0.5, 0.35)
		ci.draw_circle(p + Vector2(-26 * s, eye_y + 16 * s), 7 * s, cheek)
		ci.draw_circle(p + Vector2(26 * s, eye_y + 16 * s), 7 * s, cheek)
	var mo := p + Vector2(0, eye_y + 22 * s)
	match m:
		"happy":
			ci.draw_arc(mo, 10 * s, 0.2, PI - 0.2, 12, ink, 4)
		"cheer":
			ci.draw_colored_polygon(Arts.ell(mo + Vector2(0, 2), 10 * s, 9 * s, 0, 14), Color.html("#8e2d3c"))
		"sad":
			ci.draw_arc(mo + Vector2(0, 10 * s), 9 * s, PI + 0.3, TAU - 0.3, 12, ink, 4)
		"worried":
			ci.draw_polyline(PackedVector2Array([mo + Vector2(-10, 2) * s, mo + Vector2(-4, -2) * s, mo + Vector2(2, 2) * s, mo + Vector2(8, -2) * s]), ink, 3)
		_:
			ci.draw_arc(mo, 7 * s, 0.4, PI - 0.4, 10, ink, 3.5)
