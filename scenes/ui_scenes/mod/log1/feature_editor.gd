class_name FeatureEditor
extends RefCounted
## Overlay to create or edit a daily feature (set1 entry):
## symbol, name, type, value range, group, visibility.
## If the type switches between "rating" (stored normalized 0..1) and the
## other types (stored as raw numbers), existing values are converted so that
## old days keep showing the same numbers.

const TYPES := [
	[1, "😢→😄", "Higher is better", "e.g. energy, mood, sleep quality"],
	[0, "😄→😢", "Lower is better", "e.g. pain, brain fog, stress"],
	[2, "▂→█", "Amount", "e.g. cigarettes, coffees, glasses of water"],
	[4, "🌑→🌕", "Duration", "e.g. hours worked, hours outside"],
	[3, "🕒", "Time of day", "e.g. sleep start, wake up time"],
]
const EMOJIS := ["⚡", "🙂", "🔋", "😴", "🛏️", "🌫️", "🤕", "🤒", "😓", "🤯", "💊", "☕", "🚬", "🍷", "🥗", "💧", "🚶", "🚴", "🧘", "💆", "👥", "❤️", "🏠", "💼", "🎯", "🌈", "📱", "🌞"]

var id := ""
var is_new := false
var f := {}
var on_saved: Callable
var content: VBoxContainer
var symbol_edit: LineEdit
var name_edit: LineEdit
var min_edit: LineEdit
var max_edit: LineEdit
var unit_edit: LineEdit
var type_box: VBoxContainer
var type_hint: Label
var group_btn: Button
var group_sel := ""
var group_ids := []
var visible_check: CheckButton


static func open(feature_id: String, cb: Callable) -> FeatureEditor:
	var e := FeatureEditor.new()
	e.on_saved = cb
	if feature_id == "" or not Data.set1.has(feature_id):
		e.is_new = true
		e.id = Store.next_id(Data.set1)
		e.f = {"label": "", "min": 0, "max": 10, "positive": 1, "active": true, "idx": Store.set1_ids_sorted(Data.set1).size()}
	else:
		e.id = feature_id
		e.f = Data.set1[feature_id].duplicate()
	e._build()
	return e


func _build() -> void:
	content = UI.open_modal("New tracker" if is_new else "Edit tracker", false, 0.94)
	content.set_meta("editor", self)
	var scroll := UI.scroll()
	content.add_child(scroll)
	UI.modal_flex(content, scroll, 1250)
	var v := UI.vbox(26)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var parts := UI.split_entry(f)

	# symbol + name
	v.add_child(UI.dim_label("Symbol and name", 30))
	var row := UI.hbox(16)
	symbol_edit = LineEdit.new()
	symbol_edit.text = parts[0]
	symbol_edit.placeholder_text = "🙂"
	symbol_edit.custom_minimum_size = Vector2(150, 110)
	symbol_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	symbol_edit.add_theme_font_size_override("font_size", 48)
	symbol_edit.max_length = 16  # emojis with skin tones / ZWJ sequences use several code points
	symbol_edit.emoji_menu_enabled = true
	symbol_edit.select_all_on_focus = true
	name_edit = LineEdit.new()
	name_edit.text = parts[1]
	name_edit.placeholder_text = "Name"
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.add_theme_font_size_override("font_size", 42)
	row.add_child(symbol_edit)
	row.add_child(name_edit)
	v.add_child(row)

	var sym_hint := UI.dim_label("Any emoji works: tap the field and use your keyboard's emoji button, or pick one below.", 26)
	sym_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sym_hint)
	var emo := GridContainer.new()
	emo.columns = 7
	emo.add_theme_constant_override("h_separation", 8)
	emo.add_theme_constant_override("v_separation", 8)
	for e in EMOJIS:
		var b := UI.button(e, "chip", 44, Vector2(0, 96))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): symbol_edit.text = e)
		emo.add_child(b)
	v.add_child(emo)

	# type
	v.add_child(UI.dim_label("Type", 30))
	type_box = UI.vbox(10)
	v.add_child(type_box)
	type_hint = UI.dim_label("", 28)
	type_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(type_hint)
	_fill_types()

	# range
	v.add_child(UI.dim_label("Value range", 30))
	var rr := UI.hbox(16)
	min_edit = _number_field(str(int(f.get("min", 0))))
	max_edit = _number_field(str(int(f.get("max", 10))))
	rr.add_child(UI.label("from", 34))
	rr.add_child(min_edit)
	rr.add_child(UI.label("to", 34))
	rr.add_child(max_edit)
	v.add_child(rr)

	# unit
	v.add_child(UI.dim_label("Unit (optional)", 30))
	unit_edit = LineEdit.new()
	unit_edit.text = str(f.get("unit", ""))
	unit_edit.placeholder_text = "kg, °C, h, 💧 …"
	unit_edit.max_length = 8
	unit_edit.emoji_menu_enabled = true
	unit_edit.add_theme_font_size_override("font_size", 42)
	unit_edit.custom_minimum_size = Vector2(0, 110)
	v.add_child(unit_edit)
	var unit_hint := UI.dim_label("Shown at the right of the slider instead of the smiley and stays the same for every value.", 26)
	unit_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(unit_hint)

	# group
	v.add_child(UI.dim_label("Group", 30))
	var items := [["", "No group"]]
	var names := {"": "No group"}
	for g in Store.load_groups().log1:
		items.append([g.id, str(g.name)])
		names[g.id] = str(g.name)
	group_sel = str(f.get("group", ""))
	if not names.has(group_sel):
		group_sel = ""
	group_btn = UI.dropdown_button(names[group_sel], 38)
	group_btn.pressed.connect(func():
		UI.pick("Group", items, group_sel, func(id):
			group_sel = id
			UI.set_dropdown_text(group_btn, names[id])))
	v.add_child(group_btn)

	visible_check = CheckButton.new()
	visible_check.text = "Show in the daily list"
	visible_check.button_pressed = bool(f.get("active", true))
	visible_check.add_theme_font_size_override("font_size", 36)
	visible_check.focus_mode = Control.FOCUS_NONE
	v.add_child(visible_check)
	var hide_hint := UI.dim_label("Hidden trackers keep all their past data and still appear in the charts.", 26)
	hide_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hide_hint)

	var btns := UI.hbox(20)
	var cancel := UI.button("Cancel", "field")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): UI.close_modal(content))
	var save := UI.button("Save", "accent")
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(_save)
	btns.add_child(cancel)
	btns.add_child(save)
	content.add_child(btns)


