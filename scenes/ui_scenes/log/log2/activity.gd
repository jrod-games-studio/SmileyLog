extends VBoxContainer

@onready var time_beg = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/HBoxContainer/From/TimePicker")
@onready var time_end = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/HBoxContainer/To/TimePicker")


@onready var margin = get_node("M")
@onready var panel = get_node("M/VBoxContainer/PanelContainer")
@onready var panel_activity = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/Activity/Panel")

@onready var sel_activities = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/Activity/Panel/ScrollContainer/SelActivity")
@onready var all_activities = get_node("M/VBoxContainer/M/AllActivities")
@onready var all_activities_parent = get_node("M/VBoxContainer/M")

@onready var button_add = get_node("M/VBoxContainer/MarginContainer/ButtonAdd")
@onready var button_delete = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/HBoxContainer/Delete/ButtonDelete")
@onready var button_edit = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/HBoxContainer/Edit/ButtonEdit")

var idx = 0
var time = "hhmm-hhmm"
var note := ""  # optional note of this time span
var note_row: Button
var note_icon: Control
var note_label: Label


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	UI.set_button_icon(button_delete, "trash", "🗑️", 54, Data.color_font_dim)
	UI.set_button_icon(button_edit, "edit", "✍︎", 54, Data.color_font_dim)
	UI.set_button_icon(button_add, "plus", "+", 44, Data.color_font_dim)
	var arrow: Label = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/HBoxContainer/Label")
	if UI.icon_texture("arrow_right") != null:
		arrow.text = ""
		var ic := UI.icon("arrow_right", "", 44, Data.color_font_dim)
		arrow.add_child(ic)
		ic.set_anchors_preset(Control.PRESET_CENTER)
		ic.offset_left = -22
		ic.offset_right = 22
		ic.offset_top = -22
		ic.offset_bottom = 22
	_fit_width()
	_set_style()
	_set_style_buttons()
	_build_note_row()
	_edit_activate(false)  # the activity picker is built on first use (see _edit_activate)


## With a large text size the screen is narrower in UI pixels: make the time wheels
## and the gaps between them smaller so the row (and the pencil) still fits.
## Row under the activities: shows the note (always, if there is one) or "Add note" (while editing).
func _build_note_row() -> void:
	note_row = Button.new()
	note_row.focus_mode = Control.FOCUS_NONE
	note_row.flat = true
	UI.style_button(note_row, "ghost", 30)
	var h := UI.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UI.icon("note_add", "📝", 44, Data.color_font_dim)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_icon = ic
	note_label = UI.label("", 30, Data.color_font_dim)
	note_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_label.max_lines_visible = 3
	note_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	h.add_child(note_label)
	note_row.add_child(h)
	UI.full_rect(h)
	note_row.pressed.connect(func(): SpanNoteEditor.open(self))
	var vb: Node = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB")
	vb.add_child(note_row)
	_update_note_row()


func set_note(text: String) -> void:
	note = text.strip_edges(false, true)
	_update_note_row()


func _update_note_row() -> void:
	if note_row == null:
		return
	var editing: bool = button_edit.button_pressed
	note_row.visible = note != "" or editing
	if note != "":
		note_label.text = note
		note_label.add_theme_color_override("font_color", Data.color_font)
		note_row.custom_minimum_size.y = 0
	else:
		note_label.text = tr("Add note")
		note_label.add_theme_color_override("font_color", Data.color_font_dim)
		note_row.custom_minimum_size.y = 80


func _fit_width() -> void:
	var row := get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/VB/HBoxContainer")
	var picker_w: float = clamp((UI.view_width() - 420.0) / 2.0, 220.0, 300.0)
	for side in ["From", "To"]:
		row.get_node(side).custom_minimum_size.x = picker_w
		row.get_node(side + "/TimePicker").custom_minimum_size.x = picker_w
	if picker_w < 300.0:
		row.get_node("Label").custom_minimum_size.x = 36
		row.get_node("Control").custom_minimum_size.x = 8
		for n in ["Delete", "Edit"]:
			row.get_node(n).custom_minimum_size.x = 90


