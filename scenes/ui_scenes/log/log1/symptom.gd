extends Control

@onready var value_node = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/HBoxContainer/value")
@onready var label = get_node("M/VBoxContainer/Label")
@onready var slider = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/HBoxContainer/HBoxContainer/Control/HSlider")
@onready var text_node = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/HBoxContainer2/TextEdit")

@onready var button_notes = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/HBoxContainer/HBoxContainer/Control0/ButtonNotes")
@onready var button_notes_label = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/HBoxContainer/HBoxContainer/Control0/ButtonNotes/Label")
@onready var final = get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/HBoxContainer/final")

@onready var margin = get_node("M")
@onready var panel = get_node("M/VBoxContainer/PanelContainer")

var value = null
var min = 0
var max = 0
var id = ""
var positive = 0

var slider_style = null
var grabber_area = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_style()
	_set_note_style()
	_set_button_style()
	_set_slider_style()
	_set_value_style()


func _set_value_style():
	# The number next to the slider is a tappable pill that opens the numpad
	value_node.custom_minimum_size = Vector2(120, 96)
	value_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_node.add_theme_font_size_override("font_size", 42)
	value_node.add_theme_color_override("font_color", Data.color_font)
	var sb := UI.box(Data.color_field, 30)
	sb.set_content_margin_all(6)
	value_node.add_theme_stylebox_override("normal", sb)
	value_node.mouse_filter = Control.MOUSE_FILTER_STOP
	value_node.gui_input.connect(_on_value_gui_input)
	label.add_theme_color_override("font_color", Data.color_font)
	label.add_theme_font_size_override("font_size", 48)
	button_notes_label.add_theme_color_override("font_color", Data.color_font_dim)


func _on_value_gui_input(ev: InputEvent) -> void:
	if UI.is_release(ev):
		NumpadPopup.open(label.text, value, min, max, set_value_from_numpad)


## value_new is the displayed value (not normalized) or null to clear
func set_value_from_numpad(value_new) -> void:
	slider.set_block_signals(true)
	if value_new == null:
		value = null
		slider.value = 0
		value_node.text = "–"
		Data.symptoms_dict[id].v = null
	else:
		value = float(value_new)
		slider.value = value
		value_node.text = Store.format_value(value)
		Data.symptoms_dict[id].v = _normalize_value(value)
	slider.set_block_signals(false)
	_update_color()
	Data.node_log.log1.auto_save()
	Data.node_log.log1.update_group_counts()

func _set_style():
	var corner = 40
	var border = 8
	
	# Panel
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Data.color_sep2 #Data.color_bg
	panel_style.border_color = Data.color_sep2
	panel_style.set_corner_radius_all(corner)
	panel_style.set_border_width_all(border)
	panel.add_theme_stylebox_override("panel", panel_style)
	
	margin.add_theme_constant_override("margin_left", Data.margin_side)
	margin.add_theme_constant_override("margin_right", Data.margin_side)
	#margin.add_theme_constant_override("margin_top", 12)
	#margin.add_theme_constant_override("margin_bottom", 12)	


func _set_note_style(corner=20, border=8):
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Data.color_bg
	panel_style.border_color = Data.color_bg #Data.color_sep2
	panel_style.set_corner_radius_all(corner)
	panel_style.set_border_width_all(border)
	text_node.add_theme_stylebox_override("normal", panel_style)
	text_node.add_theme_stylebox_override("focus", panel_style)
	text_node.add_theme_stylebox_override("read_only", panel_style)


func _set_button_style(corner=20, border=8):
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
	pressed.bg_color = Data.color_sep2#.darkened(0.1)#Data.color_area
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

	button_notes.add_theme_stylebox_override("normal", normal)
	button_notes.add_theme_stylebox_override("hover", normal)
	button_notes.add_theme_stylebox_override("pressed", pressed)
	button_notes.add_theme_stylebox_override("disabled", disabled)
	button_notes.add_theme_stylebox_override("focus", focus)


