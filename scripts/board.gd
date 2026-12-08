class_name Board
extends Node2D
## Tablero de burbujas: rejilla hexagonal, apuntar con rebote, juntar 3, glaseados y modos.

signal finished(win: bool)

const W := 720.0
const H := 1280.0
const R := 40.0
const COLS := 8
const RH := 69.2820323
const L := 40.0
const TOP0 := 120.0
const DANGER := 1020.0
const LAUNCH := Vector2(360, 1124)
const NEXT_POS := Vector2(84, 1094)
const SPD := 1500.0

var art := "caramelo"
var mech: Dictionary = {}
var levelmode := true
var level := 1
var grid: Array = []
var parity := 0
var top := TOP0
var nc := 4
var frost := 0.0
var drop_every := 0
var since_drop := 0
var happy_t := 0.0
var spec: Dictionary = {}
var goal := "clear"
var hard := false
var bears_total := 0
var rescued := 0
var palette: Array = [0, 1, 2, 3, 4]
var par := 20
var rng := RandomNumberGenerator.new()
var shooting := false
var shot_p := Vector2.ZERO
var shot_v := Vector2.ZERO
var shot_b: Dictionary = {}
var cur: Dictionary = {}
var nxt: Dictionary = {}
var angle := -PI / 2 + 0.2
var score := 0
var shots := 0
var misses := 0
var meter := 0.0
var streak := 0
var timer := 0.0
var over := false
var won := false
var best := 0
var interactive := true
var fx: Array = []
var texts: Array = []
var t := 0.0
var _aiming := false
var _regen := 0.0
var _shake := 0.0


func setup(p_mech: Dictionary, p_art: String, p_level: int, is_levels: bool, seed_value: int = 0) -> void:
	mech = p_mech
	art = p_art
	level = p_level
	levelmode = is_levels
	score = 0
	new_board(seed_value)


func new_board(seed_value: int = 0) -> void:
	if levelmode:
		spec = LevelGen.build(level)
		nc = spec.nc
		frost = 0.0
		drop_every = spec.drop
		_fill(0)
		grid = spec.grid.duplicate(true)
		goal = spec.goal
		hard = spec.hard
		bears_total = spec.bears
		rescued = 0
		palette = spec.palette
		par = spec.par
		cur = pick()
		nxt = pick()
		return
	else:
		if seed_value:
			rng.seed = seed_value
		else:
			rng.randomize()
		nc = mini(5, 3 + level)
		palette = range(nc)
		frost = float(mech.get("frost", 0.0))
		drop_every = int(mech.get("drop", 0))
		_fill(mini(5 + level, 9))
	var cells := 0
	for row in grid:
		for v in row:
			if v != null:
				cells += 1
	par = maxi(8, int(cells / 2.4))
	cur = pick()
	nxt = pick()


func _fill(rows: int) -> void:
	top = TOP0
	grid = []
	parity = 0
	misses = 0
	since_drop = 0
	shots = 0
	meter = 0.0
	streak = 0
	timer = float(mech.get("timer", 0.0))
	shooting = false
	over = false
	won = false
	_regen = 0.0
	for r in rows:
		grid.append(_gen_row(r, r > 0))


func _gen_row(r: int, allow_frost: bool) -> Array:
	var row := []
	for c in ncols(r):
		var col := rng.randi() % nc
		if c > 0 and row[c - 1] != null and rng.randf() < 0.5:
			col = row[c - 1].c
		elif r > 0 and r - 1 < grid.size() and rng.randf() < 0.4:
			var up = getc(r - 1, c)
			if up != null:
				col = up.c
		row.append(LevelGen.cell(col, 1 if allow_frost and frost > 0.0 and rng.randf() < frost else 0))
	return row


func odd(r: int) -> bool:
	return (r + parity) % 2 == 1


func ncols(r: int) -> int:
	return COLS - 1 if odd(r) else COLS


func cell_pos(r: int, c: int) -> Vector2:
	return Vector2(L + R + c * 2 * R + (R if odd(r) else 0.0), top + R + r * RH)


func getc(r: int, c: int):
	if r < 0 or r >= grid.size():
		return null
	var row: Array = grid[r]
	if c < 0 or c >= row.size():
		return null
	return row[c]


func _ensure_row(r: int) -> void:
	while grid.size() <= r:
		var row := []
		row.resize(ncols(grid.size()))
		grid.append(row)


