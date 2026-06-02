extends Node

signal balance_changed(new_balance: float)
signal tick_occurred(tick_number: int)
signal ship_arrived(ship_id: String, station_id: String)
signal trade_completed(ship_id: String, commodity: String, quantity: int, profit: float)

var player_balance: float = 0.0
var player_ships: Array[Dictionary] = []
var stations: Dictionary = {}
var tick: int = 0
var game_time_days: float = 0.0

var _tick_timer: float = 0.0

func _ready() -> void:
	_init_from_data()

func _init_from_data() -> void:
	player_balance = DataLoader.get_balance("player", "starting_balance")

	for station_data in DataLoader.stations:
		stations[station_data["id"]] = _build_station(station_data)

	for ship_def in DataLoader.player_starting_ships:
		var sc = DataLoader.ship_classes[ship_def["class"]]
		player_ships.append({
			"id": "player_ship_%d" % player_ships.size(),
			"name": ship_def.get("name", sc["name"]),
			"class": ship_def["class"],
			"owner": "player",
			"position": Vector2.ZERO,
			"target_station": "",
			"cargo": {},
			"cargo_used": 0,
			"state": "idle",
			"route": null,
			"travel_progress": 0.0,
			"fuel": DataLoader.get_balance("player", "starting_fuel"),
		})

func _build_station(data: Dictionary) -> Dictionary:
	var s = data.duplicate(true)
	s["inventory"] = {}
	for commodity_id in data.get("starting_stock", {}):
		s["inventory"][commodity_id] = data["starting_stock"][commodity_id]
	s["prices"] = {}
	for c in DataLoader.commodities.values():
		s["prices"][c["id"]] = c["base_price"]
	return s

func _process(delta: float) -> void:
	_tick_timer += delta
	var tick_interval: float = DataLoader.get_balance("economy", "tick_interval_seconds", 3.0)
	if _tick_timer >= tick_interval:
		_tick_timer -= tick_interval
		_do_tick()

func _do_tick() -> void:
	tick += 1
	game_time_days += 0.25
	Economy.process_tick(stations, tick)
	tick_occurred.emit(tick)

func add_balance(amount: float) -> void:
	player_balance += amount
	balance_changed.emit(player_balance)

func deduct_balance(amount: float) -> bool:
	if player_balance < amount:
		return false
	player_balance -= amount
	balance_changed.emit(player_balance)
	return true

func get_station(id: String) -> Dictionary:
	return stations.get(id, {})

func get_station_price(station_id: String, commodity_id: String) -> float:
	return stations.get(station_id, {}).get("prices", {}).get(commodity_id, 0.0)
