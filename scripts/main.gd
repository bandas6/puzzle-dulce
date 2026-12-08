extends Control
## Cambia entre la pantalla de inicio y la de juego.

const HomeScreen := preload("res://scripts/home.gd")
const GameScreen := preload("res://scripts/game.gd")

var screen: Control


func _ready() -> void:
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen is GameScreen:
			screen._pause()
		else:
			get_tree().quit()