func nbrs(r: int, c: int) -> Array:
	var o := [[0, -1], [0, 1], [-1, 0], [-1, 1], [1, 0], [1, 1]] if odd(r) else [[0, -1], [0, 1], [-1, -1], [-1, 0], [1, -1], [1, 0]]
	var out := []
	for d in o:
		var a: int = r + d[0]
		var b: int = c + d[1]
		if a >= 0 and b >= 0 and b < ncols(a):
			out.append(Vector2i(a, b))
	return out


func colors() -> Array:
	var s := {}
	for row in grid:
		for v in row:
			if LevelGen.colored(v):
				s[v.c] = true
				if v.c2 >= 0:
					s[v.c2] = true
	return s.keys()


func pick() -> Dictionary:
	var cs := colors()
	if cs.is_empty():
		return {"c": palette[0]}
	return {"c": cs[randi() % cs.size()]}


func frosted() -> int:
	var n := 0
	for row in grid:
		for v in row:
			if v != null and v.f > 0:
				n += 1
	return n


## Caramelos que hay que limpiar (las gomitas camaleón no cuentan: caen al ganar).
func colored_left() -> int:
	var n := 0
	for row in grid:
		for v in row:
			if LevelGen.colored(v) and v.k == "":
				n += 1
	return n


func bears_left() -> int:
	var n := 0
	for row in grid:
		for v in row:
			if v != null and v.k == "bear":
				n += 1
	return n


func goal_done() -> bool:
	match goal:
		"rescue":
			return bears_left() == 0
		"frost":
			return frosted() == 0
	return colored_left() == 0


func hits(p: Vector2) -> bool:
	if p.y - R <= top:
		return true
	var re := int((p.y - top - R) / RH)
	for r in range(maxi(0, re - 1), mini(grid.size(), re + 3)):
		var row: Array = grid[r]
		for c in row.size():
			if row[c] != null and p.distance_to(cell_pos(r, c)) < 2 * R * 0.86:
				return true
	return false


## Recorrido de un disparo con este ángulo (con rebotes) hasta tocar algo.
func trace(a: float, step: float = 8.0) -> PackedVector2Array:
	var p := LAUNCH
	var v := Vector2.from_angle(a)
	var pts := PackedVector2Array()
	for i in 260:
		p += v * step
		if p.x < L + R:
			p.x = L + R
			v.x = -v.x
		elif p.x > W - L - R:
			p.x = W - L - R
			v.x = -v.x
		pts.append(p)
		if hits(p):
			break
	return pts


func find_cell(p: Vector2) -> Vector2i:
	var r0 := maxi(0, roundi((p.y - top - R) / RH))
	var best_c := Vector2i(-1, -1)
	var bd := 1e9
	for r in range(maxi(0, r0 - 1), r0 + 2):
		for c in ncols(r):
			if getc(r, c) != null:
				continue
			if r > 0:
				var touch := false
				for n in nbrs(r, c):
					if getc(n.x, n.y) != null:
						touch = true
						break
				if not touch:
					continue
			var d := p.distance_to(cell_pos(r, c))
			if d < bd:
				bd = d
				best_c = Vector2i(r, c)
	if best_c.x < 0:
		best_c = Vector2i(r0, clampi(roundi((p.x - L - R - (R if odd(r0) else 0.0)) / (2 * R)), 0, ncols(r0) - 1))
	return best_c


## Tamaño del grupo que se formaría poniendo este color en la celda (para el bot de pruebas).
func group_if(cell: Vector2i, col: int) -> int:
	_ensure_row(cell.x)
	grid[cell.x][cell.y] = LevelGen.cell(col)
	var n := flood(cell.x, cell.y).size()
	grid[cell.x][cell.y] = null
	return n


func busy() -> bool:
	return shooting or over or won or _regen > 0.0


func fire() -> void:
	if busy():
		return
	shooting = true
	shot_p = LAUNCH
	shot_v = Vector2.from_angle(angle) * SPD
	shot_b = cur
	cur = nxt
	nxt = pick()
	Sfx.play("shoot")


func swap() -> void:
	if busy() or cur.has("sp") or nxt.has("sp"):
		return
	var tmp := cur
	cur = nxt
	nxt = tmp
	Sfx.play("tap")


func aim_at(p: Vector2) -> void:
	var a := (p - LAUNCH).angle()
	if a > 0:
		a = -PI + 0.17 if p.x < LAUNCH.x else -0.17
	angle = clampf(a, -PI + 0.17, -0.17)


