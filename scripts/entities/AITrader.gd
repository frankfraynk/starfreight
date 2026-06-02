class_name AITrader
extends Node

var trader_id: String = ""
var balance: float = 0.0
var ship: Dictionary = {}
var _ticks_until_trade: int = 0

func setup(id: String, starting_balance: float, ship_class: String) -> void:
	trader_id = id
	balance = starting_balance
	var sc = DataLoader.ship_classes.get(ship_class, DataLoader.ship_classes.values()[0])
	ship = {
		"id": id + "_ship",
		"class": ship_class,
		"cargo_capacity": sc["cargo_capacity"],
		"cargo": {},
		"cargo_used": 0,
		"current_station": DataLoader.stations[randi() % DataLoader.stations.size()]["id"],
	}

func on_tick(tick: int) -> void:
	var interval = int(DataLoader.get_balance("ai_traders", "trade_interval_ticks"))
	_ticks_until_trade -= 1
	if _ticks_until_trade > 0:
		return
	_ticks_until_trade = interval

	var competence: float = DataLoader.get_balance("ai_traders", "competence")
	if randf() > competence:
		return

	_find_and_execute_trade()

func _find_and_execute_trade() -> void:
	var best_profit = -INF
	var best_buy_station = ""
	var best_sell_station = ""
	var best_commodity = ""
	var best_qty = 0

	for commodity_id in DataLoader.commodities:
		for buy_sid in GameState.stations:
			var buy_price = GameState.get_station_price(buy_sid, commodity_id)
			var buy_stock = GameState.stations[buy_sid]["inventory"].get(commodity_id, 0)
			if buy_stock <= 0:
				continue

			for sell_sid in GameState.stations:
				if sell_sid == buy_sid:
					continue
				var sell_price = GameState.get_station_price(sell_sid, commodity_id)
				if sell_price <= buy_price:
					continue

				var qty = min(buy_stock, int(balance / max(buy_price, 1)))
				qty = min(qty, ship["cargo_capacity"] - ship["cargo_used"])
				if qty <= 0:
					continue

				var profit = (sell_price - buy_price) * qty
				if profit > best_profit:
					best_profit = profit
					best_buy_station = buy_sid
					best_sell_station = sell_sid
					best_commodity = commodity_id
					best_qty = qty

	if best_profit <= 0 or best_qty == 0:
		return

	var buy_price = GameState.get_station_price(best_buy_station, best_commodity)
	var total_cost = buy_price * best_qty
	if balance < total_cost:
		return

	var buy_station = GameState.stations[best_buy_station]
	buy_station["inventory"][best_commodity] = buy_station["inventory"].get(best_commodity, 0) - best_qty
	buy_station["prices"][best_commodity] *= 1.0 + 0.005 * best_qty
	balance -= total_cost

	var sell_price = GameState.get_station_price(best_sell_station, best_commodity)
	var revenue = sell_price * best_qty
	var sell_station = GameState.stations[best_sell_station]
	sell_station["inventory"][best_commodity] = sell_station["inventory"].get(best_commodity, 0) + best_qty
	sell_station["prices"][best_commodity] *= 1.0 - 0.005 * best_qty
	balance += revenue
