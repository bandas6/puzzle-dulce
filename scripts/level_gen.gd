class_name LevelGen
## Niveles: capítulos de 15, formas de tablero, reparto de colores, obstáculos y objetivos.
## Cada nivel sale siempre igual (se genera con su número como semilla), y dentro de un
## capítulo no se repite ninguna forma.

const PER := 15
const COLS := 8

const CHAPTERS := [
	{"name": "La pastelería", "kind": "frost",
		"intro": "Junta 3 caramelos iguales. Los glaseados no se juntan: se derriten cuando revientas algo a su lado."},
	{"name": "La heladería", "kind": "block",
		"intro": "Llegan los bloques de chocolate: no se revientan, pero caen si les quitas el apoyo."},
	{"name": "La fábrica de chicles", "kind": "bomb",
		"intro": "Los globos de chicle explotan cuando revientas algo a su lado y se llevan todo lo que tocan, hasta el chocolate."},
	{"name": "El bosque de regaliz", "kind": "c2",
		"intro": "Caramelos de dos colores: se juntan con cualquiera de sus dos colores."},
	{"name": "El castillo de chocolate", "kind": "frost2",
		"intro": "Glaseado doble: necesita dos reventones a su lado para derretirse."},
	{"name": "La nube de algodón", "kind": "cam",
		"intro": "Las gomitas camaleón cambian de color con cada disparo. Calcula el momento."},
]
const SEASON_INTRO := "Todos los dulces mezclados y tableros más grandes. ¿Hasta dónde llegas?"
const KIND_ORDER := ["frost", "block", "bomb", "c2", "frost2", "cam"]
const KIND_NAMES := {"frost": "Glaseado", "block": "Bloque de chocolate", "bomb": "Globo de chicle",
	"c2": "Caramelo de dos colores", "frost2": "Glaseado doble", "cam": "Gomita camaleón", "bear": "Osito de goma"}

## Formas: nombre → filas.
const SHAPES := {
	"bloque": 5, "piramide": 8, "embudo": 8, "diamante": 9, "corazon": 9, "columnas": 8,
	"racimos": 9, "puente": 8, "anillo": 10, "zigzag": 9, "alas": 8, "ventanas": 8,
	"escalera": 9, "helado": 10, "lazo": 8, "flecha": 9, "tablero": 8, "cascada": 9,
}
const SHAPE_NAMES := {
	"bloque": "Muro", "piramide": "Pirámide", "embudo": "Embudo", "diamante": "Diamante", "corazon": "Corazón",
	"columnas": "Columnas", "racimos": "Racimos", "puente": "Puente", "anillo": "Anillo", "zigzag": "Zigzag",
	"alas": "Alas", "ventanas": "Ventanas", "escalera": "Escalera", "helado": "Helado", "lazo": "Caramelo",
	"flecha": "Flecha", "tablero": "Tablero", "cascada": "Cascada",
}
const PATTERNS := ["manchas", "franjas", "columnas", "diagonal", "anillos", "mitades"]


static func cell(c: int, f: int = 0, k: String = "", c2: int = -1) -> Dictionary:
	return {"c": c, "f": f, "k": k, "c2": c2}


static func colored(v) -> bool:
	return v != null and (v.k == "" or v.k == "cam") and v.c >= 0


static func chapter_of(n: int) -> int:
	return int((n - 1) / PER)


static func pos_of(n: int) -> int:
	return (n - 1) % PER + 1


static func chapter_name(ch: int) -> String:
	return CHAPTERS[ch].name if ch < CHAPTERS.size() else "Temporada %d" % (ch - CHAPTERS.size() + 1)


static func chapter_intro(ch: int) -> String:
	return CHAPTERS[ch].intro if ch < CHAPTERS.size() else SEASON_INTRO


static func is_hard(n: int) -> bool:
	return n > 4 and pos_of(n) % 5 == 0


static func is_easy(n: int) -> bool:
	var p := pos_of(n)
	return p == 6 or p == 11 or (p == 1 and n > 1)


static func goal_of(n: int) -> String:
	var p := pos_of(n)
	if n >= 8 and p in [3, 8, 13]:
		return "rescue"
	if n >= 4 and p in [4, 12]:
		return "frost"
	return "clear"


static func goal_text(spec: Dictionary) -> String:
	match spec.goal:
		"rescue":
			return "Rescata %d ositos de goma: haz que caigan." % spec.bears
		"frost":
			return "Derrite los %d glaseados." % spec.frost
	return "Limpia todos los caramelos."