func step(dt: float) -> void:
	t += dt
	_shake = maxf(0.0, _shake - dt)
	happy_t = maxf(0.0, happy_t - dt)
	if _regen > 0.0:
		_regen -= dt
		if _regen <= 0.0:
			_regen = 0.0
			new_board()
	if not over and not won and _regen <= 0.0 and mech.has("timer"):
		timer -= dt
		if timer <= 0.0:
			timer = mech.timer
			push_row()
	if shooting:
		var n := int(ceil(SPD * dt / (R * 0.4)))
		var h := dt / n
		for i in n:
			shot_p += shot_v * h
			if shot_p.x < L + R:
				shot_p.x = L + R
				shot_v.x = -shot_v.x
			elif shot_p.x > W - L - R:
				shot_p.x = W - L - R
				shot_v.x = -shot_v.x
			if hits(shot_p):
				shooting = false
				land(shot_p, shot_b)
				break
	for f in fx:
		f.life -= dt
		if f.has("g"):
			f.v = f.v + Vector2(0, 2600 * dt)
		f.p = f.p + f.v * dt
	fx = fx.filter(func(f): return f.life > 0 and f.p.y < H + 80)
	for tx in texts:
		tx.life -= dt
		tx.p = tx.p + Vector2(0, -60 * dt)
	texts = texts.filter(func(tx): return tx.life > 0)


func land(p: Vector2, b: Dictionary) -> void:
	var cell := find_cell(p)
	var r := cell.x
	var c := cell.y
	_ensure_row(r)
	var sp: String = b.get("sp", "")
	grid[r][c] = LevelGen.cell(-1 if sp != "" else int(b.c))
	var at := cell_pos(r, c)
	var pop: Array = []
	if sp == "sun":
		for rr in grid.size():
			for cc in grid[rr].size():
				if grid[rr][cc] != null and cell_pos(rr, cc).distance_to(at) < 2 * R * 1.8:
					pop.append(Vector2i(rr, cc))
		say("¡Sol!", at + Vector2(0, -60))
		Sfx.play("power")
		_shake = 0.25
	elif sp == "star":
		for cc in grid[r].size():
			if grid[r][cc] != null:
				pop.append(Vector2i(r, cc))
		say("¡Estrella!", Vector2(W / 2, at.y - 60))
		Sfx.play("power")
	else:
		var g := flood(r, c)
		if g.size() >= 3:
			pop = g
	if pop.size() > 0:
		var popped := {}
		for q in pop:
			popped[q] = true
		# Los globos de chicle explotan y se llevan todo lo que tocan (en cadena).
		var bombs := 0
		var queue := pop.duplicate()
		var i := 0
		while i < queue.size():
			var a: Vector2i = queue[i]
			i += 1
			var is_bomb: bool = getc(a.x, a.y).k == "bomb"
			for n in nbrs(a.x, a.y):
				if popped.has(n):
					continue
				var v = getc(n.x, n.y)
				if v == null:
					continue
				if is_bomb or v.k == "bomb":
					popped[n] = true
					queue.append(n)
					if v.k == "bomb":
						bombs += 1
		# Glaseados vecinos: pierden una capa.
		var melted := 0
		var touched := {}
		for a in popped:
			for n in nbrs(a.x, a.y):
				if popped.has(n) or touched.has(n):
					continue
				var v = getc(n.x, n.y)
				if v != null and v.f > 0:
					touched[n] = true
					v.f -= 1
					melted += 1
					_burst(cell_pos(n.x, n.y), -2)
		var saved := 0
		for a in popped:
			var v = grid[a.x][a.y]
			if v.k == "bear":
				saved += 1
				_rescue_fx(cell_pos(a.x, a.y), v)
			else:
				_burst(cell_pos(a.x, a.y), v.c if LevelGen.colored(v) else -2)
			grid[a.x][a.y] = null
		rescued += saved
		var before := rescued
		var fl := _drop_floating()
		saved += rescued - before
		var pts := popped.size() * 10 + melted * 15 + fl * 20 * (2 if fl > 4 else 1) + saved * 50 + bombs * 30
		score += pts
		say("+%d" % pts, at)
		streak += 1
		misses = 0
		meter += fl + popped.size() * 0.34
		Sfx.play("pop", 1.0 + minf(0.5, popped.size() * 0.04))
		if melted:
			Sfx.play("melt")
		if fl:
			Sfx.play("drop")
		if bombs:
			Sfx.play("power")
			_shake = 0.25
			say("¡Pum!", at + Vector2(0, -70))
		if saved:
			say("¡Osito rescatado!" if saved == 1 else "¡%d ositos rescatados!" % saved, Vector2(W / 2, at.y - 110))
		if popped.size() >= 5 or fl > 0 or sp != "" or saved > 0:
			happy_t = 1.4
	else:
		streak = 0
		misses += 1
		Sfx.play("thud")
	shots += 1
	since_drop += 1
	# Las gomitas camaleón cambian de color con cada disparo.
	for row in grid:
		for v in row:
			if v != null and v.k == "cam":
				var idx := palette.find(v.c)
				v.c = palette[(idx + 1) % palette.size()]
	if drop_every > 0 and since_drop >= drop_every:
		top += RH
		since_drop = 0
		_shake = 0.3
		say("¡La plataforma baja!", Vector2(W / 2, top + 80))
	if mech.has("push") and shots % int(mech.push) == 0:
		push_row()
	if mech.has("meter") and meter >= mech.meter and not cur.has("sp"):
		meter = 0.0
		nxt = cur
		cur = {"sp": "sun"}
	if mech.has("streak") and streak >= int(mech.streak) and not cur.has("sp"):
		streak = 0
		nxt = cur
		cur = {"sp": "star"}
	var cs := colors()
	if not cs.is_empty():
		if not cur.has("sp") and not cur.c in cs:
			cur = pick()
		if not nxt.has("sp") and not nxt.c in cs:
			nxt = pick()
	while grid.size() > 0 and grid.back().all(func(v): return v == null):
		grid.pop_back()
	if levelmode:
		if goal_done():
			_win()
			return
	elif grid.is_empty():
		score += 500 * level
		say("¡Tablero limpio! +%d" % (500 * level), Vector2(W / 2, H / 2))
		Sfx.play("win")
		level += 1
		_regen = 1.4
		return
	_check_lose()