func _set_slider_style():
	# Slider body
	slider_style = StyleBoxFlat.new()
	slider_style.bg_color = Data.color_sep1
	slider_style.border_color = Data.color_sep1 #Color(1,1,1,0)#Data.color_slider_border
	slider_style.border_blend = false
	slider_style.set_corner_radius_all(34)
	slider_style.set_border_width_all(8)
	slider_style.expand_margin_top = 26  # make slider thicker
	slider_style.expand_margin_bottom = 26 # make slider thicker
	slider_style.expand_margin_left = 5 # make slider thicker
	
	# the bar left of the grabber head
	grabber_area = StyleBoxFlat.new()
	grabber_area.bg_color = Color(1,1,1,1)
	#grabber_area.border_color = Data.color_sep1
	#grabber_area.border_blend = true
	grabber_area.set_corner_radius_all(30)
	grabber_area.set_border_width_all(0)
	grabber_area.expand_margin_top = 22  # make slider thicker
	grabber_area.expand_margin_bottom = 22 # make slider thicker
	grabber_area.expand_margin_left = 2
	
	#slider.custom_minimum_size = Vector2(200,100)
	#slider.size = Vector2(200,10)
	slider.add_theme_stylebox_override("slider", slider_style)
	slider.add_theme_stylebox_override("grabber_area", grabber_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", grabber_area)


func set_symptom(id_new, label_text, min_value, max_value, positive_new, value_new, note_new, flag_text):
	id = id_new
	min = float(min_value)
	max = float(max_value)
	
	label.text = label_text
	slider.set_block_signals(true)
	slider.min_value = min_value
	slider.max_value = max_value
	slider.set_block_signals(false)
	text_node.text = note_new
	
	if value_new == null:
		value = null
		slider.set_block_signals(true)
		slider.value = 0 # NOTE: this line will trigger the signal "on_hslider_value_changed", so .set_block_signal
		slider.set_block_signals(false)
		value_node.text = "–"
	elif positive_new == 0 or positive_new == 1:
		# positive idx 0 and 1 is normalized, so * max 
		value = float(value_new) * max
		slider.set_block_signals(true)
		slider.value = float(value_new) * max 
		slider.set_block_signals(false)
		value_node.text = Store.format_value(value)
	else:
		value = float(value_new)
		slider.set_block_signals(true)
		slider.value = value_new
		slider.set_block_signals(false)
		value_node.text = Store.format_value(value)
	
	
	if flag_text:
		_on_button_notes_toggled(true)
	else:
		_on_button_notes_toggled(false)
	
	_user_ready = true
	positive = positive_new
	#if positive == 0:
		#A.text = "😄"
		#B.text = "😢"
	#if positive == 1:
		#A.text = "😢"
		#B.text = "😄"
	#if positive == 2:
		#A.text = "▂"
		#B.text = "█"
	#if positive == 3:
		#A.text = "🕒"
		#B.text = "🕒"
	#if positive == 4:
		#A.text = "🌑"
		#B.text = "🌕"
	_update_color()


func _update_color():
	
	if value == null:
		final.text = "😄"
		final.self_modulate = Color(1,1,1,0)
		return
	else:
		final.self_modulate = Color(1,1,1,1)
		
	var offset = 0.4
	var rel = value/max
	if positive == 0: # Negative
		grabber_area.bg_color = _green_yellow_red(rel, offset)
		if rel < 0.2:
			final.text = "😄"
		if rel >= 0.2 and rel < 0.4:
			final.text = "🙂"
		if rel >= 0.4 and rel < 0.6:
			final.text = "😐"
		if rel >= 0.6 and rel < 0.8:
			final.text = "😕"
		if rel >= 0.8:
			final.text = "😢"
	if positive == 1: # Positive
		grabber_area.bg_color = _green_yellow_red(1-rel, offset)
		if rel < 0.2: 
			final.text = "😢"
		if rel >= 0.2 and rel < 0.4:
			final.text = "😕"
		if rel >= 0.4 and rel < 0.6:
			final.text = "😐"
		if rel >= 0.6 and rel < 0.8:
			final.text = "🙂"
		if rel >= 0.8:
			final.text = "😄"
	if positive == 2: # Amount
		grabber_area.bg_color = _purple_blue(rel, offset)
		if rel < 0.2:
			final.text = "▁"
		if rel >= 0.2 and rel < 0.4:
			final.text = "▃"
		if rel >= 0.4 and rel < 0.6:
			final.text = "▅"
		if rel >= 0.6 and rel < 0.8:
			final.text = "▆"
		if rel >= 0.8:
			final.text = "█"
	if positive == 3: # Time point
		grabber_area.bg_color = _purple_blue(rel, offset)
		if rel < 0.2: 
			final.text = "🕛"
		if rel >= 0.2 and rel < 0.4:
			final.text = "🕒"
		if rel >= 0.4 and rel < 0.6:
			final.text = "🕕"
		if rel >= 0.6 and rel < 0.8:
			final.text = "🕘"
		if rel >= 0.8:
			final.text = "🕛"
	if positive == 4: # Duration
		grabber_area.bg_color = _purple_blue(rel, offset)
		if rel < 0.2:
			final.text = "🌑"
		if rel >= 0.2 and rel < 0.4:
			final.text = "🌘"
		if rel >= 0.4 and rel < 0.6:
			final.text = "🌗"
		if rel >= 0.6 and rel < 0.8:
			final.text = "🌖"
		if rel >= 0.8:
			final.text = "🌕"

func _green_yellow_red(rel: float, offset := 0.0) -> Color:
	rel = clamp(rel, 0.0, 1.0)
	Color(1.0, 1.0, 1.0, 1.0)
	var hue = lerp(0.33, 0.0, rel)  # green → red
	var saturation = 1.0 - offset
	var brightness = 1.0 # brightness

	return Color.from_hsv(hue, saturation, brightness)
	
func _purple_blue(rel: float, offset := 0.0) -> Color:
	rel = clamp(rel, 0.0, 1.0)
	Color(1.0, 1.0, 1.0, 1.0)
	var hue = lerp(0.7, 0.6, rel)  # green → red
	var saturation = 1.0 - offset
	var brightness = 1.0 # brightness

	return Color.from_hsv(hue, saturation, brightness)

func _on_h_slider_value_changed(value_new: float) -> void:
	var value_norm = _normalize_value(value_new)
	value_node.text = Store.format_value(value_new)
	value = float(value_new)
	Data.symptoms_dict[id].v = value_norm
	Data.node_log.enable_save_button()
	_update_color()

func _normalize_value(value_new) -> float:
	if (positive == 0 or positive == 1) and value_new != null:
		return value_new / self.max
	else:
		return value_new

func _on_text_edit_text_changed() -> void:
	Data.symptoms_dict[id]["n"] = text_node.text
	Data.node_log.enable_save_button()

	
var _user_ready := false  # true after set_symptom: toggles now come from the user


func _on_button_notes_toggled(toggled_on: bool) -> void:
	if toggled_on and _user_ready and text_node.text.strip_edges() == "":
		# no note yet: open the editor directly instead of an empty field
		button_notes.set_pressed_no_signal(false)
		NoteEditor.open(self)
		return
	if toggled_on:
		button_notes.button_pressed = true
		_show_notes()
	else:
		button_notes.button_pressed = false
		_hide_notes()


func _show_notes():
	text_node.show()
	_set_notes_icon(true)


func _hide_notes():
	text_node.hide()
	_set_notes_icon(false)


func _set_notes_icon(open: bool) -> void:
	var name := "note_open" if open else "note_add"
	if UI.icon_texture(name) != null:
		button_notes_label.text = ""
		UI.set_button_icon(button_notes, name, "", 56, Data.color_font_dim)
	else:
		button_notes_label.text = "-" if open else "+"
	


func _on_text_edit_focus_entered() -> void:
	text_node.release_focus()
	NoteEditor.open(self)


## Called by the note editor
func set_note(text: String) -> void:
	Data.symptoms_dict[id]["n"] = text
	text_node.text = text
	_on_button_notes_toggled(text != "")
	Data.node_log.log1.auto_save()


func _on_h_slider_drag_ended(value_changed: bool) -> void:
	Data.node_log.log1.auto_save()
	Data.node_log.log1.update_group_counts()
