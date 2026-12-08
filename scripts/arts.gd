class_name Arts
## Dibujo de los cinco estilos con primitivas (sin imágenes): fondo, tapa, caramelos y lanzador.

const W := 720.0
const H := 1280.0
const LAUNCH := Vector2(360, 1124)

static var _stars: Array = []
static var _drips: Array = []


static func ell(c: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


static func star_pts(c: Vector2, r: float, ri: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (ri if i % 2 else r))
	return pts


static func pill(ci: CanvasItem, rect: Rect2, col: Color) -> void:
	var rr := rect.size.y / 2
	var pts := PackedVector2Array()
	var a := rect.position + Vector2(rr, rr)
	var b := rect.position + Vector2(rect.size.x - rr, rr)
	for i in 13:
		pts.append(b + Vector2.from_angle(-PI / 2 + PI * i / 12) * rr)
	for i in 13:
		pts.append(a + Vector2.from_angle(PI / 2 + PI * i / 12) * rr)
	ci.draw_colored_polygon(pts, col)


static func _seed_data() -> void:
	if _stars.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 3
		for i in 60:
			_stars.append([Vector2(r.randf() * W, r.randf() * H), r.randf() * 2.6 + 0.8])
		r.seed = 7
		for i in 20:
			_drips.append(12 + r.randf() * 28)


static func bg(ci: CanvasItem, art: String, t: float, h: float = H) -> void:
	_seed_data()
	match art:
		"caramelo":
			ci.draw_rect(Rect2(0, 0, W, h), Color.html("#ffd6e2"))
			var dot := Color.html("#ffe7ee")
			var j := 0
			for y in range(0, int(h), 72):
				for x in range((j % 2) * 36, int(W) + 36, 72):
					ci.draw_circle(Vector2(x, y), 12, dot)
				j += 1
			ci.draw_rect(Rect2(0, h - 180, W, 180), Color.html("#f7a8c0"))
			ci.draw_rect(Rect2(0, h - 180, W, 12), Color.html("#f394b2"))
		"jardin":
			ci.draw_rect(Rect2(0, 0, W, h), Color.html("#f6eedb"))
			ci.draw_colored_polygon(ell(Vector2(160, h + 80), 480, 300, 0, 40), Color.html("#d9e8bf"))
			ci.draw_colored_polygon(ell(Vector2(620, h + 120), 440, 280, 0, 40), Color.html("#c3dca0"))
		"arrecife":
			var top := Color.html("#0a4a66")
			var bot := Color.html("#03182a")
			ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, h), Vector2(0, h)]), PackedColorArray([top, top, bot, bot]))
			var ray := Color(0.63, 0.9, 1, 0.06)
			for ab in [[80, 240], [340, 480], [560, 660]]:
				ci.draw_colored_polygon(PackedVector2Array([Vector2(ab[0], 0), Vector2(ab[1], 0), Vector2(ab[1] + 120, h), Vector2(ab[0] + 40, h)]), ray)
			for i in 14:
				var x := fposmod(i * 106 + sin(t + i) * 16, W)
				var y := h - fposmod(t * 36 * (1 + i % 3) + i * 194, h)
				ci.draw_arc(Vector2(x, y), 4 + 2 * (i % 3), 0, TAU, 12, Color(1, 1, 1, 0.22), 2)
		"noche":
			ci.draw_rect(Rect2(0, 0, W, h), Color.html("#1c2150"))
			for i in _stars.size():
				var s: Array = _stars[i]
				ci.draw_circle(Vector2(s[0].x, s[0].y * h / H), s[1], Color(1, 1, 1, 0.35 + 0.35 * sin(t * 2 + i)))
			var hill := Color.html("#151a3d")
			ci.draw_colored_polygon(ell(Vector2(120, h + 60), 400, 240, 0, 40), hill)
			ci.draw_colored_polygon(ell(Vector2(600, h + 100), 400, 260, 0, 40), hill)
		"pixel":
			ci.draw_rect(Rect2(0, 0, W, h), Color.html("#0d0d1a"))
			var g := Color.html("#17173a")
			for x in range(0, int(W), 40):
				ci.draw_rect(Rect2(x, 0, 2, h), g)
			for y in range(0, int(h), 40):
				ci.draw_rect(Rect2(0, y, W, 2), g)