## Objetivo cumplido: lo que queda cae como bonificación.
func _win() -> void:
	won = true
	var bonus := 0
	for r in grid.size():
		for c in grid[r].size():
			var v = grid[r][c]
			if v != null:
				fx.append({"p": cell_pos(r, c), "v": Vector2(randf_range(-160, 160), randf_range(-420, -200)), "b": v, "g": true, "life": 2.0})
				bonus += 10
	grid = []
	score += bonus + 300 + 15 * maxi(0, par - shots)
	if hard:
		score = int(score * 1.5)
	happy_t = 2.0
	say("¡Nivel superado!", Vector2(W / 2, H / 2 - 80))
	Sfx.play("win")
	finished.emit(true)


func _rescue_fx(p: Vector2, v: Dictionary) -> void:
	fx.append({"p": p, "v": Vector2(randf_range(-60, 60), -520), "b": v, "life": 1.6})


## Segunda oportunidad (anuncio recompensado): quita las filas de abajo y sube la plataforma.
func revive() -> void:
	top = maxf(TOP0, top - RH * 2)
	var guard := 0
	while guard < 4 and grid.size() > 1:
		var low := -1
		for r in grid.size():
			if grid[r].any(func(v): return v != null):
				low = r
		if low < 1 or cell_pos(low, 0).y + R < DANGER - RH * 2.5:
			break
		for c in grid[low].size():
			if grid[low][c] != null:
				_burst(cell_pos(low, c), grid[low][c].c)
		grid.resize(low)
		guard += 1
	_drop_floating()
	since_drop = 0
	if mech.has("timer"):
		timer = float(mech.timer)
	over = false
	var cs := colors()
	if not cs.is_empty():
		if not cur.has("sp") and not cur.c in cs:
			cur = pick()
		if not nxt.has("sp") and not nxt.c in cs:
			nxt = pick()
	say("¡Otra oportunidad!", Vector2(W / 2, H / 2))
	Sfx.play("power")
	interactive = true


func _check_lose() -> void:
	if over:
		return
	for r in grid.size():
		if grid[r].any(func(v): return v != null) and cell_pos(r, 0).y + R > DANGER:
			over = true
			Sfx.play("lose")
			finished.emit(false)
			return


## Grupo del color del caramelo en (r, c). Los de dos colores se unen por cualquiera de los dos.
func flood(r: int, c: int) -> Array:
	var k: int = grid[r][c].c
	var seen := {Vector2i(r, c): true}
	var out := [Vector2i(r, c)]
	var q := [Vector2i(r, c)]
	while q.size() > 0:
		var a: Vector2i = q.pop_back()
		for n in nbrs(a.x, a.y):
			var v = getc(n.x, n.y)
			if LevelGen.colored(v) and v.f == 0 and (v.c == k or v.c2 == k) and not seen.has(n):
				seen[n] = true
				out.append(n)
				q.append(n)
	return out


