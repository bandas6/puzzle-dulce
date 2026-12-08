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


func _run() -> void:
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
	var wins := 0
	for lvl in [1, 2, 3, 5, 8, 12, 20]:
		var b := Board.new()
		b.interactive = false
		add_child(b)
		b.set_process(false)
		b.setup({}, "caramelo", lvl, true)
		var n := play(b)
		var spec := Catalog.level_spec(lvl)
		print("NIVEL %d filas=%d colores=%d glaseado=%.2f baja_cada=%d -> %s en %d disparos (par %d), %d puntos" % [lvl, spec.rows, spec.nc, spec.frost, spec.drop, "gana" if b.won else "pierde", n, b.par, b.score])
		wins += int(b.won)
		b.queue_free()
	if wins < 4:
		print("AVISO: el bot ganó pocos niveles (%d)" % wins)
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