func _set_style():
	var corner = 40
	var border = 8
	
	# Main Panel
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Data.color_sep2#Data.color_bg
	panel_style.border_color = Data.color_sep2
	panel_style.set_corner_radius_all(corner)
	panel_style.set_border_width_all(border)
	panel.add_theme_stylebox_override("panel", panel_style)
	
	# Sub Panel (for activites)
	var panel_activity_style = panel_style.duplicate_deep()
	panel_activity_style.bg_color = Data.color_bg
	panel_activity.add_theme_stylebox_override("panel", panel_activity_style)
	
	# Margin
	margin.add_theme_constant_override("margin_left", Data.margin_side)
	margin.add_theme_constant_override("margin_right", Data.margin_side)
	#margin.add_theme_constant_override("margin_top", 12)
	#margin.add_theme_constant_override("margin_bottom", 12)

func _set_style_buttons(corner=20, border=8):
	var normal := StyleBoxFlat.new()
	normal.bg_color = Data.color_sep2
	#normal.border_color = normal.bg_color.darkened(0.25)
	normal.set_corner_radius_all(corner)
	#normal.border_width_bottom = border * 2
	#normal.border_width_left = border * 2
	#normal.set_border_width_all(border)
	
	# Should be transparent in order to see pressed button normally!
	var focus := normal.duplicate()
	focus.bg_color = Color(1,1,1,0)
	focus.border_color = Color(1,1,1,0)
	focus.set_corner_radius_all(corner)
	focus.set_border_width_all(border)

	var pressed := normal.duplicate()
	pressed.bg_color = Data.color_area
	#pressed.border_color = Data.color_bg
	#pressed.set_border_width_all(border)
	#pressed.set_corner_radius_all(corner)
	#pressed.border_width_bottom = 0
	#pressed.border_width_left = 0
	#pressed.border_width_top = border
	#pressed.border_width_right = border
	
	var disabled := pressed.duplicate()
	disabled.bg_color = Data.color_sep1
	disabled.border_color = Data.color_bg

	button_edit.add_theme_stylebox_override("normal", normal)
	button_edit.add_theme_stylebox_override("hover", normal)
	button_edit.add_theme_stylebox_override("pressed", pressed)
	button_edit.add_theme_stylebox_override("disabled", disabled)
	button_edit.add_theme_stylebox_override("focus", focus)
	
	button_delete.add_theme_stylebox_override("normal", normal)
	button_delete.add_theme_stylebox_override("hover", normal)
	button_delete.add_theme_stylebox_override("pressed", pressed)
	button_delete.add_theme_stylebox_override("disabled", disabled)
	button_delete.add_theme_stylebox_override("focus", focus)
	
	

func update_times():
	_get_times()


func _get_times():
	time = time_beg.get_hh() + time_beg.get_mm() + "-" + time_end.get_hh() + time_end.get_mm()
	

func set_times(from_hour_new="00", from_minute_new="00", to_hour_new="00", to_minute_new="00"):
	time = from_hour_new + from_minute_new + "-" + to_hour_new + to_minute_new
	time_beg.set_hh(from_hour_new)
	time_beg.set_mm(from_minute_new)
	time_end.set_hh(to_hour_new)
	time_end.set_mm(to_minute_new)


## Reuse this card for another day: new times and activities, edit mode closed
func reuse(from_hh: String, from_mm: String, to_hh: String, to_mm: String, a_ids: Array, note_text := "") -> void:
	if button_edit.button_pressed:
		button_edit.set_pressed_no_signal(false)
		_edit_activate(false)
	set_note(note_text)
	for c in sel_activities.get_children():
		sel_activities.remove_child(c)
		c.queue_free()
	set_times(from_hh, from_mm, to_hh, to_mm)
	add_sel_activities(a_ids)


func add_sel_activities(a_ids: Array):
	for a_id in a_ids:
		if not Data.set2.has(str(a_id)):
			continue  # unknown id (e.g. file from another device): skip instead of crashing
		var a_new = ITEM_SCENE.instantiate()
		var label = Data.set2[str(a_id)].label
		var color = Color(Data.set2[str(a_id)].color)
		sel_activities.add_child(a_new)
		a_new.set_style(str(a_id), color, label)
		a_new.set_interactive(button_edit.button_pressed)


