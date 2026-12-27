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
var unit := ""  # optional fixed text/emoji shown instead of the value smiley

var slider_style = null
var grabber_area = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_setup_slider_touch()
	_set_style()
	_fit_width()
	_set_note_style()
	_set_button_style()
	_set_slider_style()
	_set_value_style()


## With a large text size the screen is narrower in UI pixels: slim the parts next
## to the slider so the slider itself keeps a useful length.
func _fit_width() -> void:
	if UI.view_width() >= 1000.0:
		return
	var inner := get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M")
	inner.add_theme_constant_override("margin_left", 22)
	inner.add_theme_constant_override("margin_right", 22)
	get_node("M/VBoxContainer/PanelContainer/VBoxContainer/M/HBoxContainer/HBoxContainer/Control0").custom_minimum_size.x = 80
	value_node.custom_minimum_size.x = 100
	final.custom_minimum_size.x = 84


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
	value_node.mouse_filter = Control.MOUSE_FILTER_PASS  # lets the list scroll when a drag starts here
	value_node.gui_input.connect(_on_value_gui_input)
	# the note button gets taps through its parent, so a drag starting on it scrolls the list
	button_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var notes_hit: Control = button_notes.get_parent()
	notes_hit.mouse_filter = Control.MOUSE_FILTER_PASS
	notes_hit.gui_input.connect(_on_notes_gui_input)
	label.add_theme_color_override("font_color", Data.color_font)
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_font_override("font", UI.medium_font())
	button_notes_label.add_theme_color_override("font_color", Data.color_font_dim)


var _notes_press := Vector2.ZERO
var _notes_dragged := false

