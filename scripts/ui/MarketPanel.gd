extends Control

signal trade_requested(station_id: String, commodity_id: String, quantity: int, is_buying: bool)

@onready var station_name_label: Label = $Header/StationName
@onready var commodity_list: VBoxContainer = $ScrollContainer/CommodityList
@onready var quantity_spinbox: SpinBox = $TradeControls/QtyRow/QuantitySpinBox
@onready var buy_button: Button = $TradeControls/BtnRow/BuyButton
@onready var sell_button: Button = $TradeControls/BtnRow/SellButton
@onready var selected_label: Label = $TradeControls/SelectedLabel

var current_station_id: String = ""
var selected_commodity: String = ""
var _commodity_rows: Dictionary = {}

func _ready() -> void:
	GameState.tick_occurred.connect(_refresh_prices)
	buy_button.pressed.connect(_on_buy_pressed)
	sell_button.pressed.connect(_on_sell_pressed)
	hide()

func open_station(station_id: String) -> void:
	current_station_id = station_id
	selected_commodity = ""
	_build_commodity_list()
	station_name_label.text = GameState.stations[station_id]["name"]
	show()

func _build_commodity_list() -> void:
	for child in commodity_list.get_children():
		child.queue_free()
	_commodity_rows.clear()

	for cid in DataLoader.commodities:
		var row = _make_commodity_row(cid)
		commodity_list.add_child(row)
		_commodity_rows[cid] = row

func _make_commodity_row(commodity_id: String) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 30)

	var name_lbl = Label.new()
	name_lbl.text = DataLoader.commodities[commodity_id]["name"].to_upper()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_lbl)

	var price_lbl = Label.new()
	price_lbl.name = "PriceLabel"
	price_lbl.custom_minimum_size = Vector2(80, 0)
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(price_lbl)

	var stock_lbl = Label.new()
	stock_lbl.name = "StockLabel"
	stock_lbl.custom_minimum_size = Vector2(70, 0)
	stock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(stock_lbl)

	var select_btn = Button.new()
	select_btn.text = "SELECT"
	select_btn.pressed.connect(_on_commodity_selected.bind(commodity_id))
	row.add_child(select_btn)

	_update_row(commodity_id, row)
	return row

func _update_row(commodity_id: String, row: HBoxContainer) -> void:
	var station = GameState.stations.get(current_station_id, {})
	var price = station.get("prices", {}).get(commodity_id, 0.0)
	var stock = station.get("inventory", {}).get(commodity_id, 0)

	row.get_node("PriceLabel").text = "CR %.1f" % price
	row.get_node("StockLabel").text = "%d units" % stock

func _refresh_prices(_tick: int) -> void:
	if not visible or current_station_id == "":
		return
	for cid in _commodity_rows:
		_update_row(cid, _commodity_rows[cid])

func _on_commodity_selected(commodity_id: String) -> void:
	selected_commodity = commodity_id
	var cdata = DataLoader.commodities[commodity_id]
	selected_label.text = ">> %s" % cdata["name"].to_upper()

func _on_buy_pressed() -> void:
	if selected_commodity == "" or current_station_id == "":
		return
	var qty = int(quantity_spinbox.value)
	var result = Economy.execute_trade(current_station_id, selected_commodity, qty, true)
	if result["ok"]:
		GameState.trade_completed.emit("player", selected_commodity, qty, -result["cost"])
	else:
		_show_error(result["error"])

func _on_sell_pressed() -> void:
	if selected_commodity == "" or current_station_id == "":
		return
	var qty = int(quantity_spinbox.value)
	var result = Economy.execute_trade(current_station_id, selected_commodity, qty, false)
	if result["ok"]:
		GameState.trade_completed.emit("player", selected_commodity, qty, result["revenue"])
	else:
		_show_error(result["error"])

func _show_error(msg: String) -> void:
	selected_label.text = "ERROR: %s" % msg.to_upper()
