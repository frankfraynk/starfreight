extends Node

const SAVE_PATH = "user://savegame.json"
const SAVE_VERSION = 1

func save() -> bool:
	var data = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_unix_time_from_system(),
		"player_balance": GameState.player_balance,
		"player_ships": GameState.player_ships,
		"stations": _serialize_stations(),
		"tick": GameState.tick,
		"game_time_days": GameState.game_time_days,
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open save file for writing")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true

func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var text = file.get_as_text()
	file.close()
	var data = JSON.parse_string(text)
	if data == null:
		push_error("SaveManager: corrupt save file")
		return false

	GameState.player_balance = data.get("player_balance", GameState.player_balance)
	GameState.player_ships = data.get("player_ships", GameState.player_ships)
	GameState.tick = data.get("tick", 0)
	GameState.game_time_days = data.get("game_time_days", 0.0)
	_deserialize_stations(data.get("stations", {}))
	GameState.balance_changed.emit(GameState.player_balance)
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
	DirAccess.remove_absolute(SAVE_PATH)

func _serialize_stations() -> Dictionary:
	var out = {}
	for sid in GameState.stations:
		var s = GameState.stations[sid]
		out[sid] = {
			"inventory": s["inventory"].duplicate(),
			"prices": s["prices"].duplicate(),
		}
	return out

func _deserialize_stations(data: Dictionary) -> void:
	for sid in data:
		if GameState.stations.has(sid):
			GameState.stations[sid]["inventory"] = data[sid].get("inventory", {})
			GameState.stations[sid]["prices"] = data[sid].get("prices", {})