func _drop_floating() -> int:
	var seen := {}
	var q := []
	if grid.size() > 0:
		for c in grid[0].size():
			if grid[0][c] != null:
				seen[Vector2i(0, c)] = true
				q.append(Vector2i(0, c))
	while q.size() > 0:
		var a: Vector2i = q.pop_back()
		for n in nbrs(a.x, a.y):
			if getc(n.x, n.y) != null and not seen.has(n):
				seen[n] = true
				q.append(n)
	var count := 0
	for r in grid.size():
		for c in grid[r].size():
			var v = grid[r][c]
			if v != null and not seen.has(Vector2i(r, c)):
				if v.k == "bear":
					rescued += 1
					_rescue_fx(cell_pos(r, c), v)
				else:
					fx.append({"p": cell_pos(r, c), "v": Vector2(randf_range(-120, 120), randf_range(-320, -160)), "b": v, "g": true, "life": 2.0})
				grid[r][c] = null
				count += 1
	return count


func push_row() -> void:
	parity = 1 - parity
	grid.insert(0, [])
	grid[0] = _gen_row(0, true)
	say("¡Nueva fila!", Vector2(W / 2, top + 120))
	_shake = 0.2
	_check_lose()


func _burst(p: Vector2, c: int) -> void:
	for i in 8:
		fx.append({"p": p, "v": Vector2.from_angle(TAU * i / 8) * 280, "c": c, "life": 0.35, "dot": true})
	fx.append({"p": p, "v": Vector2.ZERO, "c": c, "life": 0.2, "ring": true})


func say(s: String, p: Vector2) -> void:
	texts.append({"s": s, "p": p, "life": 1.0})


# --- entrada ---

func _unhandled_input(e: InputEvent) -> void:
	if not interactive or over or won:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p := to_local(e.position)
		if e.pressed:
			if p.distance_to(NEXT_POS) < 64 or p.distance_to(Chars.HELPER) < 60:
				swap()
				return
			if p.y < TOP0:
				return
			_aiming = true
			aim_at(p)
		elif _aiming:
			_aiming = false
			fire()
	elif e is InputEventMouseMotion:
		var p := to_local(e.position)
		if (_aiming or not DisplayServer.is_touchscreen_available()) and p.y < LAUNCH.y + 20:
			aim_at(p)


func _process(dt: float) -> void:
	step(dt)
	queue_redraw()


# --- dibujo ---

func _draw() -> void:
	var off := Vector2(randf_range(-6, 6), randf_range(-6, 6)) * (_shake / 0.3) if _shake > 0 else Vector2.ZERO
	draw_set_transform(off)
	Arts.bg(self, art, t)
	var left := drops_left()
	var wob := Vector2(sin(t * 42) * (3 - left) * 2.5, 0) if left > 0 and left <= 2 and not over else Vector2.ZERO
	draw_set_transform(off + wob)
	Arts.ceil_band(self, art, top)
	draw_dashed_line(Vector2(L, DANGER), Vector2(W - L, DANGER), Color(Catalog.c(art, "danger"), 0.55), 4, 14)
	for r in grid.size():
		for c in grid[r].size():
			if grid[r][c] != null:
				Arts.ball(self, art, cell_pos(r, c), R, grid[r][c])
	draw_set_transform(off)
	if not shooting and not over and not won and _regen <= 0.0:
		var g := Catalog.c(art, "guide")
		var pts := trace(angle, 10.0)
		for i in range(2, pts.size() - 1, 4):
			draw_circle(pts[i], 5, g)
	Arts.launcher(self, art)
	Chars.draw(self, art, self)
	if shooting:
		Arts.ball(self, art, shot_p, R, shot_b)
	else:
		Arts.ball(self, art, LAUNCH, R, cur)
	Arts.ball(self, art, NEXT_POS, R * 0.72, nxt)
	for f in fx:
		if f.has("b"):
			Arts.ball(self, art, f.p, R, f.b)
		elif f.has("dot"):
			var col := Catalog.pal(art, f.c) if f.c >= 0 else Color.WHITE
			draw_circle(f.p, 6, Color(col, clampf(f.life / 0.35, 0, 1)))
		else:
			var col := Catalog.pal(art, f.c) if f.c >= 0 else Color.WHITE
			draw_arc(f.p, R * (1.6 - f.life * 3), 0, TAU, 24, Color(col, f.life / 0.2), 6)
	draw_set_transform(Vector2.ZERO)
	_draw_hud()
	_draw_drop_pips(wob)
	var font := Catalog.font(art)
	for tx in texts:
		var a := clampf(tx.life * 2, 0, 1)
		var fs := int(40 * Catalog.fscale(art))
		draw_string_outline(font, tx.p + Vector2(-300, 0), tx.s, HORIZONTAL_ALIGNMENT_CENTER, 600, fs, 10, Color(0, 0, 0, 0.35 * a))
		draw_string(font, tx.p + Vector2(-300, 0), tx.s, HORIZONTAL_ALIGNMENT_CENTER, 600, fs, Color(1, 1, 1, a))
	Arts.post(self, art)


