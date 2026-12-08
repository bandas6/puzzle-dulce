extends Node
## Prueba automática: un bot juega cada modo, se prueban los desbloqueos y, con SHOT_DIR, saca capturas.
## Uso: godot --headless --path . -- --autoplay

var main


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func bot_angle(b: Board) -> float:
	var best_a := -PI / 2
	var best_v := -1.0
	for i in 61:
		var a := -PI + 0.17 + i * (PI - 0.34) / 60.0
		var pts := b.trace(a, 10.0)
		if pts.is_empty():
			continue
		var cell := b.find_cell(pts[pts.size() - 1])
		var v := 0.0
		if b.cur.has("sp"):
			v = 1.0
		else:
			v = b.group_if(cell, int(b.cur.c)) + randf() * 0.5
			v -= cell.x * 0.05
		if v > best_v:
			best_v = v
			best_a = a
	return best_a


func play(b: Board, max_shots: int = 150) -> int:
	var n := 0
	while not b.over and not b.won and n < max_shots:
		while b._regen > 0.0:
			b.step(0.1)
		b.angle = bot_angle(b)
		b.fire()
		var k := 0
		while b.shooting and k < 600:
			b.step(1.0 / 60.0)
			k += 1
		b.step(0.3 if b.mech.has("timer") else 0.05)
		n += 1
	return n


func _debug_level(lvl: int) -> void:
	var b := Board.new()
	b.setup({}, "caramelo", lvl, true)
	print(b.spec.shape, " paleta=", b.spec.palette)
	var n := 0
	while not b.over and not b.won and n < 60:
		b.angle = bot_angle(b)
		b.fire()
		var k := 0
		while b.shooting and k < 600:
			b.step(1.0 / 60.0)
			k += 1
		if k >= 600:
			print("ATASCADO ", b.shot_p)
		b.step(0.05)
		n += 1
		if n <= 5 or n % 20 == 0:
			var desc := []
			for r in b.grid.size():
				var line := ""
				for v in b.grid[r]:
					line += "." if v == null else (v.k.substr(0, 1) if v.k != "" else str(v.c)) + ("f" if v.f > 0 else "")
				desc.append(line)
			print(n, " quedan=", b.colored_left(), " pts=", b.score, " top=", int(b.top), " cur=", b.cur, " ang=", snappedf(b.angle, 0.01), " ", desc)
	print("fin over=", b.over, " won=", b.won)


