extends Control
## Pantalla de juego: el tablero, el botón de pausa y las ventanas de fin de partida.

var main
var mode := "niveles"
var level := 1
var board: Board
var _popup: Control
var _t := 0.0
var _awarded := 0
var _revived := false
var _doubled := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func start(p_mode: String, p_level: int) -> void:
	mode = p_mode
	level = p_level
	board = Board.new()
	add_child(board)
	board.setup(Catalog.MODES[mode].mech, Save.art(), level, mode == "niveles")
	board.best = Save.best(mode)
	board.finished.connect(_on_finished)
	var pause := UI.button("Pausa", 26, "soft")
	pause.custom_minimum_size = Vector2(150, 64)
	pause.size = pause.custom_minimum_size
	pause.position = Vector2(285, 24)
	pause.pressed.connect(_pause)
	board.add_child(pause)
	_layout()
	resized.connect(_layout)
	_intro.call_deferred()


## Al empezar: tarjeta de capítulo (y de los ositos la primera vez) o un aviso con el objetivo.
func _intro() -> void:
	if mode != "niveles":
		main.toast(Catalog.MODES[mode].desc)
		return
	var sp: Dictionary = board.spec
	var first_time := level >= Save.level()
	var head := "Nivel %d · %s" % [level, LevelGen.SHAPE_NAMES[sp.shape]]
	if first_time and (sp.pos == 1 or level == 8):
		var kind: String = sp.new_kind if sp.pos == 1 else "bear"
		board.set_process(false)
		board.interactive = false
		var v := _open_popup()
		var ink := Catalog.c(Save.art(), "ink")
		if sp.pos == 1:
			var sub := UI.label("Capítulo %d" % (sp.ch + 1), 26, Color(ink, 0.75))
			sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(sub)
			v.add_child(_title(LevelGen.chapter_name(sp.ch)))
		else:
			v.add_child(_title("¡Ositos de goma!"))
		if kind != "":
			v.add_child(KindSample.new(Save.art(), kind))
			var kn := UI.label(LevelGen.KIND_NAMES[kind], 30, ink)
			kn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(kn)
		var txt := LevelGen.chapter_intro(sp.ch) if sp.pos == 1 else "Están atrapados en burbujas. No se revientan: corta lo que los sostiene para que caigan."
		var body := UI.label(txt, 26, ink)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(body)
		var g := UI.label(head + "\n" + LevelGen.goal_text(sp), 28, Catalog.c(Save.art(), "accent"))
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(g)
		_btn(v, "¡A jugar!", "main", func():
			_close_popup()
			board.set_process(true)
			board.interactive = true)
		return
	var extra := "\n¡Nivel difícil! Puntos x1,5" if sp.hard else ""
	main.toast(head + "\n" + LevelGen.goal_text(sp) + extra)


func _layout() -> void:
	if board:
		board.position.y = maxf(0.0, (size.y - Board.H) / 2.0)
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	if size.y > Board.H + 1:
		queue_redraw()


func _draw() -> void:
	if size.y > Board.H + 1:
		Arts.bg(self, Save.art(), _t, size.y)


func _pause() -> void:
	if _popup or board.over or board.won or Monetization.busy:
		return
	board.set_process(false)
	board.interactive = false
	var v := _open_popup()
	v.add_child(_title("Pausa"))
	_btn(v, "Continuar", "main", func():
		_close_popup()
		board.set_process(true)
		board.interactive = true)
	_btn(v, "Reiniciar", "soft", func(): main.show_game(mode, level))
	_btn(v, "Menú", "ghost", func(): main.show_home())