static func ceil_band(ci: CanvasItem, art: String, top: float) -> void:
	_seed_data()
	match art:
		"caramelo":
			var w := Color.html("#fffaf5")
			ci.draw_rect(Rect2(0, 0, W, top), w)
			var i := 0
			for x in range(16, int(W), 52):
				var d: float = _drips[i % _drips.size()]
				ci.draw_rect(Rect2(x, top - 12, 24, d), w)
				ci.draw_circle(Vector2(x + 12, top - 12 + d), 12, w)
				i += 1
		"jardin":
			ci.draw_rect(Rect2(0, 0, W, top), Color.html("#3f7d3a"))
			for x in range(12, int(W), 44):
				ci.draw_colored_polygon(ell(Vector2(x, top), 18, 9, 0.6 if x % 88 else -0.6, 14), Color.html("#5aa846"))
		"arrecife":
			ci.draw_rect(Rect2(0, 0, W, top), Color.html("#e8675a"))
			for x in range(0, int(W) + 40, 44):
				ci.draw_circle(Vector2(x, top), 22, Color.html("#ff8a73"))
			for x in range(22, int(W), 88):
				ci.draw_circle(Vector2(x, top - 6), 6, Color.html("#c94f47"))
		"noche":
			ci.draw_rect(Rect2(0, 0, W, top), Color.html("#2a2f66"))
			for x in range(0, int(W) + 40, 60):
				ci.draw_circle(Vector2(x, top - 4), 28, Color.html("#353b7a"))
		"pixel":
			ci.draw_rect(Rect2(0, 0, W, top), Color.html("#7e2553"))
			var j := 0
			var y := top - 24
			while y > -24:
				for x in range((j % 2) * 24, int(W), 48):
					ci.draw_rect(Rect2(x, y, 44, 4), Color.html("#ab3d6b"))
				y -= 24
				j += 1


## b: {"c": color, "f": capas de glaseado, "k": tipo, "c2": segundo color} o {"sp": "sun"|"star"}.
static func ball(ci: CanvasItem, art: String, p: Vector2, r: float, b: Dictionary) -> void:
	var sp: String = b.get("sp", "")
	if sp == "sun":
		ci.draw_colored_polygon(star_pts(p, r * 1.15, r * 0.8), Color.html("#ffd23f"))
		ci.draw_circle(p, r * 0.8, Color.html("#ffb000"))
		ci.draw_circle(p + Vector2(-r * 0.15, -r * 0.18), r * 0.5, Color.html("#ffe680"))
		return
	if sp == "star":
		ci.draw_circle(p, r * 1.1, Color(1, 1, 1, 0.3))
		ci.draw_colored_polygon(star_pts(p, r, r * 0.45), Color.WHITE)
		return
	var kind: String = b.get("k", "")
	match kind:
		"block":
			_block(ci, art, p, r)
			return
		"bomb":
			_bomb(ci, art, p, r)
			return
		"bear":
			_bear(ci, art, p, r)
			return
	var c: int = b.get("c", 0)
	if c < 0:
		ci.draw_circle(p, r * 0.6, Color.WHITE)
		return
	var c2: int = b.get("c2", -1)
	var layers := int(b.get("f", 0))
	_base(ci, art, p, r, c, c2)
	if kind == "cam":
		var t := Time.get_ticks_msec() / 1000.0
		for i in 5:
			var a0 := t * 2.0 + TAU * i / 5
			ci.draw_arc(p, r * 0.98, a0, a0 + TAU / 5 - 0.15, 8, Catalog.pal(art, i), 5)
	if layers > 0:
		_frost(ci, art, p, r)
		if layers >= 2:
			ci.draw_arc(p, r * 0.9, 0, TAU, 32, Color.WHITE, 7)
			ci.draw_arc(p, r * 0.9, 0, TAU, 32, Color(0.6, 0.75, 0.9, 0.8), 2)


