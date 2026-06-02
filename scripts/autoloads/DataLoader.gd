extends Node

var commodities: Dictionary = {}
var stations: Array = []
var ship_classes: Dictionary = {}
var player_starting_ships: Array = []
var balance: Dictionary = {}

func _ready() -> void:
	_load_all()

func _load_all() -> void:
	var raw_commodities = _load_json("res://data/commodities.json")
	for c in raw_commodities.get("commodities", []):
		commodities[c["id"]] = c

	var raw_stations = _load_json("res://data/stations.json")
	stations = raw_stations.get("stations", [])

	var raw_ships = _load_json("res://data/ships.json")
	for s in raw_ships.get("ship_classes", []):
		ship_classes[s["id"]] = s
	player_starting_ships = raw_ships.get("player_starting_ships", [])

	balance = _load_json("res://data/balance.json")

func _load_json(path: String) -> Dictionary:
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DataLoader: could not open %s" % path)
		return {}
	var text = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed == null:
		push_error("DataLoader: failed to parse %s" % path)
		return {}
	return parsed

func get_balance(key: String, subkey: String = "", default: Variant = null) -> Variant:
	if subkey == "":
		return balance.get(key, default)
	return balance.get(key, {}).get(subkey, default)