func next_pos() -> Vector2:
	return NEXT_POS


## Disparos que faltan para que baje la plataforma (0 si el modo no la baja).
func drops_left() -> int:
	return drop_every - since_drop if drop_every > 0 else 0


func _draw_drop_pips(wob: Vector2) -> void:
	if drop_every <= 0:
		return
	var left := drops_left()
	var warn := Catalog.c(art, "danger")
	var ink := Catalog.c(art, "hud")
	var w := drop_every * 22.0
	var x0 := W / 2 - w / 2 + 11
	var y := top - 16
	Arts.pill(self, Rect2(Vector2(x0 - 22, y - 13) + wob, Vector2(w + 22, 26)), Catalog.c(art, "hudbg"))
	for i in drop_every:
		var filled := i < since_drop
		var col := (warn if left <= 2 else ink) if filled else Color(ink, 0.25)
		draw_circle(Vector2(x0 + i * 22, y) + wob, 7, col)


func info_text() -> String:
	if mech.has("push"):
		return "Fila en %d" % (int(mech.push) - shots % int(mech.push))
	if mech.has("timer"):
		return "Fila en %d s" % ceili(timer)
	if levelmode:
		return "Nivel %d · difícil" % level if hard else "Nivel %d" % level
	return "Ronda %d" % level


func _draw_hud() -> void:
	var font := Catalog.font(art)
	var fsc := Catalog.fscale(art)
	var bg := Catalog.c(art, "hudbg")
	var ink := Catalog.c(art, "hud")
	Arts.pill(self, Rect2(16, 24, 240, 64), bg)
	draw_string(font, Vector2(40, 68), UI.fmt(score), HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * fsc), ink)
	var info := info_text()
	var isz := int(28 * fsc)
	var w := font.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, isz).x + 48
	Arts.pill(self, Rect2(W - 16 - w, 24, w, 64), bg)
	draw_string(font, Vector2(W - 16 - w + 24, 66), info, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, ink)
	# Indicador del modo, abajo a la derecha.
	var box := Rect2(LAUNCH.x + 112, LAUNCH.y + 16, 216, 64)
	Arts.pill(self, box, bg)
	var tsz := int(24 * fsc)
	var tx := box.position + Vector2(24, 40)
	if mech.has("meter"):
		draw_string(font, tx + Vector2(0, -10), "Frasco", HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, ink)
		draw_rect(Rect2(tx + Vector2(0, 2), Vector2(168, 10)), Color(0.5, 0.5, 0.5, 0.35))
		draw_rect(Rect2(tx + Vector2(0, 2), Vector2(168 * minf(1.0, meter / float(mech.meter)), 10)), Catalog.pal(art, 3))
	elif mech.has("streak"):
		draw_string(font, tx, "Racha", HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, ink)
		for i in int(mech.streak):
			var col := Color.html("#ffd35c") if i < streak else Color(0.5, 0.5, 0.5, 0.5)
			draw_colored_polygon(Arts.star_pts(box.position + Vector2(120 + i * 30, 32), 13, 5.5), col)
	elif levelmode:
		var g := "Quedan %d" % colored_left()
		if goal == "rescue":
			g = "Ositos %d/%d" % [rescued, bears_total]
		elif goal == "frost":
			g = "Glaseados %d" % frosted()
		draw_string(font, tx, g, HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, ink)
	else:
		draw_string(font, tx, "Récord %s" % UI.fmt(maxi(best, score)), HORIZONTAL_ALIGNMENT_LEFT, -1, tsz, ink)
	var lsz := int(20 * fsc)
	Arts.pill(self, Rect2(Chars.HELPER + Vector2(-60, 50), Vector2(120, 32)), bg)
	draw_string(font, Chars.HELPER + Vector2(-60, 73), "cambiar", HORIZONTAL_ALIGNMENT_CENTER, 120, lsz, ink)