func _on_notes_gui_input(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_notes_press = ev.global_position
		_notes_dragged = false
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if ev.global_position.distance_to(_notes_press) > 14.0:
			_notes_dragged = true
	elif UI.is_release(ev):
		if not _notes_dragged:
			button_notes.button_pressed = not button_notes.button_pressed
		_notes_dragged = false


var _num_press := Vector2.ZERO
var _num_dragged := false

## A tap on the number opens the numpad; a drag starting here scrolls the list instead.
func _on_value_gui_input(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_num_press = ev.global_position
		_num_dragged = false
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if ev.global_position.distance_to(_num_press) > 14.0:
			_num_dragged = true
	elif UI.is_release(ev):
		if not _num_dragged:
			NumpadPopup.open(label.text, value, min, max, set_value_from_numpad)
		_num_dragged = false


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


const GLOW_SIZE := 88  # px; ~1.85 x the bar thickness (60 px), the same ratio as before the bars got thicker
# The bar is never shorter than this, so the glow at the minimum value does not sit in front of the bar.
# Grabber is MIN_OFFSET wide (travel shrinks by that), the bar fill is extended by half of it to the right.
const MIN_OFFSET := 26
const GLOW_ALPHA := 0.5  # opacity of the glow
const GLOW_SHIFT := 18  # px the glow sits to the left of the bar end, inside the rounded tip
static var _glow: Texture2D = null


## The glow image (white circle fading out) in a size that fits the thick bar.
## Scaled from assets/ui/light.png so it keeps the same look. Godot centers the
## grabber image on the end of the bar, so the glow is placed in a wider, transparent
## image with empty space on the right: that moves it GLOW_SHIFT px into the tip.
static func _glow_texture() -> Texture2D:
	if _glow == null:
		var src: Texture2D = load("res://assets/ui/light.png")
		var img := src.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(GLOW_SIZE, GLOW_SIZE, Image.INTERPOLATE_CUBIC)
		_glow = ImageTexture.create_from_image(img)
	return _glow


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
	grabber_area.expand_margin_right = MIN_OFFSET / 2
	
	#slider.custom_minimum_size = Vector2(200,100)
	#slider.size = Vector2(200,10)
	slider.add_theme_stylebox_override("slider", slider_style)
	slider.add_theme_stylebox_override("grabber_area", grabber_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", grabber_area)
	# glow at the tip of the bar, scaled to the bar thickness
	# The real grabber is a tiny transparent image, so the bar can reach both ends of
	# the slider; the glow is a separate child that follows the end of the bar.
	var blank := ImageTexture.create_from_image(Image.create_empty(MIN_OFFSET, 2, false, Image.FORMAT_RGBA8))
	slider.add_theme_icon_override("grabber", blank)
	slider.add_theme_icon_override("grabber_highlight", blank)
	if _glow_rect == null:
		_glow_rect = TextureRect.new()
		_glow_rect.texture = _glow_texture()
		_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow_rect.modulate.a = GLOW_ALPHA
		_glow_rect.size = Vector2(GLOW_SIZE, GLOW_SIZE)
		slider.add_child(_glow_rect)
		slider.value_changed.connect(func(_v): _place_glow())
		slider.resized.connect(_place_glow)
		slider.changed.connect(_place_glow)
		slider.draw.connect(_place_glow)  # also runs when the value is set with signals blocked
	_place_glow()


var _glow_rect: TextureRect = null

func _place_glow() -> void:
	if _glow_rect == null:
		return
	_glow_rect.visible = value != null  # no glow while no value is set
	var range_v: float = slider.max_value - slider.min_value
	var ratio: float = 0.0 if range_v <= 0.0 else (slider.value - slider.min_value) / range_v
	var end_x: float = MIN_OFFSET + ratio * (slider.size.x - MIN_OFFSET)
	_glow_rect.position = Vector2(end_x - GLOW_SIZE * 0.5 - GLOW_SHIFT, (slider.size.y - GLOW_SIZE) * 0.5)


func set_symptom(id_new, label_text, min_value, max_value, positive_new, value_new, note_new, flag_text):
	id = id_new
	min = float(min_value)
	max = float(max_value)
	
	label.text = label_text
	slider.set_block_signals(true)
	slider.min_value = min_value
	slider.step = 0.01  # values typed on the numpad may have 2 decimals; sliding itself snaps to whole numbers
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
	unit = str(Data.set1.get(id_new, {}).get("unit", "")).strip_edges()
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
	_update_color_smiley()
	_apply_unit()
	_place_glow()


## A custom unit (e.g. "kg", "°C", "💧") replaces the value-dependent smiley and stays the same for every value.
func _apply_unit() -> void:
	if unit == "":
		return
	final.text = unit
	final.self_modulate = Color(1, 1, 1, 1)
	final.add_theme_color_override("font_color", Data.color_font_dim)
	final.add_theme_font_size_override("font_size", 100 if unit.length() <= 2 and unit.unicode_at(0) > 0x2000 else 44)


func _update_color_smiley():
	
	if value == null:
		final.text = "😄"
		final.self_modulate = Color(1,1,1,0)
		grabber_area.bg_color = Color(1, 1, 1, 0)  # empty bar while no value is set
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
	# the bar symbols of "amount" take the bar color (emojis keep their own colors)
	if positive == 2:
		final.add_theme_color_override("font_color", _purple_blue(rel, offset))
	else:
		final.remove_theme_color_override("font_color")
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


# ---------------------------------------------------------------- touch on the slider
# The slider itself ignores touches (Godot's slider jumps to the finger on touch-down,
# which changed values by accident while scrolling the list). A transparent layer on top
# decides: mostly vertical movement -> the list scrolls; a clear sideways drag -> the
# slider follows the finger. A tap alone changes nothing (the number pad is for typing).

const SLIDE_START := 5.0  # px of sideways movement before the slider moves (list scrolls after 24)

var _touch: Control
var _t_press := Vector2.ZERO
var _t_decided := false
var _t_sliding := false
var _value_before = null


func _setup_slider_touch() -> void:
	slider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# the slider's holder is a plain Control, which would swallow the touch: let it pass
	# on to the list, so a vertical swipe that starts on a slider scrolls the list
	slider.get_parent().mouse_filter = Control.MOUSE_FILTER_PASS
	_touch = Control.new()
	_touch.mouse_filter = Control.MOUSE_FILTER_PASS
	slider.get_parent().add_child(_touch)
	_touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch.gui_input.connect(_on_slider_touch)


func _on_slider_touch(ev: InputEvent) -> void:
	if UI.is_press(ev):
		_t_press = ev.position
		_t_decided = false
		_t_sliding = false
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var d: Vector2 = ev.position - _t_press
		if not _t_decided and d.length() > SLIDE_START:
			_t_decided = true
			_t_sliding = abs(d.x) > abs(d.y) * 1.5
			if _t_sliding:
				_value_before = value
		if _t_sliding:
			_touch.accept_event()  # don't scroll the list while sliding
			_slide_to(ev.global_position.x)
	elif UI.is_release(ev):
		if _t_sliding:
			_touch.accept_event()
			_on_h_slider_drag_ended(true)
			_offer_undo(_value_before)
		_t_decided = false
		_t_sliding = false


func _slide_to(global_x: float) -> void:
	var gw := 0.0
	var g: Texture2D = slider.get_theme_icon("grabber")
	if g != null:
		gw = g.get_width()
	var lx: float = global_x - slider.global_position.x
	var span: float = max(1.0, slider.size.x - gw)
	var ratio: float = clamp((lx - gw) / span, 0.0, 1.0)
	slider.value = slider.min_value + round(ratio * (slider.max_value - slider.min_value))
	if value == null:
		_on_h_slider_value_changed(slider.value)  # first value: value_changed may not fire for 0


## Shows "Energy: 6 → 4  Undo" after a change by sliding
var _undo_origin = null  # value before the first of several quick changes


func _offer_undo(before) -> void:
	var key := "slider:" + str(id)
	if UndoToast.active_key() == key:
		before = _undo_origin  # undo goes back to before the first change
	else:
		_undo_origin = before
	var now = value
	if before == now or (before != null and now != null and abs(float(before) - float(now)) < 0.0001):
		if UndoToast.active_key() == key:
			UndoToast.dismiss()  # moved back to where it was: nothing to undo
		return
	var a := "–" if before == null else Store.format_value(before)
	var b := "–" if now == null else Store.format_value(now)
	var my_id = id
	var restore = before
	var day: String = Data.year_month_day
	UndoToast.show_change("%s: %s → %s" % [label.text, a, b], func(): _restore_value(my_id, restore, day), key)


func _restore_value(for_id, v, day: String) -> void:
	# the card may have been reused for another day meanwhile: never write into that day
	if not is_instance_valid(self) or id != for_id or Data.year_month_day != day:
		return
	slider.set_block_signals(true)
	if v == null:
		value = null
		slider.value = 0
		value_node.text = "–"
		Data.symptoms_dict[id].v = null
	else:
		value = float(v)
		slider.value = v
		value_node.text = Store.format_value(v)
		Data.symptoms_dict[id].v = _normalize_value(float(v))
	slider.set_block_signals(false)
	_update_color()
	Data.node_log.log1.auto_save()
	Data.node_log.log1.update_group_counts()
