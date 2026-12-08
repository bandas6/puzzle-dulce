extends Node
## Guardado del progreso (autoload Save): puntos para gastar, niveles, récords y desbloqueos.

const PATH := "user://dulceria.json"
var data := {}


func _ready() -> void:
	load_data()


func fresh() -> Dictionary:
	return {"points": 0, "level": 1, "stars": {}, "best": {}, "arts": ["caramelo"],
		"modes": ["niveles"], "art": "caramelo", "sound": true,
		"no_ads": false, "plays": 0, "ads": 0, "log": []}


func load_data() -> void:
	data = fresh()
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			for k in d:
				data[k] = d[k]
	if not owns_art(art()):
		data.art = "caramelo"


func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func reset() -> void:
	data = fresh()
	save()


func points() -> int:
	return int(data.points)


func add_points(n: int) -> void:
	data.points = points() + n
	save()


func art() -> String:
	return str(data.art)


func level() -> int:
	return int(data.level)


func owns_art(id: String) -> bool:
	return id in data.arts


func owns_mode(id: String) -> bool:
	return id in data.modes


## Gasta puntos y desbloquea. Devuelve false si no alcanzan.
func unlock(kind: String, id: String) -> bool:
	var list: Array = data.arts if kind == "art" else data.modes
	if id in list:
		return true
	var cost: int = (Catalog.ARTS if kind == "art" else Catalog.MODES)[id].cost
	if points() < cost:
		return false
	data.points = points() - cost
	list.append(id)
	save()
	return true


func best(mode: String) -> int:
	return int(data.best.get(mode, 0))


func record_best(mode: String, s: int) -> bool:
	if s > best(mode):
		data.best[mode] = s
		save()
		return true
	return false


func stars(lvl: int) -> int:
	return int(data.stars.get(str(lvl), 0))


func total_stars() -> int:
	var t := 0
	for k in data.stars:
		t += int(data.stars[k])
	return t


## Cuenta partidas terminadas (para espaciar los anuncios entre partidas).
func count_play() -> void:
	data.plays = int(data.plays) + 1
	save()


## Registro corto de eventos (anuncios, compras) para revisar en pruebas.
func log_event(e: String, d: String = "") -> void:
	var t := Time.get_time_string_from_system().substr(0, 5)
	data.log.push_front({"t": t, "e": e, "d": d})
	if data.log.size() > 12:
		data.log.resize(12)
	save()
	print("[evento] ", e, " ", d)


func finish_level(lvl: int, st: int) -> void:
	data.stars[str(lvl)] = maxi(stars(lvl), st)
	data.level = maxi(level(), lvl + 1)
	save()
