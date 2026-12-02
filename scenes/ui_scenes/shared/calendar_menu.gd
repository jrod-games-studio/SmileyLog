extends Control

@onready var date_node = get_node("MarginContainer/HBoxContainer")
@onready var date_card = get_node("MarginContainer/HBoxContainer/DateCard")

@onready var sep = get_node("Sep1")

@onready var space_l = get_node("MarginContainer/HBoxContainer/space1")
@onready var space_r = get_node("MarginContainer/HBoxContainer/space4")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_style()
	Data.init_current_date_time()
	_update_date()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _set_style():
	sep.color = Data.color_sep1
	for b in [$MarginContainer/HBoxContainer/ButtonLeft, $MarginContainer/HBoxContainer/ButtonRight]:
		UI.style_button(b, "card", 40)
	UI.set_button_icon($MarginContainer/HBoxContainer/ButtonLeft, "arrow_left", "<", 60)
	UI.set_button_icon($MarginContainer/HBoxContainer/ButtonRight, "arrow_right", ">", 60)
	space_l.custom_minimum_size = Vector2(Data.margin_side, 0)
	space_r.custom_minimum_size = Vector2(Data.margin_side, 0)


func _update_date():
	date_card.set_date(Data.weekday, str(Data.datetime["day"]) + " " + Data.month_name, Data.year)


func _on_button_left_pressed() -> void:
	Data.day_offset -= 1
	Data.update_date_variables(Data.get_date_offset(Data.day_offset))
	_update_date()
	_refresh()


func _on_button_right_pressed() -> void:
	Data.day_offset += 1
	Data.update_date_variables(Data.get_date_offset(Data.day_offset))
	_update_date()
	_refresh()


func _refresh():
	Data.node_main.refresh_all()
	if Data.node_chart != null:
		Data.node_chart.on_date_changed()
	if Data.menu == 1:
		Data.node_log.show_log1_log2()
	if Data.menu == 2:
		Data.node_chart.show_log1_log2()


func _on_date_card_pressed() -> void:
	CalendarOverlay.open(Data.year_month_day, go_to_day)


## Jump to a given day (key "YYYYMMDD"), used by the calendar overlay
func go_to_day(key: String) -> void:
	Data.day_offset = int(round(float(Store.unix_from_key(key) - Store.unix_from_key(Store.today_key())) / Store.DAY))
	Data.update_date_variables(Data.get_date_offset(Data.day_offset))
	_update_date()
	_refresh()