static func shape_of(n: int) -> String:
	if n == 1:
		return "bloque"
	if n == 2:
		return "piramide"
	var ch := chapter_of(n)
	var names: Array = SHAPES.keys()
	if ch == 0:
		names.erase("bloque")
		names.erase("piramide")
	var r := RandomNumberGenerator.new()
	r.seed = 4243 + ch * 101
	for i in range(names.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var tmp = names[i]
		names[i] = names[j]
		names[j] = tmp
	var idx := pos_of(n) - (3 if ch == 0 else 1)
	return names[idx % names.size()]


# ------------------------------------------------------------------ formas

static func ncols(r: int) -> int:
	return COLS - 1 if r % 2 == 1 else COLS


static func _in_shape(shape: String, r: int, px: int, rows: int) -> bool:
	var u := (px - 7) / 7.0
	var v := r / float(rows - 1)
	var dx := (px - 7) / 2.0
	match shape:
		"bloque":
			return true
		"piramide":
			return absf(u) <= 0.15 + v * 0.95
		"embudo":
			return absf(u) <= 1.05 - v * 0.8
		"diamante":
			return absf(u) + absf(v * 2 - 1) <= 1.1
		"corazon":
			var x := u * 1.25
			var y := (0.5 - v) * 2.3
			return pow(x * x + y * y - 1, 3) - x * x * y * y * y <= 0
		"columnas":
			return int(px / 4) % 2 == 0
		"racimos":
			for s in [2, 7, 12]:
				if r < 4 and absi(px - s) <= 1:
					return true
				if r >= 3 and Vector2((px - s) / 2.0, (r - 6) * 0.87).length() <= 1.9:
					return true
			return false
		"puente":
			return r == 0 or ((px <= 2 or px >= 12) and r <= 5) or r >= 5
		"anillo":
			var d := Vector2(dx, (r - 5.5) * 0.87).length()
			return (d >= 2.0 and d <= 3.6) or (r <= 2 and absi(px - 7) <= 1)
		"zigzag":
			var mid := 3.5 + 2.5 * sin(px / 14.0 * TAU)
			return absf(r - mid) <= 1.4
		"alas":
			return absf(u) >= v * 0.85 - 0.12
		"ventanas":
			return not (r % 4 in [2, 3] and px % 6 in [2, 3, 4])
		"escalera":
			return px <= 2 + r * 1.6
		"helado":
			if Vector2(dx, (r - 2.5) * 0.87).length() <= 3.3:
				return true
			return r >= 4 and absf(u) <= (rows - 1 - r) / 5.0 * 0.5
		"lazo":
			if absf(u) <= 0.3:
				return true
			return absf(u) >= 0.45 and absf(v * 2 - 1) <= (absf(u) - 0.35) * 1.8
		"flecha":
			if r < 5 and absi(px - 7) <= 2:
				return true
			return r >= 4 and absf(u) <= (rows - 1 - r) / 4.0 * 0.85 + 0.05
		"tablero":
			return (int(px / 4) + int(r / 2)) % 2 == 0
		"cascada":
			var band := int(px / 5)
			return px % 5 != 4 and r < [9, 5, 7][mini(band, 2)]
	return true


static func _mask(shape: String) -> Array:
	var rows: int = SHAPES[shape]
	var m := []
	for r in rows:
		var row := []
		for c in ncols(r):
			row.append(_in_shape(shape, r, c * 2 + r % 2, rows))
		m.append(row)
	_connect(m)
	return m


static func _nbrs(r: int, c: int, rows: int) -> Array:
	var o := [[0, -1], [0, 1], [-1, 0], [-1, 1], [1, 0], [1, 1]] if r % 2 == 1 else [[0, -1], [0, 1], [-1, -1], [-1, 0], [1, -1], [1, 0]]
	var out := []
	for d in o:
		var a: int = r + d[0]
		var b: int = c + d[1]
		if a >= 0 and a < rows and b >= 0 and b < ncols(a):
			out.append(Vector2i(a, b))
	return out


static func _reached(m: Array) -> Dictionary:
	var seen := {}
	var q := []
	for c in m[0].size():
		if m[0][c]:
			seen[Vector2i(0, c)] = true
			q.append(Vector2i(0, c))
	while q.size() > 0:
		var a: Vector2i = q.pop_back()
		for n in _nbrs(a.x, a.y, m.size()):
			if m[n.x][n.y] and not seen.has(n):
				seen[n] = true
				q.append(n)
	return seen


## Todo lo que no cuelga del techo recibe un tallo hacia arriba.
static func _connect(m: Array) -> void:
	for guard in 40:
		var seen := _reached(m)
		var loose := Vector2i(-1, -1)
		for r in m.size():
			for c in m[r].size():
				if m[r][c] and not seen.has(Vector2i(r, c)):
					loose = Vector2i(r, c)
					break
			if loose.x >= 0:
				break
		if loose.x < 0:
			return
		var r := loose.x
		var c := loose.y
		while r > 0:
			var px := c * 2 + r % 2
			var up := [c - 1, c] if r % 2 == 0 else [c, c + 1]
			var best := -1
			for uc in up:
				if uc >= 0 and uc < ncols(r - 1) and (best < 0 or absi(uc * 2 + (r - 1) % 2 - 7) < absi(best * 2 + (r - 1) % 2 - 7)):
					best = uc
			r -= 1
			c = best
			var was: bool = m[r][c]
			m[r][c] = true
			if was and seen.has(Vector2i(r, c)):
				break
			if px < 0:
				break


# ------------------------------------------------------------------ nivel completo

static func build(n: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7919 + 13
	var ch := chapter_of(n)
	var pos := pos_of(n)
	var hard := is_hard(n)
	var easy := is_easy(n)
	var goal := goal_of(n)
	var shape := shape_of(n)
	var nc := 3 if n <= 2 else (4 if n <= 20 else 5)
	if easy:
		nc = maxi(3, nc - 1)
	# Qué colores de la paleta usa este nivel.
	var palette := [0, 1, 2, 3, 4]
	for i in range(4, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = palette[i]
		palette[i] = palette[j]
		palette[j] = tmp
	palette = palette.slice(0, nc)
	var pattern: String = "manchas" if n <= 2 else PATTERNS[rng.randi() % PATTERNS.size()]
	var m := _mask(shape)
	var rows := m.size()
	var grid := []
	var off := rng.randi() % nc
	for r in rows:
		var row := []
		for c in m[r].size():
			if not m[r][c]:
				row.append(null)
				continue
			var px: int = c * 2 + r % 2
			var k := 0
			match pattern:
				"franjas":
					k = int(r / 2) + off
				"columnas":
					k = int(px / 3) + off
				"diagonal":
					k = int((r + int(px / 2)) / 2) + off
				"anillos":
					k = int(Vector2((px - 7) / 2.0, (r - rows / 2.0) * 0.87).length() / 1.4) + off
				"mitades":
					k = int(px >= 7) + 2 * int(r >= rows / 2) + off
				_:
					k = rng.randi()
					if c > 0 and row[c - 1] != null and rng.randf() < 0.55:
						k = palette.find(row[c - 1].c)
					elif r > 0 and rng.randf() < 0.45:
						var up_c: int = c if r % 2 == 1 else c - 1
						if up_c >= 0 and up_c < grid[r - 1].size() and grid[r - 1][up_c] != null:
							k = palette.find(grid[r - 1][up_c].c)
			if pattern != "manchas" and rng.randf() < 0.12:
				k = rng.randi()
			row.append(cell(palette[posmod(k, nc)]))
		grid.append(row)

	# Obstáculos: el del capítulo, en aumento, más algunos de capítulos anteriores.
	var amounts := {}
	var unlocked := KIND_ORDER.slice(0, mini(ch, KIND_ORDER.size() - 1) + 1)
	var new_kind: String = KIND_ORDER[ch] if ch < KIND_ORDER.size() else ""
	var colored_count := 0
	for row in grid:
		for v in row:
			if v != null:
				colored_count += 1
	for kind in unlocked:
		if kind == "frost" and n < 2:
			continue
		var amt := 0
		if kind == new_kind:
			amt = 2 + int(pos / 3) + (2 if hard else 0)
			if kind == "frost":
				amt = int(colored_count * (0.06 + 0.01 * pos))
		elif rng.randf() < (0.8 if ch >= KIND_ORDER.size() else 0.45):
			amt = 1 + rng.randi() % 3 + (1 if hard else 0)
			if kind == "frost":
				amt *= 3
		if easy:
			amt = int(amt / 2)
		amounts[kind] = amt
	if goal == "frost" and amounts.get("frost", 0) < 4:
		amounts["frost"] = 4 + int(pos / 3)
	var bears := 0
	if goal == "rescue":
		bears = 2 + int(pos >= 8) + int(hard)
		amounts["bear"] = bears
	for kind in ["bear", "block", "bomb", "frost2", "c2", "cam", "frost"]:
		var want: int = amounts.get(kind, 0)
		var cands := []
		for r in rows:
			for c in grid[r].size():
				var v = grid[r][c]
				if v == null or v.k != "" or v.f > 0 or v.c2 >= 0:
					continue
				if kind == "bear" and r < rows / 2:
					continue
				if (kind == "block" or kind == "bomb") and r == 0:
					continue
				cands.append(Vector2i(r, c))
		for i in mini(want, cands.size()):
			var j := i + rng.randi() % (cands.size() - i)
			var tmp = cands[i]
			cands[i] = cands[j]
			cands[j] = tmp
			var q: Vector2i = cands[i]
			var v = grid[q.x][q.y]
			match kind:
				"bear", "block", "bomb":
					grid[q.x][q.y] = cell(-1, 0, kind)
				"frost":
					v.f = 1
				"frost2":
					v.f = 2
				"c2":
					var other: int = palette[(palette.find(v.c) + 1 + rng.randi() % (nc - 1)) % nc]
					v.c2 = other
				"cam":
					v.k = "cam"
		if kind == "bear":
			bears = mini(want, cands.size())
	var frost := 0
	var targets := 0
	for row in grid:
		for v in row:
			if v != null:
				if v.f > 0:
					frost += 1
				if colored(v):
					targets += 1
	var drop := clampi(11 - int(n / 8), 7, 11) + (2 if easy else 0) - (2 if hard else 0)
	var par := int(targets / 2.4)
	if goal == "rescue":
		par = int(targets / 3.4)
	elif goal == "frost":
		par = int(targets / 3.0)
	return {"grid": grid, "nc": nc, "drop": maxi(5, drop), "goal": goal, "hard": hard, "easy": easy,
		"ch": ch, "pos": pos, "shape": shape, "pattern": pattern, "bears": bears, "frost": frost,
		"par": maxi(6, par), "new_kind": new_kind if pos == 1 else "", "palette": palette}
