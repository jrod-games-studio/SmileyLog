extends Control
## Tab 2a: history of one daily feature (bars / curve) or a list of all notes.
## The range always ends at the day selected in the calendar.

const NOTES_KEY := "__notes__"
const RANGES := [["w", "W"], ["m", "M"], ["y", "Y"], ["all", "All"]]

static var sel_feature := ""
static var sel_range := "w"

var is_up2date = false
var dropdown: Button
var dropdown_items: Array = []  # [id, text] for the picker
var body: VBoxContainer
var scroll: ScrollContainer
var chart: FeatureChart
var popup: PanelContainer


func _ready() -> void:
	var root := UI.vbox(24)
	var m := UI.margin(root, Data.margin_side, 30, Data.margin_side, 0)
	add_child(m)
	UI.full_rect(m)

	dropdown = UI.dropdown_button("", 40)
	dropdown.pressed.connect(func(): UI.pick("Show", dropdown_items, sel_feature, _on_pick))
	root.add_child(dropdown)
	root.add_child(UI.segmented(RANGES, sel_range, func(k):
		sel_range = k
		_rebuild_body()))

	scroll = UI.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = UI.vbox(24)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)


func activate():
	self.show()
	if not is_up2date:
		Data.node_log.log1.load_data(Data.year_month_day)
		_fill_dropdown()
		_rebuild_body()
		is_up2date = true


func _fill_dropdown() -> void:
	dropdown_items.clear()
	var active := Store.set1_ids_sorted(Data.set1, true)
	var all_ids := Store.set1_ids_sorted(Data.set1, false)
	dropdown_items.append([NOTES_KEY, "📝  All text notes"])
	dropdown_items.append([null, "Features"])
	for id in active:
		dropdown_items.append([id, Data.set1[id].label])
	var hidden := all_ids.filter(func(i): return not (i in active))
	if not hidden.is_empty():
		dropdown_items.append([null, "Hidden features"])
		for id in hidden:
			dropdown_items.append([id, Data.set1[id].label])
	if sel_feature == "" or not (sel_feature in all_ids or sel_feature == NOTES_KEY):
		sel_feature = active[0] if not active.is_empty() else NOTES_KEY
	_update_dropdown_text()


func _update_dropdown_text() -> void:
	for it in dropdown_items:
		if it[0] == sel_feature:
			UI.set_dropdown_text(dropdown, str(it[1]))


func _on_pick(id) -> void:
	sel_feature = id
	_update_dropdown_text()
	_rebuild_body()


func _rebuild_body() -> void:
	for c in body.get_children():
		c.queue_free()
	chart = null
	popup = null
	scroll.scroll_vertical = 0
	var keys := Store.range_keys(Data.year_month_day, sel_range)
	if sel_feature == NOTES_KEY:
		_build_notes_list(keys, Store.set1_ids_sorted(Data.set1, false), true)
	else:
		_build_feature(keys)