func _run() -> void:
	if OS.has_environment("DEBUG_LEVEL"):
		_debug_level(int(OS.get_environment("DEBUG_LEVEL")))
		get_tree().quit()
		return
	var ok := true
	Save.data = Save.fresh()
	seed(42)
	for mode in Catalog.MODE_ORDER:
		var b := Board.new()
		b.interactive = false
		add_child(b)
		b.set_process(false)
		b.setup(Catalog.MODES[mode].mech, "caramelo", 1, mode == "niveles", 99)
		var n := play(b)
		print("RONDA %s puntos=%d disparos=%d bajadas=%d resultado=%s" % [mode, b.score, n, int((b.top - Board.TOP0) / Board.RH), "gana" if b.won else ("pierde" if b.over else "sigue")])
		if b.score <= 0:
			ok = false
		b.queue_free()
	# Niveles: validez de los primeros 7 capítulos.
	var bad := 0
	for ch in 7:
		var shapes := {}
		for pos in range(1, 16):
			var n := ch * 15 + pos
			var sp := LevelGen.build(n)
			if shapes.has(sp.shape):
				print("NIVEL %d repite forma %s en el capítulo" % [n, sp.shape])
				bad += 1
			shapes[sp.shape] = true
			var tb := Board.new()
			tb.setup({}, "caramelo", n, true)
			var reach := {}
			var q := []
			for c in tb.grid[0].size():
				if tb.grid[0][c] != null:
					reach[Vector2i(0, c)] = true
					q.append(Vector2i(0, c))
			while q.size() > 0:
				var cc: Vector2i = q.pop_back()
				for nb in tb.nbrs(cc.x, cc.y):
					if tb.getc(nb.x, nb.y) != null and not reach.has(nb):
						reach[nb] = true
						q.append(nb)
			var total := 0
			for r in tb.grid.size():
				for c in tb.grid[r].size():
					if tb.grid[r][c] != null:
						total += 1
			var why := ""
			if reach.size() != total:
				why += " sueltos=%d" % (total - reach.size())
			if tb.colored_left() < 6:
				why += " pocos_caramelos"
			if sp.goal == "rescue" and sp.bears < 1:
				why += " sin_ositos"
			if sp.goal == "frost" and sp.frost < 1:
				why += " sin_glaseados"
			if tb.cell_pos(tb.grid.size() - 1, 0).y + Board.R > Board.DANGER - Board.RH * 2:
				why += " muy_largo"
			if why != "":
				print("NIVEL %d (%s) inválido:%s" % [n, sp.shape, why])
				bad += 1
			tb.free()
	if bad == 0:
		print("NIVELES OK (105 revisados)")
	else:
		ok = false
	var wins := 0
	var tried := 0
	for lvl in [1, 2, 3, 4, 5, 8, 11, 13, 16, 20, 25, 31, 38, 46, 53, 61, 68, 76, 90, 100]:
		var b := Board.new()
		b.interactive = false
		add_child(b)
		b.set_process(false)
		b.setup({}, "caramelo", lvl, true)
		var sp: Dictionary = b.spec
		var n := play(b)
		print("NIVEL %d cap%d %s/%s meta=%s%s colores=%d baja_cada=%d -> %s en %d disparos (par %d), %d puntos" % [lvl, sp.ch + 1, sp.shape, sp.pattern, sp.goal, " difícil" if sp.hard else (" fácil" if sp.easy else ""), sp.nc, sp.drop, "gana" if b.won else "pierde", n, b.par, b.score])
		wins += int(b.won)
		tried += 1
		b.queue_free()
	print("El bot ganó %d de %d niveles" % [wins, tried])
	if wins < tried / 2:
		print("AVISO: el bot ganó pocos niveles")
	# Desbloqueos.
	Save.data = Save.fresh()
	Save.data.points = 5000
	var u1 := Save.unlock("mode", "marea")
	var u2 := Save.unlock("art", "jardin")
	var u3 := Save.unlock("art", "pixel")
	if u1 and u2 and not u3 and Save.points() == 1500 and Save.owns_mode("marea") and Save.owns_art("jardin"):
		print("DESBLOQUEO OK")
	else:
		print("DESBLOQUEO FALLÓ %s %s %s %d" % [u1, u2, u3, Save.points()])
		ok = false
	# Segunda oportunidad: la plataforma llega abajo y el anuncio la sube.
	var rb := Board.new()
	rb.interactive = false
	add_child(rb)
	rb.set_process(false)
	rb.setup({}, "caramelo", 6, true)
	while not rb.over:
		rb.top += Board.RH
		rb._check_lose()
	rb.revive()
	var low := 0.0
	for r in rb.grid.size():
		if rb.grid[r].any(func(v): return v != null):
			low = rb.cell_pos(r, 0).y
	if not rb.over and low + Board.R < Board.DANGER and not rb.grid.is_empty():
		print("REVIVIR OK")
	else:
		print("REVIVIR FALLÓ over=%s bajo=%.0f" % [rb.over, low])
		ok = false
	rb.queue_free()
	# Anuncios y compra simulados (en la PC no hay plugins).
	var got := [false]
	await Monetization.show_rewarded(func(): got[0] = true)
	Save.data.plays = 2
	var inter := [false]
	await Monetization.maybe_interstitial(func(): inter[0] = true)
	if got[0] and inter[0] and int(Save.data.ads) == 2 and not Monetization.busy:
		print("ANUNCIOS OK")
	else:
		print("ANUNCIOS FALLÓ %s %s %d" % [got[0], inter[0], int(Save.data.ads)])
		ok = false
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await _shots(dir)
	Save.data = Save.fresh()
	print("AUTOPLAY OK" if ok else "AUTOPLAY FALLÓ")
	get_tree().quit()


func _snap(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _shots(dir: String) -> void:
	Save.data = Save.fresh()
	Save.data.points = 3200
	Save.data.level = 4
	Save.data.arts = ["caramelo", "noche"]
	Save.data.modes = ["niveles", "marea"]
	Save.data.best = {"marea": 2310}
	main.show_home()
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/inicio.png")
	main.screen.get_child(0).scroll_vertical = 900
	await _snap(dir + "/inicio_abajo.png")
	for art in Catalog.ART_ORDER:
		Save.data.art = art
		main.show_game("niveles" if art != "pixel" else "reloj", 4)
		var b: Board = main.screen.board
		b.set_process(false)
		for i in 5:
			b.angle = bot_angle(b)
			b.fire()
			while b.shooting:
				b.step(1.0 / 60.0)
		b.step(0.5)
		b.angle = -PI / 2 - 0.3
		b.queue_redraw()
		await _snap("%s/juego_%s.png" % [dir, art])
	Save.data.art = "caramelo"
	Save.data.level = 1
	for lvl in [3, 8, 12, 16, 22, 33, 47, 52, 64, 79]:
		main.show_game("niveles", lvl)
		main.screen.board.set_process(false)
		main.screen.board.queue_redraw()
		await _snap("%s/nivel_%03d.png" % [dir, lvl])
	Save.data.level = 16
	main.show_game("niveles", 16)
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/capitulo.png")
	main.show_game("niveles", 3)
	var g = main.screen
	g.board.set_process(false)
	g.board.score = 1840
	g.board.shots = 9
	g.board.won = true
	g._on_finished(true)
	await get_tree().create_timer(1.3).timeout
	await _snap(dir + "/ganar.png")
	main.show_game("niveles", 5)
	var g2 = main.screen
	g2.board.set_process(false)
	g2.board.score = 760
	g2.board.over = true
	g2._on_finished(false)
	await get_tree().create_timer(1.3).timeout
	await _snap(dir + "/perder.png")
	main.show_home()
	await get_tree().create_timer(0.3).timeout
	main.screen.get_child(0).scroll_vertical = 5000
	await _snap(dir + "/tienda.png")
