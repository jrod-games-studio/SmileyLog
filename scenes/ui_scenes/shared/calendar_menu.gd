extends Control

@onready var date_node = get_node("MarginContainer/HBoxContainer")
@onready var date_card = get_node("MarginContainer/HBoxContainer/DateCard")

@onready var sep = get_node("Sep1")

@onready var space_l = get_node("MarginContainer/HBoxContainer/space1")
@onready var space_r = get_node("MarginContainer/HBoxContainer/space4")

# Called when the node enters the scene tree for the first time.
var _press_x := 0.0
var _swiped := false


var strip: DateStrip


func _ready() -> void:
	_set_style()
	Data.init_current_date_time()
	# swipeable day cards replace the arrows and the single date card
	$MarginContainer.hide()
	# the strip always has its "Extra large" size: make the top area tall enough
	get_parent().custom_minimum_size.y = 280.0 * DateStrip.size_factor()
	strip = DateStrip.new()
	add_child(strip)
	move_child(strip, 0)
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.offset_top = 4
	strip.offset_bottom = -12
	strip.day_committed.connect(_on_strip_committed)
	strip.center_tapped.connect(func(): CalendarOverlay.open(Data.year_month_day, go_to_day))
	strip.jump_to(Data.day_offset)
	_update_date()
	# the date card fills the space between the arrows
	date_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date_card.custom_minimum_size.y = 150
	for n in ["MarginContainer/HBoxContainer/space2", "MarginContainer/HBoxContainer/space3"]:
		get_node(n).size_flags_horizontal = Control.SIZE_FILL
		get_node(n).custom_minimum_size.x = 16
	$MarginContainer/HBoxContainer/ButtonRight.size_flags_horizontal = Control.SIZE_SHRINK_END
	date_card.gui_input.connect(_on_card_input)


## swipe left / right on the date card = next / previous day
func _on_card_input(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_press_x = ev.position.x
		_swiped = false
	elif UI.is_release(ev):
		var dx: float = ev.position.x - _press_x
		if abs(dx) > 110:
			_swiped = true
			if dx > 0:
				_on_button_left_pressed()
			else:
				_on_button_right_pressed()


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


const WEEKDAYS_LONG := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


func _update_date():
	if strip != null and strip.committed != Data.day_offset:
		strip.jump_to(Data.day_offset)
	elif strip != null:
		strip.queue_redraw()
	var key: String = Data.year_month_day
	var off: int = Data.day_offset
	var rel := ""
	if off == 0:
		rel = tr("Today")
	elif off == -1:
		rel = tr("Yesterday")
	elif off == 1:
		rel = tr("Tomorrow")
	elif off < 0:
		rel = tr("%d days ago") % -off
	else:
		rel = tr("In %d days") % off
	var main := "%s, %d %s" % [tr(WEEKDAYS_LONG[Store.weekday_idx(key)]), int(key.substr(6, 2)), tr(UI.MONTHS_LONG[int(key.substr(4, 2)) - 1])]
	var yr := key.substr(0, 4) if key.substr(0, 4) != Store.today_key().substr(0, 4) else ""
	date_card.set_date(rel, main, yr)


func _on_strip_committed(offset: int) -> void:
	if offset == Data.day_offset:
		return
	Data.day_offset = offset
	Data.update_date_variables(Data.get_date_offset(Data.day_offset))
	_update_date()
	_refresh()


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
	UndoToast.dismiss()
	Data.node_main.refresh_all()
	if Data.node_chart != null:
		Data.node_chart.on_date_changed()
	if Data.menu == 1:
		Data.node_log.show_log1_log2()
	if Data.menu == 2:
		Data.node_chart.show_log1_log2()


func _on_date_card_pressed() -> void:
	if _swiped:
		_swiped = false
		return
	CalendarOverlay.open(Data.year_month_day, go_to_day)


## Jump to a given day (key "YYYYMMDD"), used by the calendar overlay
func go_to_day(key: String) -> void:
	Data.day_offset = int(round(float(Store.unix_from_key(key) - Store.unix_from_key(Store.today_key())) / Store.DAY))
	Data.update_date_variables(Data.get_date_offset(Data.day_offset))
	_update_date()
	_refresh()
