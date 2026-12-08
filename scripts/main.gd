extends Control
## Cambia entre la pantalla de inicio y la de juego.

const HomeScreen := preload("res://scripts/home.gd")
const GameScreen := preload("res://scripts/game.gd")

var screen: Control
var _toast_layer: CanvasLayer


func _ready() -> void:
	Monetization.notice.connect(toast)
	if "--autoplay" in OS.get_cmdline_user_args():
		add_child(load("res://tests/autoplay.gd").new())
		return
	show_home()


func _swap(c: Control) -> void:
	if screen:
		screen.queue_free()
	screen = c
	add_child(c)


func show_home() -> void:
	var h := HomeScreen.new()
	h.main = self
	_swap(h)


func show_game(mode: String, level: int) -> void:
	var g := GameScreen.new()
	g.main = self
	_swap(g)
	g.start(mode, level)


## Aviso breve arriba de la pantalla (por ejemplo, "no hay anuncios disponibles").
func toast(text: String) -> void:
	if _toast_layer:
		_toast_layer.queue_free()
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 60
	add_child(_toast_layer)
	var p := UI.panel(Save.art(), 20)
	p.position = Vector2(60, 140)
	p.custom_minimum_size = Vector2(600, 0)
	var l := UI.label(text, 28, Catalog.c(Save.art(), "ink"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	_toast_layer.add_child(p)
	var layer := _toast_layer
	var tw := p.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): if is_instance_valid(layer): layer.queue_free())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if Monetization.busy:
			return
		if screen is GameScreen:
			screen._pause()
		else:
			get_tree().quit()
