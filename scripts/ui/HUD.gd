extends Control

@onready var balance_label: Label = $TopBar/BalanceLabel
@onready var tick_label: Label = $TopBar/TickLabel
@onready var day_label: Label = $TopBar/DayLabel
@onready var status_label: Label = $TopBar/StatusLabel

func _ready() -> void:
	GameState.balance_changed.connect(_on_balance_changed)
	GameState.tick_occurred.connect(_on_tick)
	GameState.trade_completed.connect(_on_trade_completed)
	_on_balance_changed(GameState.player_balance)

func _on_balance_changed(new_balance: float) -> void:
	balance_label.text = "CR %s" % _format_credits(new_balance)

func _on_tick(tick_number: int) -> void:
	tick_label.text = "T:%04d" % tick_number
	day_label.text = "DAY %.1f" % GameState.game_time_days

func _on_trade_completed(_ship_id: String, commodity: String, quantity: int, profit: float) -> void:
	var sign_str = "+" if profit >= 0 else ""
	status_label.text = "TRADE: %dx %s  %sCR %.0f" % [quantity, commodity.to_upper(), sign_str, profit]

func _format_credits(amount: float) -> String:
	if amount >= 1_000_000:
		return "%.2fM" % (amount / 1_000_000.0)
	if amount >= 1_000:
		return "%.1fK" % (amount / 1_000.0)
	return "%.0f" % amount