static func _half(p: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		pts.append(p + Vector2.from_angle(-PI / 2 + PI * i / 16) * r)
	return pts


static func _base(ci: CanvasItem, art: String, p: Vector2, r: float, c: int, c2: int) -> void:
	var k := Catalog.pal(art, c)
	var k2 := Catalog.pal(art, c2) if c2 >= 0 else k
	match art:
		"caramelo":
			ci.draw_circle(p, r * 0.93, k)
			if c2 >= 0:
				ci.draw_colored_polygon(_half(p, r * 0.93), k2)
			var sw := Color(1, 1, 1, 0.33)
			ci.draw_arc(p, r * 0.62, PI * 0.85, PI * 1.75, 14, sw, r * 0.2)
			ci.draw_arc(p, r * 0.62, -PI * 0.15, PI * 0.75, 14, sw, r * 0.2)
			ci.draw_arc(p, r * 0.24, PI * 1.2, PI * 2.4, 10, sw, r * 0.16)
			ci.draw_arc(p, r * 0.93, 0, TAU, 32, k.darkened(0.22), 5)
			ci.draw_colored_polygon(ell(p + Vector2(-r * 0.32, -r * 0.42), r * 0.36, r * 0.17, -0.5, 14), Color(1, 1, 1, 0.75))
		"jardin":
			ci.draw_circle(p, r * 0.94, k.darkened(0.22))
			ci.draw_circle(p + Vector2(-r * 0.06, -r * 0.08), r * 0.82, k)
			if c2 >= 0:
				ci.draw_colored_polygon(_half(p + Vector2(-r * 0.06, -r * 0.08), r * 0.82), k2)
			ci.draw_circle(p + Vector2(-r * 0.3, -r * 0.35), r * 0.32, k.lerp(Color.WHITE, 0.45))
			var leaf := Color.html("#4f9a3e")
			ci.draw_colored_polygon(ell(p + Vector2(-r * 0.24, -r * 0.9), r * 0.3, r * 0.13, -0.5, 12), leaf)
			ci.draw_colored_polygon(ell(p + Vector2(r * 0.24, -r * 0.9), r * 0.3, r * 0.13, 0.5, 12), leaf)
		"arrecife":
			ci.draw_circle(p, r * 1.16, Color(k, 0.22))
			ci.draw_circle(p, r * 0.92, k.lerp(Color.html("#02121c"), 0.45))
			ci.draw_circle(p + Vector2(-r * 0.06, -r * 0.08), r * 0.78, k)
			if c2 >= 0:
				ci.draw_colored_polygon(_half(p + Vector2(-r * 0.06, -r * 0.08), r * 0.78), k2)
			ci.draw_circle(p + Vector2(-r * 0.22, -r * 0.27), r * 0.4, k.lerp(Color.WHITE, 0.6))
			ci.draw_circle(p + Vector2(-r * 0.35, -r * 0.38), r * 0.16, Color(1, 1, 1, 0.85))
		"noche":
			ci.draw_circle(p, r * 0.93, k.lerp(Color.html("#1c2150"), 0.62))
			ci.draw_arc(p, r * 0.85, PI / 2, PI * 1.5, 16, k, 4)
			ci.draw_arc(p, r * 0.85, -PI / 2, PI / 2, 16, k2, 4)
			ci.draw_colored_polygon(star_pts(p + Vector2(0, 2), r * 0.6, r * 0.27), k)
			if c2 >= 0:
				ci.draw_colored_polygon(star_pts(p + Vector2(0, 2), r * 0.3, r * 0.13), k2)
		"pixel":
			var px := r * 2 / 10
			for j in 10:
				for i in 10:
					if pow(i - 4.5, 2) + pow(j - 4.5, 2) > 24:
						continue
					var kk := k2 if c2 >= 0 and i >= 5 else k
					var col := kk.darkened(0.35) if j >= 7 else kk
					if (i == 2 and j > 1 and j < 4) or (j == 2 and i == 3):
						col = kk.lerp(Color.WHITE, 0.6)
					elif j == 5 and (i == 3 or i == 6):
						col = Color.html("#0d0d1a")
					elif j == 4 and (i == 3 or i == 6):
						col = Color.WHITE
					ci.draw_rect(Rect2(floorf(p.x - r + i * px), floorf(p.y - r + j * px), ceilf(px), ceilf(px)), col)


static func _frost(ci: CanvasItem, art: String, p: Vector2, r: float) -> void:
	match art:
		"caramelo":
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(p + Vector2.from_angle(PI + PI * i / 12) * r * 0.97)
			for i in 5:
				pts.append(p + Vector2(r * 0.97 - i * r * 0.485, r * (0.3 if i % 2 else 0.05)))
			ci.draw_colored_polygon(pts, Color.html("#fffdf8"))
			ci.draw_circle(p + Vector2(-r * 0.3, -r * 0.5), r * 0.08, Color.html("#ff9ab5"))
			ci.draw_circle(p + Vector2(r * 0.25, -r * 0.6), r * 0.08, Color.html("#8fd3ff"))
			ci.draw_circle(p + Vector2(r * 0.05, -r * 0.25), r * 0.08, Color.html("#ffe066"))
		"jardin":
			ci.draw_circle(p, r * 0.94, Color(1, 1, 1, 0.6))
			ci.draw_polyline(PackedVector2Array([p + Vector2(-0.5, -0.2) * r, p + Vector2(0, 0.1) * r, p + Vector2(0.4, -0.35) * r]), Color.html("#9fb7c9"), 3)
			ci.draw_line(p + Vector2(0, 0.1) * r, p + Vector2(0.1, 0.6) * r, Color.html("#9fb7c9"), 3)
		"arrecife":
			var pts := PackedVector2Array()
			for i in 15:
				pts.append(p + Vector2.from_angle(PI * 0.9 + PI * 1.2 * i / 14) * r * 0.94)
			ci.draw_colored_polygon(pts, Color.html("#cfd8dc"))
			for d in [Vector2(-0.4, -0.5), Vector2(0.2, -0.6), Vector2(0.5, -0.2)]:
				ci.draw_circle(p + d * r, r * 0.12, Color.html("#90a4ae"))
		"noche":
			var cl := Color(0.35, 0.38, 0.63, 0.94)
			ci.draw_circle(p + Vector2(-0.35, 0.1) * r, r * 0.42, cl)
			ci.draw_circle(p + Vector2(0.3, 0.15) * r, r * 0.45, cl)
			ci.draw_circle(p + Vector2(0, -0.2) * r, r * 0.45, cl)
		"pixel":
			var px := r * 2 / 10
			for j in 10:
				for i in 10:
					if pow(i - 4.5, 2) + pow(j - 4.5, 2) > 24 or j > 5:
						continue
					ci.draw_rect(Rect2(floorf(p.x - r + i * px), floorf(p.y - r + j * px), ceilf(px), ceilf(px)), Color.html("#8a8a9a") if (i + j) % 3 else Color.html("#b4b4c4"))


static func rrect(ci: CanvasItem, rect: Rect2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var cs := [rect.position + Vector2(rect.size.x - rad, rad), rect.position + rect.size - Vector2(rad, rad),
		rect.position + Vector2(rad, rect.size.y - rad), rect.position + Vector2(rad, rad)]
	for k in 4:
		for i in 7:
			pts.append(cs[k] + Vector2.from_angle(-PI / 2 + PI / 2 * k + PI / 2 * i / 6) * rad)
	ci.draw_colored_polygon(pts, col)


## Bloque: chocolate (o piedra, roca o ladrillo según el estilo). No se revienta.
static func _block(ci: CanvasItem, art: String, p: Vector2, r: float) -> void:
	var cols := {"caramelo": ["#5d3120", "#7b4429"], "jardin": ["#77776f", "#97978d"], "noche": ["#30345e", "#454a85"],
		"arrecife": ["#3d4d55", "#566b75"], "pixel": ["#4a4540", "#6d655d"]}
	var a := Color.html(cols[art][0])
	var b := Color.html(cols[art][1])
	var s := r * 0.9
	if art == "pixel":
		ci.draw_rect(Rect2(p - Vector2(s, s), Vector2(s, s) * 2), a)
	else:
		rrect(ci, Rect2(p - Vector2(s, s), Vector2(s, s) * 2), r * 0.25, a)
	var q := s * 0.42
	for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c: Vector2 = p + d * s * 0.47
		if art == "pixel":
			ci.draw_rect(Rect2(c - Vector2(q, q), Vector2(q, q) * 2), b)
		else:
			rrect(ci, Rect2(c - Vector2(q, q), Vector2(q, q) * 2), r * 0.1, b)
	ci.draw_line(p + Vector2(-s * 0.7, -s * 0.9), p + Vector2(s * 0.2, -s * 0.9), Color(1, 1, 1, 0.25), 3)


## Globo de chicle: explota cuando revientas algo a su lado.
static func _bomb(ci: CanvasItem, art: String, p: Vector2, r: float) -> void:
	var body := Color.html("#ff7eb6")
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, r * 0.85), p + Vector2(8, r * 0.85), p + Vector2(0, r * 0.7)]), body.darkened(0.25))
	ci.draw_circle(p, r * 0.88, body.darkened(0.18))
	ci.draw_circle(p + Vector2(-2, -3), r * 0.8, body)
	ci.draw_colored_polygon(ell(p + Vector2(-r * 0.3, -r * 0.38), r * 0.3, r * 0.16, -0.6, 12), Color(1, 1, 1, 0.7))
	var t := Time.get_ticks_msec() / 1000.0
	var glow := 0.6 + 0.4 * sin(t * 6 + p.x)
	ci.draw_colored_polygon(star_pts(p + Vector2(r * 0.15, r * 0.12), r * 0.32, r * 0.13), Color(1, 1, 1, glow))