func _number_field(text: String) -> LineEdit:
	var le := LineEdit.new()
	le.text = text
	le.custom_minimum_size = Vector2(170, 110)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.add_theme_font_size_override("font_size", 42)
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return le


func _fill_types() -> void:
	for c in type_box.get_children():
		c.queue_free()
	var cur := int(f.get("positive", 1))
	for t in TYPES:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(0, 96)
		UI.style_button(b, "chip_on" if t[0] == cur else "chip", 28)
		var h := UI.hbox(20)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full_rect(h)
		var fg: Color = Data.color_button_font if t[0] == cur else Data.color_font
		var ic := UI.label(t[1], 34, fg, HORIZONTAL_ALIGNMENT_CENTER)
		ic.custom_minimum_size.x = 170
		var nm := UI.label(t[2], 34, fg)
		for c in [ic, nm]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		h.add_child(nm)
		b.add_child(h)
		b.pressed.connect(func():
			f["positive"] = t[0]
			_fill_types())
		type_box.add_child(b)
		if t[0] == cur:
			type_hint.text = t[3]


static func _normalized(positive: int) -> bool:
	return positive == 0 or positive == 1


func _save() -> void:
	var name := name_edit.text.strip_edges()
	if name == "" and symbol_edit.text.strip_edges() == "":
		UI.toast("Please enter a name", "", "warn")
		return
	var mn := int(min_edit.text) if min_edit.text.strip_edges().is_valid_int() else 0
	var mx := int(max_edit.text) if max_edit.text.strip_edges().is_valid_int() else 10
	if mx <= mn:
		UI.toast("The upper limit must be bigger than the lower limit", "", "warn")
		return
	var old: Dictionary = {} if is_new else Data.set1[id].duplicate()
	f["label"] = UI.join_label(symbol_edit.text, name)
	if symbol_edit.text.strip_edges() != "":
		f["symbol"] = symbol_edit.text.strip_edges()
	else:
		f.erase("symbol")
	f["min"] = mn
	f["max"] = mx
	var u := unit_edit.text.strip_edges()
	if u == "":
		f.erase("unit")
	else:
		f["unit"] = u
	f["active"] = visible_check.button_pressed
	var gid: String = group_sel
	if gid == "":
		f.erase("group")
	else:
		f["group"] = gid
	if not is_new and _normalized(int(old.get("positive", 1))) != _normalized(int(f.positive)):
		convert_stored_values(id, old, f)
	Data.set1[id] = f
	Data.node_log.log1.save_set1()
	# reload the current day so that in-memory values match converted files
	Data.node_log.log1.load_data(Data.year_month_day)
	UI.close_modal(content)
	if on_saved.is_valid():
		on_saved.call(id)


## Rewrites the stored values of one feature in all daily files when switching
## between normalized (rating) and raw storage.
static func convert_stored_values(fid: String, old: Dictionary, new: Dictionary) -> void:
	var folder: String = OS.get_user_data_dir() + "/" + Data.folder_log1
	for file in Data.get_sorted_filenames(folder):
		var d = Data.load_from_file_1(folder + "/" + file)
		if typeof(d) != TYPE_DICTIONARY or not d.has(fid) or typeof(d[fid]) != TYPE_DICTIONARY or d[fid].get("v") == null:
			continue
		var shown = Store.display_value(old, d[fid].v)
		d[fid].v = Store.store_value(new, shown)
		Data.save_to_file(d, Data.folder_log1, file)
	Store.invalidate_cache()
