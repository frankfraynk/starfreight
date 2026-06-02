extends Node2D

signal station_clicked(station_id: String)

const STATION_RADIUS = 14.0
const LABEL_OFFSET = Vector2(18, -8)

var _station_positions: Dictionary = {}

func _ready() -> void:
	GameState.tick_occurred.connect(_on_tick)
	_build_map()

func _build_map() -> void:
	for station_data in DataLoader.stations:
		var pos = Vector2(station_data["position"]["x"], station_data["position"]["y"])
		_station_positions[station_data["id"]] = pos
	queue_redraw()

func _draw() -> void:
	_draw_connections()
	_draw_stations()

func _draw_connections() -> void:
	var station_ids = _station_positions.keys()
	for i in station_ids.size():
		for j in range(i + 1, station_ids.size()):
			var a = _station_positions[station_ids[i]]
			var b = _station_positions[station_ids[j]]
			draw_line(a, b, Color(0.2, 0.4, 0.3, 0.4), 1.0)

func _draw_stations() -> void:
	for station_id in _station_positions:
		var pos = _station_positions[station_id]
		var station = GameState.stations.get(station_id, {})
		var is_free_market = station.get("is_free_market", false)

		var color = Color(0.2, 0.9, 0.5) if not is_free_market else Color(0.9, 0.7, 0.2)
		draw_circle(pos, STATION_RADIUS, color)
		draw_arc(pos, STATION_RADIUS + 3, 0, TAU, 32, color * Color(1,1,1,0.3), 1.0)

		var name_str = station.get("name", station_id).to_upper()
		draw_string(
			ThemeDB.fallback_font,
			pos + LABEL_OFFSET,
			name_str,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1, 11,
			Color(0.7, 1.0, 0.8)
		)

func _on_tick(_tick: int) -> void:
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local_pos = get_local_mouse_position()
		for station_id in _station_positions:
			if local_pos.distance_to(_station_positions[station_id]) <= STATION_RADIUS + 6:
				station_clicked.emit(station_id)
				get_viewport().set_input_as_handled()
				break