## Osito de goma atrapado en una burbuja: hay que hacerlo caer.
static func _bear(ci: CanvasItem, art: String, p: Vector2, r: float) -> void:
	ci.draw_circle(p, r * 0.93, Color(1, 1, 1, 0.28))
	var g := Color.html("#ff9f1c")
	var d := g.darkened(0.2)
	ci.draw_circle(p + Vector2(-r * 0.27, -r * 0.47), r * 0.14, d)
	ci.draw_circle(p + Vector2(r * 0.27, -r * 0.47), r * 0.14, d)
	ci.draw_colored_polygon(ell(p + Vector2(0, r * 0.28), r * 0.34, r * 0.4, 0, 18), g)
	ci.draw_circle(p + Vector2(-r * 0.36, r * 0.2), r * 0.12, d)
	ci.draw_circle(p + Vector2(r * 0.36, r * 0.2), r * 0.12, d)
	ci.draw_circle(p + Vector2(0, -r * 0.22), r * 0.34, g)
	var ink := Color.html("#3b2a2f")
	ci.draw_circle(p + Vector2(-r * 0.12, -r * 0.28), r * 0.06, ink)
	ci.draw_circle(p + Vector2(r * 0.12, -r * 0.28), r * 0.06, ink)
	ci.draw_circle(p + Vector2(0, -r * 0.12), r * 0.1, g.lightened(0.35))
	ci.draw_arc(p, r * 0.93, 0, TAU, 32, Color(1, 1, 1, 0.75), 3)
	ci.draw_colored_polygon(ell(p + Vector2(-r * 0.45, -r * 0.5), r * 0.2, r * 0.09, -0.8, 10), Color(1, 1, 1, 0.8))