func _on_finished(win: bool) -> void:
	board.interactive = false
	var score := board.score
	Save.add_points(score - _awarded)
	_awarded = score
	var stars := 0
	var record := false
	if mode == "niveles" and win:
		stars = 1 + int(board.shots <= board.par) + int(board.shots <= int(board.par * 0.75))
		Save.finish_level(level, stars)
	elif mode != "niveles":
		record = Save.record_best(mode, score)
	await get_tree().create_timer(1.0).timeout
	var ink := Catalog.c(Save.art(), "ink")
	var v := _open_popup()
	if mode == "niveles":
		v.add_child(_title("¡Nivel %d superado!" % level if win else "¡La plataforma llegó abajo!"))
	else:
		v.add_child(_title("Fin de partida"))
	if win:
		v.add_child(UI.StarRow.new(stars, 44))
		if board.hard:
			var hl := UI.label("Nivel difícil: puntos x1,5", 26, Catalog.c(Save.art(), "accent"))
			hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(hl)
	var big := UI.label("%s puntos" % UI.fmt(score), 56, ink)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	if record:
		var rl := UI.label("¡Nuevo récord!", 32, Catalog.c(Save.art(), "accent"))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(rl)
	var hint := UI.label(_unlock_hint(), 24, Color(ink, 0.8))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	if not win and not _revived:
		_btn(v, "Ver anuncio: seguir jugando", "main", _ad_revive)
	if not _doubled and score > 0:
		var dbl := UI.button("Ver anuncio: puntos x2", 30, "soft")
		dbl.pressed.connect(func():
			dbl.disabled = true
			Monetization.show_rewarded(func():
				_doubled = true
				Save.add_points(score)
				Save.log_event("recompensa", "puntos x2")
				big.text = "%s puntos x2" % UI.fmt(score)
				hint.text = _unlock_hint()
				dbl.text = "¡Puntos duplicados!"
				Sfx.play("coin"),
			func(): dbl.disabled = false))
		v.add_child(dbl)
	if mode == "niveles" and win:
		_btn(v, "Siguiente nivel", "main", func(): _leave(func(): main.show_game("niveles", level + 1)))
	else:
		_btn(v, "Otra vez", "soft", func(): _leave(func(): main.show_game(mode, level)))
	_btn(v, "Menú", "ghost", func(): _leave(func(): main.show_home()))


## Segunda oportunidad: anuncio recompensado y la partida sigue donde estaba.
func _ad_revive() -> void:
	_close_popup()
	Monetization.show_rewarded(func():
		_revived = true
		Save.log_event("recompensa", "seguir jugando")
		board.revive(),
	func(): _on_finished(false))


## Al salir de una partida terminada: cuenta la partida y, si toca, muestra el anuncio entre partidas.
func _leave(go: Callable) -> void:
	if Monetization.busy:
		return
	_close_popup()
	Save.count_play()
	Monetization.maybe_interstitial(go)


## Qué se puede desbloquear ahora o cuánto falta para lo siguiente.
func _unlock_hint() -> String:
	var pts := Save.points()
	var best_name := ""
	var best_cost := 1 << 30
	for pair in [["mode", Catalog.MODES], ["art", Catalog.ARTS]]:
		for id in pair[1]:
			var owned := Save.owns_mode(id) if pair[0] == "mode" else Save.owns_art(id)
			if not owned and int(pair[1][id].cost) < best_cost:
				best_cost = int(pair[1][id].cost)
				best_name = pair[1][id].name
	var s := "Tienes %s puntos." % UI.fmt(pts)
	if best_name == "":
		return s
	if pts >= best_cost:
		return s + " ¡Ya puedes desbloquear %s en el menú!" % best_name
	return s + " Te faltan %s para %s." % [UI.fmt(best_cost - pts), best_name]


func _open_popup() -> VBoxContainer:
	_close_popup()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	_popup = dim
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.add_child(center)
	var p := UI.panel(Save.art(), 36)
	p.custom_minimum_size = Vector2(600, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	p.scale = Vector2(0.85, 0.85)
	p.pivot_offset = Vector2(300, 200)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return v


func _close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null


func _title(text: String) -> Label:
	var l := UI.label(text, 48, Catalog.c(Save.art(), "ink"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _btn(v: VBoxContainer, text: String, kind: String, cb: Callable) -> void:
	var b := UI.button(text, 34, kind)
	b.pressed.connect(cb)
	v.add_child(b)


## Muestra de un obstáculo entre dos caramelos normales.
class KindSample extends Control:
	var art := "caramelo"
	var kind := ""

	func _init(p_art: String, p_kind: String) -> void:
		art = p_art
		kind = p_kind
		custom_minimum_size = Vector2(0, 120)

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var samples := {"frost": {"c": 0, "f": 1}, "block": {"k": "block"}, "bomb": {"k": "bomb"},
			"c2": {"c": 0, "c2": 3}, "frost2": {"c": 1, "f": 2}, "cam": {"c": 3, "k": "cam"}, "bear": {"k": "bear"}}
		var mid := Vector2(size.x / 2, size.y / 2)
		Arts.ball(self, art, mid + Vector2(-96, 0), 40, {"c": 0})
		Arts.ball(self, art, mid, 46, samples.get(kind, {"c": 2}))
		Arts.ball(self, art, mid + Vector2(96, 0), 40, {"c": 3})
