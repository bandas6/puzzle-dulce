extends Control
## Pantalla de inicio: jugar niveles, modos y estilos que se desbloquean con puntos.

var main
var _toast: PanelContainer
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	Arts.bg(self, Save.art(), _t, size.y)


func _build() -> void:
	for ch in get_children():
		ch.queue_free()
	var art := Save.art()
	var ink := Catalog.c(art, "ink")
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 48)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	margin.add_child(col)

	# Barra superior: puntos y sonido.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	col.add_child(bar)
	var pts := UI.panel(art, 18)
	pts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pl := UI.label("%s puntos" % UI.fmt(Save.points()), 34, ink)
	pts.add_child(pl)
	bar.add_child(pts)
	var snd := UI.button("Sonido: " + ("sí" if Save.data.sound else "no"), 26, "soft")
	snd.custom_minimum_size.x = 220
	snd.pressed.connect(func():
		Save.data.sound = not Save.data.sound
		Save.save()
		snd.text = "Sonido: " + ("sí" if Save.data.sound else "no"))
	bar.add_child(snd)

	# Portada: escena con los personajes, título y botón de jugar.
	var hero := UI.panel(art, 0)
	col.add_child(hero)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hero.add_child(hv)
	hv.add_child(HeroScene.new(art))
	var hin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		hin.add_theme_constant_override("margin_" + side, 28)
	hv.add_child(hin)
	var hcol := VBoxContainer.new()
	hcol.add_theme_constant_override("separation", 14)
	hin.add_child(hcol)
	var title := UI.label("Dulcería", 84, ink)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hcol.add_child(title)
	var sub := UI.label("Junta 3 caramelos iguales, derrite los glaseados y no dejes que la plataforma te alcance.", 26, ink)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hcol.add_child(sub)
	var play := UI.button("Jugar nivel %d" % Save.level(), 44)
	play.custom_minimum_size.y = 104
	play.pressed.connect(func(): main.show_game("niveles", Save.level()))
	hcol.add_child(play)
	var lv := Save.level()
	var chl := UI.label("Capítulo %d: %s · nivel %d de %d" % [LevelGen.chapter_of(lv) + 1, LevelGen.chapter_name(LevelGen.chapter_of(lv)), LevelGen.pos_of(lv), LevelGen.PER], 26, ink)
	chl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hcol.add_child(chl)
	var prog := UI.label("%d estrellas · %d niveles superados" % [Save.total_stars(), Save.level() - 1], 24, Color(ink, 0.75))
	prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hcol.add_child(prog)
	if Save.level() > 1:
		var replay := UI.button("Repetir un nivel", 26, "ghost")
		replay.pressed.connect(_pick_level)
		hcol.add_child(replay)

	# Modos.
	var mp := UI.panel(art)
	col.add_child(mp)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 20)
	mp.add_child(mv)
	mv.add_child(UI.label("Modos", 48, ink))
	mv.add_child(UI.label("Se desbloquean con los puntos que ganas jugando.", 24, Color(ink, 0.75)))
	for id in Catalog.MODE_ORDER:
		if id == "niveles":
			continue
		mv.add_child(HSeparator.new())
		mv.add_child(_mode_row(id, art, ink))

	# Estilos.
	var sp := UI.panel(art)
	col.add_child(sp)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 20)
	sp.add_child(sv)
	sv.add_child(UI.label("Estilos de arte", 48, ink))
	sv.add_child(UI.label("Cambian caramelos, fondo y personajes en todo el juego.", 24, Color(ink, 0.75)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	sv.add_child(grid)
	for id in Catalog.ART_ORDER:
		grid.add_child(_art_card(id, art, ink))

	# Tienda y privacidad.
	var shop := UI.panel(art)
	col.add_child(shop)
	var shv := VBoxContainer.new()
	shv.add_theme_constant_override("separation", 16)
	shop.add_child(shv)
	shv.add_child(UI.label("Sin anuncios", 48, ink))
	shv.add_child(UI.label("Una sola compra quita los anuncios entre partidas. Los anuncios opcionales (seguir jugando, puntos x2) siguen disponibles.", 24, Color(ink, 0.8)))
	var noads := UI.button("Comprado" if Save.data.no_ads else "Quitar anuncios · " + Monetization.remove_ads_price, 32)
	noads.disabled = bool(Save.data.no_ads)
	noads.pressed.connect(func(): Monetization.buy_remove_ads(func(_ok): _build()))
	shv.add_child(noads)
	if Monetization.privacy_options_required:
		var pv := UI.button("Privacidad de anuncios", 28, "ghost")
		pv.pressed.connect(Monetization.show_privacy_options)
		shv.add_child(pv)
	if not (Monetization.ads_native or Monetization.billing_native):
		shv.add_child(UI.label("En la PC los anuncios y la compra son simulados; en Android son reales.", 22, Color(ink, 0.7)))
	if not Monetization.price_changed.is_connected(_on_store_change):
		Monetization.price_changed.connect(_on_store_change)
		Monetization.remove_ads_changed.connect(_on_store_change)

	_toast = UI.panel(art, 20)
	_toast.visible = false
	_toast.set_anchors_preset(PRESET_CENTER_TOP)
	_toast.position = Vector2(60, 30)
	_toast.custom_minimum_size = Vector2(600, 0)
	add_child(_toast)


func _on_store_change(_a = null) -> void:
	_build()


func _mode_row(id: String, art: String, ink: Color) -> Control:
	var m: Dictionary = Catalog.MODES[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label(m.name, 34, ink))
	info.add_child(UI.label(m.desc, 22, Color(ink, 0.8)))
	if Save.owns_mode(id) and Save.best(id) > 0:
		info.add_child(UI.label("Récord: %s" % UI.fmt(Save.best(id)), 22, Color(ink, 0.8)))
	row.add_child(info)
	var b: Button
	if Save.owns_mode(id):
		b = UI.button("Jugar", 30)
		b.pressed.connect(func(): main.show_game(id, 1))
	else:
		b = UI.button("%s pts" % UI.fmt(m.cost), 28, "ghost")
		b.pressed.connect(func(): _unlock("mode", id))
	b.custom_minimum_size.x = 200
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return row


func _art_card(id: String, art: String, ink: Color) -> Control:
	var a: Dictionary = Catalog.ARTS[id]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sel := id == art
	card.add_theme_stylebox_override("panel", UI.box(Color(ink, 0.06), 28, 12, Catalog.c(art, "accent") if sel else Color.TRANSPARENT, 5 if sel else 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(UI.ArtSwatch.new(id))
	var name_l := UI.label(a.name, 30, ink)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	var b: Button
	if sel:
		b = UI.button("En uso", 26, "soft")
		b.disabled = true
	elif Save.owns_art(id):
		b = UI.button("Usar", 26)
		b.pressed.connect(func():
			Save.data.art = id
			Save.save()
			_build())
	else:
		b = UI.button("%s pts" % UI.fmt(a.cost), 26, "ghost")
		b.pressed.connect(func(): _unlock("art", id))
	v.add_child(b)
	return card


func _unlock(kind: String, id: String) -> void:
	var item: Dictionary = (Catalog.ARTS if kind == "art" else Catalog.MODES)[id]
	if Save.unlock(kind, id):
		Sfx.play("coin")
		if kind == "art":
			Save.data.art = id
			Save.save()
		_build()
		_show_toast("¡%s desbloqueado!" % item.name)
	else:
		_show_toast("Te faltan %s puntos. Juega niveles para ganarlos." % UI.fmt(int(item.cost) - Save.points()))


func _show_toast(text: String) -> void:
	for ch in _toast.get_children():
		ch.queue_free()
	var l := UI.label(text, 28, Catalog.c(Save.art(), "ink"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(l)
	_toast.visible = true
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): _toast.visible = false)


func _pick_level() -> void:
	var art := Save.art()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.add_child(center)
	var p := UI.panel(art)
	p.custom_minimum_size = Vector2(620, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(UI.label("Elige un nivel", 40, Catalog.c(art, "ink")))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for n in range(maxi(1, Save.level() - 19), Save.level() + 1):
		var b := UI.button(str(n), 28, "soft" if n < Save.level() else "main")
		b.custom_minimum_size = Vector2(104, 80)
		b.pressed.connect(func(): main.show_game("niveles", n))
		g.add_child(b)
	var close := UI.button("Cerrar", 28, "ghost")
	close.pressed.connect(dim.queue_free)
	v.add_child(close)


## Portada dibujada: la tapa con caramelos y los dos personajes contentos.
class HeroScene extends Control:
	var art := "caramelo"
	var t := 0.0

	func _init(p_art: String) -> void:
		art = p_art
		clip_contents = true
		custom_minimum_size = Vector2(0, 300)

	func _process(dt: float) -> void:
		t += dt
		queue_redraw()

	func _draw() -> void:
		var s := size.x / 720.0
		draw_set_transform(Vector2.ZERO, 0, Vector2(s, s))
		Arts.bg(self, art, t, size.y / s)
		Arts.ceil_band(self, art, 50)
		for i in 8:
			Arts.ball(self, art, Vector2(80 + i * 80, 90), 40, {"c": i % 5, "f": i == 5})
		for i in 7:
			Arts.ball(self, art, Vector2(120 + i * 80, 159), 40, {"c": (i + 2) % 5, "f": false})
		var look: Array = Chars.LOOK[art]
		Chars._body(self, art, Vector2(250, 250 + sin(t * 3) * 4), look[0], "happy", t, Vector2.UP, 1.0)
		Chars._body(self, art, Vector2(470, 256 + sin(t * 3 + 1) * 4), look[1], "happy", t + 1, Vector2.UP, 0.8)
		Arts.ball(self, art, Vector2(360, 230), 40, {"c": 3})