static func launcher(ci: CanvasItem, art: String) -> void:
	var o := LAUNCH
	match art:
		"caramelo":
			var base := PackedVector2Array([o + Vector2(-68, 28), o + Vector2(68, 28), o + Vector2(56, 96), o + Vector2(-56, 96)])
			ci.draw_colored_polygon(base, Color.html("#ff4f7b"))
			for i in 4:
				var x := -50 + i * 30
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(x, 28), o + Vector2(x + 14, 28), o + Vector2(x + 12, 96), o + Vector2(x - 2, 96)]), Color(1, 1, 1, 0.85))
			pill(ci, Rect2(o + Vector2(-76, 18), Vector2(152, 20)), Color.html("#c43a5f"))
		"jardin":
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-52, 32), o + Vector2(52, 32), o + Vector2(38, 100), o + Vector2(-38, 100)]), Color.html("#c8663b"))
			pill(ci, Rect2(o + Vector2(-60, 20), Vector2(120, 24)), Color.html("#e07b4a"))
		"arrecife":
			var pts := PackedVector2Array()
			for i in 17:
				pts.append(o + Vector2(0, 52) + Vector2(cos(PI * i / 16) * 68, sin(PI * i / 16) * 36))
			ci.draw_colored_polygon(pts, Color.html("#f4c7a1"))
			for i in range(-2, 3):
				ci.draw_line(o + Vector2(0, 52), o + Vector2(i * 28, 84), Color.html("#d99a72"), 4)
		"noche":
			var c := Color.html("#3a4090")
			ci.draw_rect(Rect2(o + Vector2(-6, 36), Vector2(12, 64)), c)
			ci.draw_line(o + Vector2(0, 60), o + Vector2(-44, 104), c, 10)
			ci.draw_line(o + Vector2(0, 60), o + Vector2(44, 104), c, 10)
		"pixel":
			ci.draw_rect(Rect2(o + Vector2(-56, 40), Vector2(112, 56)), Color.html("#5f574f"))
			ci.draw_rect(Rect2(o + Vector2(-56, 40), Vector2(112, 12)), Color.html("#83769c"))
			ci.draw_rect(Rect2(o + Vector2(-40, 64), Vector2(16, 16)), Color.html("#29adff"))
			ci.draw_rect(Rect2(o + Vector2(24, 64), Vector2(16, 16)), Color.html("#29adff"))


static func post(ci: CanvasItem, art: String, h: float = H) -> void:
	if art == "pixel":
		var c := Color(0, 0, 0, 0.18)
		for y in range(0, int(h), 6):
			ci.draw_rect(Rect2(0, y, W, 2), c)
