class_name CalendarOverlay
extends RefCounted
## Month calendar shown on top of the app when the date card is tapped.
## Each day shows two marks: left = daily features (🙂), right = timeline (🕒)
##   red cross = nothing entered, orange tick = partly, green tick = complete.

var year := 2026
var month := 1
var selected_key := ""
var on_pick: Callable
var content: VBoxContainer
var title_label: Label
var grid: GridContainer
var active_ids := []


static func open(selected: String, cb: Callable) -> CalendarOverlay:
	var c := CalendarOverlay.new()
	c.selected_key = selected
	c.on_pick = cb
	c.year = int(selected.substr(0, 4))
	c.month = int(selected.substr(4, 2))
	c._build()
	return c


func _build() -> void:
	active_ids = Store.set1_ids_sorted(Data.set1, true)
	content = UI.open_modal("", true, 0.94)
	content.set_meta("calendar", self)  # keep this object alive while the modal exists

	# --- header: ‹ Month Year ›  [Today]
	var head := UI.hbox(8)
	var prev := UI.button("‹", "ghost", 60, Vector2(110, 110))
	UI.set_button_icon(prev, "arrow_left", "‹", 52)
	prev.pressed.connect(func(): _shift_month(-1))
	var next := UI.button("›", "ghost", 60, Vector2(110, 110))
	UI.set_button_icon(next, "arrow_right", "›", 52)
	next.pressed.connect(func(): _shift_month(1))
	title_label = UI.label("", 46, null, HORIZONTAL_ALIGNMENT_CENTER)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.mouse_filter = Control.MOUSE_FILTER_STOP
	title_label.gui_input.connect(func(ev): if UI.is_release(ev): _open_year_picker())
	head.add_child(prev)
	head.add_child(title_label)
	head.add_child(next)
	content.add_child(head)

	# --- weekday header
	var wd := GridContainer.new()
	wd.columns = 7
	wd.add_theme_constant_override("h_separation", 8)
	for i in 7:
		var l := UI.label(UI.WEEKDAYS[i], 30, Data.color_area if i >= 5 else Data.color_font_dim, HORIZONTAL_ALIGNMENT_CENTER)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wd.add_child(l)
	content.add_child(wd)

	grid = GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)

	# --- legend + today button
	var legend := UI.hbox(10)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	for item in [[0, "nothing"], [1, "partly"], [2, "complete"]]:
		legend.add_child(StatusMark.new(item[0], 30))
		legend.add_child(UI.dim_label(TranslationServer.translate(item[1]) + "   ", 28))
	content.add_child(legend)
	var legend2 := UI.dim_label("Left mark 🙂 daily check-in  ·  right mark 🕒 timeline", 28)
	legend2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(legend2)

	var today := UI.button("Go to today", "field", 36)
	today.pressed.connect(func(): _pick(Store.today_key()))
	content.add_child(today)
	_fill()


func _shift_month(d: int) -> void:
	month += d
	if month < 1:
		month = 12
		year -= 1
	elif month > 12:
		month = 1
		year += 1
	_fill()


func _fill() -> void:
	title_label.text = "%s %d" % [TranslationServer.translate(UI.MONTHS_LONG[month - 1]), year]
	for c in grid.get_children():
		c.queue_free()
	var first_key := "%04d%02d01" % [year, month]
	var lead := Store.weekday_idx(first_key)
	for i in lead:
		grid.add_child(UI.spacer(0, 0))
	var today_key := Store.today_key()
	for day in range(1, Store.days_in_month(year, month) + 1):
		var key := "%04d%02d%02d" % [year, month, day]
		grid.add_child(_day_cell(key, day, today_key))


func _day_cell(key: String, day: int, today_key: String) -> Control:
	var future := key > today_key
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 132)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	var bg: Color = Data.color_weekend if Store.is_weekend(key) else Data.color_sep1
	if future:
		bg = Color(bg, 0.4)
	UI.style_button(b, "chip", 26)
	var sb := UI.box(bg, 26, 5 if key == selected_key else 0, Data.color_area)
	sb.set_content_margin_all(4)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	var v := UI.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var col: Color = Data.color_area if key == today_key else (Data.color_font_dim if future else Data.color_font)
	var num := UI.label(str(day), 38, col, HORIZONTAL_ALIGNMENT_CENTER)
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(num)
	var marks := UI.hbox(2)
	marks.alignment = BoxContainer.ALIGNMENT_CENTER
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not future:
		marks.add_child(StatusMark.new(Store.log1_status(key, active_ids), 30))
		marks.add_child(StatusMark.new(Store.log2_status(key), 30))
	else:
		marks.add_child(UI.spacer(0, 30))
	v.add_child(marks)
	b.add_child(v)
	b.pressed.connect(func(): _pick(key))
	return b


func _open_year_picker() -> void:
	for c in grid.get_children():
		c.queue_free()
	title_label.text = "Choose year"
	var first := Store.earliest_key()
	var y0 := int(first.substr(0, 4)) if first != "" else year
	var y1 := int(Store.today_key().substr(0, 4))
	y0 = min(y0, year)
	for y in range(y1, y0 - 1, -1):
		var b := UI.button(str(y), "chip_on" if y == year else "chip", 34, Vector2(0, 110))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			year = y
			_fill())
		grid.add_child(b)


func _pick(key: String) -> void:
	UI.close_modal(content)
	if on_pick.is_valid():
		on_pick.call(key)
