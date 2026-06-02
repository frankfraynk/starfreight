extends Node

func process_tick(stations: Dictionary, tick: int) -> void:
	_produce_goods(stations)
	_consume_goods(stations)
	_update_prices(stations)

func _produce_goods(stations: Dictionary) -> void:
	for station_id in stations:
		var s = stations[station_id]
		for prod in s.get("produces", []):
			var cid = prod["commodity"]
			var max_stock = prod.get("max_stock", 999)
			var current = s["inventory"].get(cid, 0)
			if current >= max_stock:
				continue

			if cid == "metal":
				var ore_needed = prod.get("ore_per_metal", 2) * prod["units_per_tick"]
				var ore_available = s["inventory"].get("ore", 0)
				if ore_available < ore_needed:
					continue
				s["inventory"]["ore"] = ore_available - ore_needed
				s["inventory"][cid] = min(current + prod["units_per_tick"], max_stock)

			elif cid == "components":
				var metal_needed = prod.get("metal_per_component", 3) * prod["units_per_tick"]
				var metal_available = s["inventory"].get("metal", 0)
				if metal_available < metal_needed:
					continue
				s["inventory"]["metal"] = metal_available - metal_needed
				s["inventory"][cid] = min(current + prod["units_per_tick"], max_stock)

			else:
				s["inventory"][cid] = min(current + prod["units_per_tick"], max_stock)

func _consume_goods(stations: Dictionary) -> void:
	for station_id in stations:
		var s = stations[station_id]
		for cons in s.get("consumes", []):
			var cid = cons["commodity"]
			var current = s["inventory"].get(cid, 0)
			var consumed = min(cons["units_per_tick"], current)
			s["inventory"][cid] = current - consumed

func _update_prices(stations: Dictionary) -> void:
	var eco = DataLoader.balance.get("economy", {})
	var floor_mult: float = eco.get("price_floor_multiplier", 0.3)
	var ceil_mult: float = eco.get("price_ceiling_multiplier", 3.5)
	var supply_pressure: float = eco.get("supply_pressure_per_unit", 0.005)
	var demand_pressure: float = eco.get("demand_pressure_per_unit", 0.005)
	var recovery: float = eco.get("price_recovery_rate", 0.02)
	var volatility: float = eco.get("market_volatility", 0.015)

	for station_id in stations:
		var s = stations[station_id]
		for commodity_id in DataLoader.commodities:
			var base = DataLoader.commodities[commodity_id]["base_price"]
			var current_price: float = s["prices"].get(commodity_id, base)
			var stock: int = s["inventory"].get(commodity_id, 0)

			var sensitivity: float = s.get("price_sensitivity", 1.0)
			var max_stock = _get_max_stock(s, commodity_id)

			var stock_ratio = float(stock) / max(max_stock, 1)
			var pressure = (stock_ratio - 0.5) * supply_pressure * sensitivity * 100.0

			var noise = (randf() - 0.5) * volatility * base
			if s.get("is_free_market", false):
				noise *= 2.0

			var new_price = current_price - pressure + noise
			new_price = lerp(new_price, base, recovery)
			new_price = clamp(new_price, base * floor_mult, base * ceil_mult)
			s["prices"][commodity_id] = snappedf(new_price, 0.01)

func _get_max_stock(station: Dictionary, commodity_id: String) -> int:
	for prod in station.get("produces", []):
		if prod["commodity"] == commodity_id:
			return prod.get("max_stock", 100)
	for cons in station.get("consumes", []):
		if cons["commodity"] == commodity_id:
			return cons.get("max_stock", 100)
	return 50

func execute_trade(
	station_id: String,
	commodity_id: String,
	quantity: int,
	is_buying: bool
) -> Dictionary:
	var s = GameState.stations.get(station_id, {})
	if s.is_empty():
		return { "ok": false, "error": "station not found" }

	var price = s["prices"].get(commodity_id, 0.0)
	var total_cost = price * quantity

	if is_buying:
		var stock = s["inventory"].get(commodity_id, 0)
		if stock < quantity:
			return { "ok": false, "error": "insufficient stock" }
		if not GameState.deduct_balance(total_cost):
			return { "ok": false, "error": "insufficient funds" }
		s["inventory"][commodity_id] = stock - quantity
		s["prices"][commodity_id] = price * (1.0 + DataLoader.get_balance("economy", "supply_pressure_per_unit") * quantity)
		return { "ok": true, "cost": total_cost, "price_per_unit": price }
	else:
		var stock = s["inventory"].get(commodity_id, 0)
		s["inventory"][commodity_id] = stock + quantity
		GameState.add_balance(total_cost)
		s["prices"][commodity_id] = price * (1.0 - DataLoader.get_balance("economy", "supply_pressure_per_unit") * quantity)
		return { "ok": true, "revenue": total_cost, "price_per_unit": price }