var _picker_built := false
var _picker_sig := 0


## Fingerprint of everything the picker shows (activities and groups).
func _picker_signature() -> int:
	return (str(Data.set2) + str(Store.load_groups())).hash()


## Drops the built activity picker (e.g. after the activity list changed in Setup);
## it is built again the next time the card is edited.
func invalidate_picker() -> void:
	if not _picker_built:
		return
	_picker_built = false
	for c in all_activities.get_children():
		all_activities.remove_child(c)
		c.queue_free()
const ITEM_SCENE := preload("res://scenes/ui_scenes/log/log2/activity_item.tscn")


func _add_all_activities():
	_picker_built = true
	_picker_sig = _picker_signature()
	
	# link to Setup, on its own line at the top of the picker (only visible while editing a card)
	var link := UI.edit_link("Edit activities", func(): Data.node_main._on_button_mod_pressed())
	link.custom_minimum_size = Vector2(UI.view_width() - 180.0, 0)
	all_activities.add_child(link)

	# Suggestions first (most used in the last 30 days), then by user group.
	# Hidden activities are not offered (their past data stays untouched).
	var visible_ids = Store.set2_ids(Data.set2, false)
	var usage = Data.node_log.log2.get_usage()
	var used = visible_ids.filter(func(i): return usage.has(i))
	used.sort_custom(func(a, b): return usage[a].count > usage[b].count)
	var recent = used.slice(0, 8)
	var groups = Store.load_groups().log2
	var sections = []
	if recent.size() > 0 and visible_ids.size() > 8:
		sections.append(["Frequently used", recent, ""])
	else:
		recent = []  # few activities: no extra section needed
	var gids = []
	for g in groups:
		gids.append(g.id)
	var rest = []
	for g in groups:
		var ids = visible_ids.filter(func(i): return str(Data.set2[i].get("group", "")) == g.id and not (i in recent))
		if ids.size() > 0:
			sections.append([g.name, ids, g.id])
	for i in visible_ids:
		if not (i in recent) and not (str(Data.set2[i].get("group", "")) in gids):
			rest.append(i)
	if rest.size() > 0:
		sections.append(["Other" if sections.size() > 0 else "", rest, ""])
	var collapsed_ids := {}
	for g in groups:
		if g.get("collapsed", false):
			collapsed_ids[g.id] = true
	for sec in sections:
		var gid: String = sec[2] if sec.size() > 2 else ""
		var is_collapsed: bool = gid != "" and collapsed_ids.has(gid)
		if sec[0] != "":
			if gid != "":
				all_activities.add_child(_make_group_header(sec[0], gid, is_collapsed))
			else:
				var h = UI.label(sec[0], 30, Data.color_font_dim)
				h.custom_minimum_size = Vector2(UI.view_width() - 180.0, 70)  # full line: starts a new row
				h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
				all_activities.add_child(h)
		for ac in sec[1]:
			var a_new = ITEM_SCENE.instantiate()
			var label = Data.set2[str(ac)].label
			var color = Color(Data.set2[str(ac)].color)
			all_activities.add_child(a_new)
			a_new.set_style(str(ac), color, label)
			if gid != "":
				a_new.set_meta("group", gid)
				a_new.visible = not is_collapsed


