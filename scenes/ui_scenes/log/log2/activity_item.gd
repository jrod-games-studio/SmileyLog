extends Control

@onready var button = get_node("MarginContainer/HBoxContainer/Button")
@onready var line_edit = get_node("MarginContainer/HBoxContainer/Button/LineEdit")
@onready var button_color = get_node("ColorPickerButton")
@onready var panel_color = get_node("MarginContainer/HBoxContainer/ColorPart")

var label = ""
var color = ""
var id = ""

var flag_is_pressed = false
var flag_is_editing = false
var cnt = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_edit_activate(false)

func _process(delta: float):
	if flag_is_pressed:
		cnt += delta
		if cnt >= 1:
			cnt = 0
			flag_is_pressed = false
			_edit_activate(true)
	else:
		cnt = 0

func set_style(id_new: String, color_new: Color, label_new: String):

	id = id_new
	color = color_new
	label = label_new
		
	var corner = 20
	var border = 8
	var darker := color_new.darkened(Data.color_darken)
	
	var normal := StyleBoxFlat.new()
	normal.bg_color = Data.color_field#color_new
	normal.set_corner_radius_all(corner)
	
	# Should be transparent in order to see pressed button normally!
	var focus := normal.duplicate()
	focus.bg_color = Color(1,1,1,0)
	focus.border_color = Color(1,1,1,0)
	focus.set_corner_radius_all(corner)
	focus.set_border_width_all(border)

	var pressed := normal.duplicate()
	pressed.bg_color = Data.color_field.lerp(Data.color_font, 0.12)
	
	var disabled := pressed.duplicate()
	disabled.bg_color = Data.color_sep1
	disabled.border_color = Data.color_bg

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", focus)
	button.text = label_new
	
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = color_new
	panel_style.set_corner_radius_all(corner)
	
	panel_color.add_theme_stylebox_override("panel", panel_style)
	
	
func set_as_new():
	color = Color(0.42, 0.7, 0.42, 1.0)
	set_style(str(-1), color, label)
	_edit_activate(true)

func _edit_activate(flag: bool):
	if flag:
		flag_is_editing = true
		line_edit.show()
		button_color.show()
		if label == "":
			line_edit.text = tr("New")
		else:
			line_edit.text = label
	else:
		flag_is_editing = false
		line_edit.hide()
		button_color.hide()

func _update_activity_dict():
	if id == "-1":
		# nothing to update
		return
	Data.set2[id] = {
		"label": label,
		"color": color.to_html(false) # from hsv to RRGGBB
		}		

func _on_button_pressed() -> void:
	flag_is_pressed = false
	if flag_is_editing:
		return
		
	var parent = self.get_parent()

	if parent == Data.node_log.log2.node_activity.all_activities:#parent.name == "AllActivities":
		_move_from_all_to_sel(parent)
	if parent == Data.node_log.log2.node_activity.sel_activities:#parent.name == "SelActivity":
		_move_from_sel_to_all(parent)
	Data.node_log.log2.auto_save()

func _on_button_button_down() -> void:
	flag_is_pressed = true

## Tapping an activity in the list adds an entry to the time span and keeps it
## in the list, so the same activity can be added several times
## (e.g. two cigarettes in one hour).
func _move_from_all_to_sel(_parent):
	_enable_save_button()
	var sel = Data.node_log.log2.node_activity.sel_activities
	var copy = load("res://scenes/ui_scenes/log/log2/activity_item.tscn").instantiate()
	sel.add_child(copy)
	copy.set_style(id, color, label)
	# small feedback on the tapped item
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(1.3, 1.3, 1.3), 0.08)
	tw.tween_property(self, "modulate", Color(1, 1, 1), 0.15)


## Tapping an entry in the time span removes just this one entry
func _move_from_sel_to_all(parent):
	_enable_save_button()
	parent.remove_child(self)
	queue_free()


func _on_line_edit_text_submitted(new_text: String) -> void:
	line_edit.text = label
	_edit_activate(false)
	#line_edit.hide()
	label = new_text
	#color = _get_random_color()
	if id == "-1":
		id = Store.next_id(Data.set2)  # never reuse ids of existing (or hidden) activities
	set_style(id, color, label)
	_update_activity_dict()
	_enable_save_button()
	Data.node_log.log2.auto_save()
	
func _get_random_color():
	var offset = 0.4
	var hue = lerp(0.0, 1.1, randf_range(0.0,1.0))  # green → red
	var saturation = 1.0 - offset
	var brightness = 1.0 # brightness
	return Color.from_hsv(hue, saturation, brightness)


func _on_color_picker_button_color_changed(color_new: Color) -> void:
	line_edit.text = label
	color = color_new
	_update_activity_dict()
	set_style(id, color, label)
	_enable_save_button()

func _enable_save_button():
	Data.node_log.enable_save_button()

func _on_line_edit_text_changed(new_text: String) -> void:
	label = new_text
	set_style(id, color, label)
	_update_activity_dict()
	_enable_save_button()
