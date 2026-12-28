extends Control
## Tab 2b: the day as a 24 h pie (D) or one 24 h row per day (W/M/Y/All),
## plus statistics: how often and how long each activity appeared.

const RANGES := [["d", "D"], ["w", "W"], ["m", "M"], ["y", "Y"], ["all", "All"]]
static var sel_range := "d"

var is_up2date = false
var _built_version := -1  # Store.version the page was drawn from (data saved in another tab -> redraw)
var body: VBoxContainer
var scroll: ScrollContainer
var rows: DayRowsChart
var popup: PanelContainer


func _ready() -> void:
	var root := UI.vbox(24)
	var m := UI.margin(root, Data.margin_side, 30, Data.margin_side, 0)
	add_child(m)
	UI.full_rect(m)
	root.add_child(UI.segmented(RANGES, sel_range, func(k):
		sel_range = k
		_rebuild()))
	scroll = UI.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = UI.vbox(28)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)


func activate():
	self.show()
	if not is_up2date or _built_version != Store.version:
		Data.node_log.log2.load_data(Data.year_month_day)
		_rebuild()
		is_up2date = true
		_built_version = Store.version


func _rebuild() -> void:
	for c in body.get_children():
		c.queue_free()
	rows = null
	popup = null
	scroll.scroll_vertical = 0
	var keys := Store.range_keys(Data.year_month_day, sel_range)
	UI.add_hint(body, "chart2", "🕒 Your timeline: one day as a clock (D) or many days as rows (W, M, Y). The summary shows how often and how long each activity happened.")
	if sel_range == "d":
		var pie = preload("res://scenes/ui_scenes/chart/log2/pie_chart.tscn").instantiate()
		pie.custom_minimum_size = Vector2(min(1000.0, UI.view_width() - 80.0), 760)
		pie.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		body.add_child(pie)
		pie.set_day(Data.year_month_day)
		_add_day_notes(Data.year_month_day)
	else:
		var card := UI.panel(Data.color_sep2, 40, 20)
		rows = DayRowsChart.new()
		card.add_child(rows)
		body.add_child(card)
		rows.set_days(keys)
		rows.span_tapped.connect(_on_span_tapped)
		var hint := UI.dim_label("Tap a colored block to see what happened  ·  ● = note", 28)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(hint)
	body.add_child(_stats_card(keys))
	body.add_child(UI.spacer(0, 120))


# ------------------------------------------------------------------ popup
var _pop_box: VBoxContainer


func _on_span_tapped(key: String, span: Dictionary) -> void:
	if key == "":
		if popup != null and is_instance_valid(popup):
			popup.queue_free()
		popup = null
		return
	if popup == null or not is_instance_valid(popup):
		popup = UI.panel(Data.color_field, 30, 24)
		popup.mouse_filter = Control.MOUSE_FILTER_STOP
		_pop_box = UI.vbox(10)
		popup.add_child(_pop_box)
		rows.add_child(popup)
		popup.gui_input.connect(func(ev):
			if UI.is_release(ev):
				rows.selected_key = ""
				rows.queue_redraw()
				_on_span_tapped("", {}))
	for c in _pop_box.get_children():
		_pop_box.remove_child(c)
		c.queue_free()
	var head := UI.hbox(12)
	head.add_child(UI.label("%s %s" % [Store.weekday_name(key), Store.pretty_date(key)], 32, Data.color_area if Store.is_weekend(key) else Data.color_font))
	head.add_child(UI.expander())
	head.add_child(UI.label("%s – %s" % [_hhmm(span.from), _hhmm(span.to)], 32))
	head.add_child(UI.dim_label("(%s)" % _dur(span.to - span.from), 28))
	_pop_box.add_child(head)
	for id in span.ids:
		_pop_box.add_child(_activity_line(id, ""))
	if str(span.get("note", "")) != "":
		var nl := UI.label(str(span.note), 32)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size.x = min(760.0, rows.size.x - 60.0)
		_pop_box.add_child(UI.margin(nl, 0, 8, 0, 0))
	popup.reset_size()
	var ps := popup.get_combined_minimum_size()
	var i := rows.keys.find(key)
	var y := rows.row_y(i) + rows.row_h + 12
	if y + ps.y > rows.size.y:
		y = rows.row_y(i) - ps.y - 12
	popup.position = Vector2(clamp(rows.bar_x((span.from + span.to) * 0.5) - ps.x * 0.5, 0.0, max(0.0, rows.size.x - ps.x)), max(0.0, y))