# ------------------------------------------------------------------ feature chart
func _build_feature(keys: Array) -> void:
	var f: Dictionary = Data.set1[sel_feature]
	var values := []
	var notes := []
	var s := 0.0
	var n := 0
	var lo = null
	var hi = null
	for k in keys:
		var day := Store.log1_day(k)
		var e = day.get(sel_feature, {})
		var v = null
		var note := ""
		if typeof(e) == TYPE_DICTIONARY:
			v = Store.display_value(f, e.get("v"))
			note = str(e.get("n", ""))
		values.append(v)
		notes.append(note)
		if v != null:
			s += v
			n += 1
			lo = v if lo == null else min(lo, v)
			hi = v if hi == null else max(hi, v)

	var card := UI.panel(Data.color_sep2, 40, 20)
	var cv := UI.vbox(8)
	card.add_child(cv)
	var title := UI.hbox(10)
	var name_l := UI.label(f.label, 40)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.clip_text = true
	title.add_child(name_l)
	title.add_child(UI.dim_label("%s – %s" % [Store.pretty_date(keys[0]), Store.pretty_date(keys[-1])], 28))
	cv.add_child(UI.margin(title, 16, 8, 16, 0))

	chart = FeatureChart.new()
	cv.add_child(chart)
	chart.set_data(keys, values, notes, float(f.get("min", 0)), float(f.get("max", 10)), int(f.get("positive", 1)))
	chart.point_tapped.connect(_on_point_tapped)

	var stats := UI.hbox(10)
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	if n > 0:
		for item in [["Ø", Store.format_value(s / n)], ["min", Store.format_value(lo)], ["max", Store.format_value(hi)], ["days", "%d/%d" % [n, keys.size()]]]:
			stats.add_child(_stat_chip(item[0], item[1]))
	else:
		stats.add_child(UI.dim_label("No values in this period", 32))
	cv.add_child(UI.margin(stats, 8, 4, 8, 12))
	body.add_child(card)

	var hint := UI.dim_label("Tap a day for details  ·  ● = day has a note", 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(hint)

	# notes of this feature in the period
	_build_notes_list(keys, [sel_feature], false)


func _stat_chip(name: String, value: String) -> Control:
	var p := UI.panel(Data.color_sep1, 26, 14)
	var h := UI.hbox(8)
	h.add_child(UI.dim_label(name, 28))
	h.add_child(UI.label(value, 32))
	p.add_child(h)
	return p


var _pop_head: Label
var _pop_value: Label
var _pop_note: Label


func _on_point_tapped(i: int) -> void:
	if i < 0:
		if popup != null and is_instance_valid(popup):
			popup.queue_free()
		popup = null
		return
	if popup == null or not is_instance_valid(popup):
		popup = UI.panel(Data.color_field, 30, 24)
		popup.mouse_filter = Control.MOUSE_FILTER_STOP
		var v_box := UI.vbox(6)
		var head := UI.hbox(12)
		_pop_head = UI.label("", 32)
		_pop_value = UI.label("", 36)
		head.add_child(_pop_head)
		head.add_child(UI.expander())
		head.add_child(_pop_value)
		v_box.add_child(head)
		_pop_note = UI.label("", 30)
		_pop_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pop_note.custom_minimum_size.x = 560
		v_box.add_child(_pop_note)
		popup.add_child(v_box)
		chart.add_child(popup)
		popup.gui_input.connect(func(ev):
			if UI.is_release(ev):
				chart.selected = -1
				chart.queue_redraw()
				_on_point_tapped(-1))
	var key: String = chart.keys[i]
	var v = chart.values[i]
	var note: String = chart.notes[i]
	_pop_head.text = "%s %s" % [Store.weekday_name(key), Store.pretty_date(key, true)]
	_pop_head.add_theme_color_override("font_color", Data.color_area if Store.is_weekend(key) else Data.color_font)
	_pop_value.text = Store.format_value(v) if v != null else "no value"
	_pop_note.text = note if note != "" else "No note"
	_pop_note.add_theme_color_override("font_color", Data.color_font if note != "" else Data.color_font_dim)
	popup.reset_size()
	var w: float = popup.get_combined_minimum_size().x
	popup.position = Vector2(clamp(chart.x_of(i) - w * 0.5, 0.0, max(0.0, chart.size.x - w)), 0)


# ------------------------------------------------------------------ notes list
## One card per day (newest first) with the weekday on the left.
func _build_notes_list(keys: Array, feature_ids: Array, show_empty_hint: bool) -> void:
	var count := 0
	var header_added := false
	for idx in range(keys.size() - 1, -1, -1):
		var key: String = keys[idx]
		var day := Store.log1_day(key)
		var entries := []
		for id in feature_ids:
			var e = day.get(id, {})
			if typeof(e) == TYPE_DICTIONARY and str(e.get("n", "")).strip_edges() != "":
				entries.append([id, e])
		if entries.is_empty():
			continue
		if not header_added and not show_empty_hint:
			body.add_child(UI.margin(UI.label("Notes", 40), 8, 20, 8, 0))
			header_added = true
		body.add_child(_day_note_card(key, entries, feature_ids.size() > 1))
		count += entries.size()
	if count == 0 and show_empty_hint:
		var l := UI.dim_label("No notes in this period", 34)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(UI.margin(l, 0, 80, 0, 0))
	body.add_child(UI.spacer(0, 120))


func _day_note_card(key: String, entries: Array, show_feature: bool) -> Control:
	var weekend := Store.is_weekend(key)
	var card := HBoxContainer.new()
	card.add_theme_constant_override("separation", 0)
	# left: weekday column
	var left := PanelContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_PASS
	var lsb := UI.box(Data.color_weekend if weekend else Data.color_sep1, 0)
	lsb.corner_radius_top_left = 32
	lsb.corner_radius_bottom_left = 32
	left.add_theme_stylebox_override("panel", lsb)
	left.custom_minimum_size.x = 150
	var lv := UI.vbox(0)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_child(UI.label(Store.weekday_name(key), 44, Data.color_area if weekend else Data.color_font, HORIZONTAL_ALIGNMENT_CENTER))
	lv.add_child(UI.label(Store.pretty_date(key), 26, Data.color_font_dim, HORIZONTAL_ALIGNMENT_CENTER))
	if key.substr(0, 4) != Store.today_key().substr(0, 4):
		lv.add_child(UI.label(key.substr(0, 4), 24, Data.color_font_dim, HORIZONTAL_ALIGNMENT_CENTER))
	left.add_child(lv)
	card.add_child(left)
	# right: entries
	var right := PanelContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_PASS
	var rsb := UI.box(Data.color_sep2, 0)
	rsb.corner_radius_top_right = 32
	rsb.corner_radius_bottom_right = 32
	rsb.set_content_margin_all(26)
	right.add_theme_stylebox_override("panel", rsb)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rv := UI.vbox(18)
	for en in entries:
		var id: String = en[0]
		var e: Dictionary = en[1]
		var f: Dictionary = Data.set1.get(id, {"label": "?"})
		var item := UI.vbox(4)
		if show_feature:
			var head := UI.hbox(10)
			var fl := UI.label(f.label, 28, Data.color_font_dim)
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.clip_text = true
			head.add_child(fl)
			var v = Store.display_value(f, e.get("v"))
			if v != null:
				head.add_child(UI.label(Store.format_value(v), 28, Data.color_area))
			item.add_child(head)
		var t := UI.label(str(e.n), 33)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_child(t)
		rv.add_child(item)
	right.add_child(rv)
	card.add_child(right)
	return card
