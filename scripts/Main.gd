extends Node

const AITraderScript = preload("res://scripts/entities/AITrader.gd")

@onready var star_map: Node2D = $StarMap
@onready var market_panel: Control = $UI/MarketPanel
@onready var hud: Control = $UI/HUD
@onready var save_label: Label = $UI/SaveLabel

var _ai_traders: Array = []

func _ready() -> void:
	_init_ai_traders()
	GameState.tick_occurred.connect(_on_tick)
	star_map.station_clicked.connect(_on_station_clicked)

	if SaveManager.has_save():
		SaveManager.load_save()

func _init_ai_traders() -> void:
	var ai_cfg = DataLoader.balance.get("ai_traders", {})
	var count = ai_cfg.get("count", 3)
	var starting_balance = ai_cfg.get("starting_balance", 20000.0)
	var classes = DataLoader.ship_classes.keys()

	for i in count:
		var trader = AITraderScript.new()
		trader.setup("ai_%d" % i, starting_balance, classes[i % classes.size()])
		add_child(trader)
		_ai_traders.append(trader)

func _on_tick(tick: int) -> void:
	for trader in _ai_traders:
		trader.on_tick(tick)

	if tick % 20 == 0:
		SaveManager.save()
		_flash_save_label()

func _on_station_clicked(station_id: String) -> void:
	market_panel.open_station(station_id)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		market_panel.hide()

func _flash_save_label() -> void:
	save_label.text = "GAME SAVED"
	save_label.modulate.a = 1.0
	var tween = create_tween()
	tween.tween_property(save_label, "modulate:a", 0.0, 2.0)