## Day view: the notes of the time spans under the clock
func _add_day_notes(key: String) -> void:
	var spans := Store.day_spans(key).filter(func(sp): return sp.note != "")
	if spans.is_empty():
		return
	var card := UI.panel(Data.color_sep2, 40, 26)
	var v := UI.vbox(22)
	v.add_child(UI.label("Notes", 38))
	for sp in spans:
		var item := UI.vbox(4)
		var head := UI.hbox(10)
		head.add_child(UI.label("🕒 %s–%s" % [_hhmm(sp.from), _hhmm(sp.to)], 28, Data.color_area))
		var names := []
		for id in sp.ids:
			if Data.set2.has(id):
				names.append(UI.split_entry(Data.set2[id])[1])
		var al := UI.label(", ".join(names), 28, Data.color_font_dim)
		al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		al.clip_text = true
		al.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		head.add_child(al)
		item.add_child(head)
		var t := UI.label(sp.note, 33)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_child(t)
		v.add_child(item)
	card.add_child(v)
	body.add_child(card)


func _activity_line(id: String, right_text: String) -> Control:
	var h := UI.hbox(16)
	var dot := ColorRect.new()
	dot.color = DayRowsChart.activity_color(id)
	dot.custom_minimum_size = Vector2(28, 28)
	var dc := CenterContainer.new()
	dc.add_child(dot)
	h.add_child(dc)
	var a = Data.set2.get(id, {"label": "#" + id})
	var l := UI.label(str(a.label), 34)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	h.add_child(l)
	if right_text != "":
		h.add_child(UI.label(right_text, 32))
	return h


static func _hhmm(minutes: int) -> String:
	if minutes >= 1440:
		return "24:00"
	return "%02d:%02d" % [minutes / 60, minutes % 60]


static func _dur(minutes: int) -> String:
	return "%d:%02d h" % [minutes / 60, minutes % 60]


# ------------------------------------------------------------------ statistics
static func compute_stats(keys: Array) -> Dictionary:
	var out := {}
	for k in keys:
		var seen := {}
		for s in Store.day_spans(k):
			var in_span := {}
			for id in s.ids:
				if not out.has(id):
					out[id] = {"count": 0, "minutes": 0, "days": 0}
				out[id].count += 1  # every entry counts (e.g. 2 cigarettes)
				if not in_span.has(id):  # ...but the time span only once
					in_span[id] = true
					out[id].minutes += s.to - s.from
				if not seen.has(id):
					seen[id] = true
					out[id].days += 1
	return out


func _stats_card(keys: Array) -> Control:
	var stats := compute_stats(keys)
	var card := UI.panel(Data.color_sep2, 40, 32)
	var v := UI.vbox(18)
	card.add_child(v)
	var title := UI.hbox(10)
	var tl := UI.label("Summary", 40)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(tl)
	var period := Store.pretty_date(keys[0]) if keys.size() == 1 else "%s – %s" % [Store.pretty_date(keys[0]), Store.pretty_date(keys[-1])]
	title.add_child(UI.dim_label(period, 28))
	v.add_child(title)
	if stats.is_empty():
		v.add_child(UI.dim_label("Nothing logged in this period", 32))
		return card
	var head := UI.hbox(10)
	var hl := UI.dim_label("", 26)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	for t in ["times", "total", "Ø / day" if keys.size() > 1 else ""]:
		if t == "":
			continue
		var l := UI.dim_label(t, 26)
		l.custom_minimum_size.x = 150
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		head.add_child(l)
	v.add_child(head)
	var ids := stats.keys()
	ids.sort_custom(func(a, b): return stats[a].minutes > stats[b].minutes)
	for id in ids:
		var row := _activity_line(id, "")
		for t in [str(stats[id].count) + "×", _dur(stats[id].minutes).trim_suffix(" h"), _dur(int(round(float(stats[id].minutes) / keys.size()))).trim_suffix(" h") if keys.size() > 1 else ""]:
			if t == "":
				continue
			var l := UI.label(t, 30)
			l.custom_minimum_size.x = 150
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(l)
		v.add_child(row)
	return card