## Group title in the picker: tap to fold / unfold the group (state is shared with Setup and saved).
func _make_group_header(title: String, gid: String, collapsed: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(UI.view_width() - 180.0, 70)  # full line: starts a new row
	UI.style_button(b, "ghost", 30)
	var h := UI.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(h)
	var arrow := UI.label("▸" if collapsed else "▾", 34, Data.color_area)
	var name_l := UI.label(title, 30, Data.color_font_dim)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for c in [arrow, name_l]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(arrow)
	h.add_child(name_l)
	b.add_child(h)
	b.pressed.connect(func(): _toggle_group(gid, arrow))
	return b


func _toggle_group(gid: String, arrow: Label) -> void:
	var g = Store.load_groups()
	var now_collapsed := false
	for grp in g.log2:
		if grp.id == gid:
			grp["collapsed"] = not grp.get("collapsed", false)
			now_collapsed = grp.collapsed
	Store.save_groups(g)
	arrow.text = "▸" if now_collapsed else "▾"
	for c in all_activities.get_children():
		if c.get_meta("group", "") == gid:
			c.visible = not now_collapsed
	_picker_sig = _picker_signature()  # this picker is already up to date; other cards rebuild when opened


func set_idx(idx_new=0):
	idx = idx_new


func _edit_activate(flag):
	_update_note_row()
	time_beg.edit_activate(flag)
	time_end.edit_activate(flag)
	for it in sel_activities.get_children():
		if it.has_method("set_interactive"):
			it.set_interactive(flag)
	if flag:
		var prev = Data.node_log.log2.node_activity
		if prev != null and prev != self and is_instance_valid(prev) and prev.button_edit.button_pressed:
			prev.button_edit.button_pressed = false  # only one card is edited at a time
		Data.node_log.log2.node_activity = self # Save reference of this (current) activity
		if _picker_built and _picker_sig != _picker_signature():
			invalidate_picker()  # activities or groups were changed in Setup in the meantime
		if not _picker_built:
			_add_all_activities()  # built only when needed: most cards are never edited
		all_activities_parent.show()
		button_delete.show()
		button_add.hide()
	else:
		all_activities_parent.hide()
		button_delete.hide()
		button_add.show()
	

func _on_button_add_pressed() -> void:
	Data.node_log.log2.add_new_item(idx, self)
	#button_add.hide()	
	#Data.node_log.enable_save_button()
	Data.node_log.log2.auto_save()


## First-use pointer: a bouncing arrow with "Tap to start" under the pencil of the first card.
func show_edit_pointer() -> void:
	hide_edit_pointer()
	if Store.read_settings("hints.json").get("edit_pointer", false):
		return
	var root := Control.new()
	root.name = "EditPointer"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.z_index = 50
	var arrow := UI.label("▲", 34, Data.color_area, HORIZONTAL_ALIGNMENT_CENTER)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(arrow)
	var bubble := PanelContainer.new()
	var sb := UI.box(Data.color_area, 28)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	bubble.add_theme_stylebox_override("panel", sb)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := UI.label(tr("Tap to start"), 30, Data.color_button_font)
	t.add_theme_font_override("font", UI.bold_font())
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(t)
	root.add_child(bubble)
	button_edit.add_child(root)
	await get_tree().process_frame
	if not is_instance_valid(root):
		return
	var bw: float = bubble.size.x
	var bx: float = button_edit.size.x - bw + 10.0
	var base_y: float = button_edit.size.y + 4.0
	arrow.size = Vector2(60, 44)
	arrow.position = Vector2(button_edit.size.x * 0.5 - 30.0, base_y)
	bubble.position = Vector2(bx, base_y + 40.0)
	var tw := root.create_tween().set_loops()
	tw.tween_property(root, "position:y", -14.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(root, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func hide_edit_pointer() -> void:
	var n := button_edit.get_node_or_null("EditPointer")
	if n != null:
		n.queue_free()


func _on_button_edit_toggled(toggled_on: bool) -> void:
	if toggled_on and button_edit.get_node_or_null("EditPointer") != null:
		hide_edit_pointer()
		var seen := Store.read_settings("hints.json")
		seen["edit_pointer"] = true
		Data.save_to_file(seen, Data.folder_settings, "hints.json")
	#Data.node_log.enable_save_button()
	if toggled_on:
		_edit_activate(true)
	else:
		_edit_activate(false)


func _on_button_delete_pressed() -> void:
	var l2 = Data.node_log.log2
	var before: Dictionary = l2.collect()
	var before_notes: Dictionary = l2.collect_notes()
	var day: String = Data.year_month_day
	update_times()
	var names := []
	for a in sel_activities.get_children():
		if Data.set2.has(str(a.id)):
			names.append(UI.split_entry(Data.set2[str(a.id)])[1])
	var span := "%s:%s–%s:%s" % [time.substr(0, 2), time.substr(2, 2), time.substr(5, 2), time.substr(7, 2)]
	var text := tr("Deleted %s") % span
	if not names.is_empty():
		text += " · " + ", ".join(names)
	self.queue_free()
	l2.auto_save()
	UndoToast.show_change(text, func(): l2.restore_day(day, before, before_notes))
