extends Control

@onready var button = get_node("MarginContainer/HBoxContainer/Button")
@onready var line_edit = get_node("MarginContainer/HBoxContainer/Button/LineEdit")
@onready var button_color = get_node("ColorPickerButton")
@onready var panel_color = get_node("MarginContainer/HBoxContainer/ColorPart")

const ITEM_SCENE := preload("res://scenes/ui_scenes/log/log2/activity_item.tscn")

var label = ""
var color = ""
var id = ""

var flag_is_pressed = false
var flag_is_editing = false
var cnt = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_edit_activate(false)

# Existing activities are changed only in Setup (no long-press editing here).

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
	# The card this item belongs to (not "the card edited last": with several cards
	# open the global reference can point to another one).
	var card = _owner_card()
	if card != null:
		Data.node_log.log2.node_activity = card

	if card != null and parent == card.all_activities:
		_move_from_all_to_sel(parent)
	elif card != null and parent == card.sel_activities and card.button_edit.button_pressed:
		_move_from_sel_to_all(parent)  # entries are removed only while the pencil is on
	Data.node_log.log2.auto_save()

func _on_button_button_down() -> void:
	flag_is_pressed = true

## Tapping an activity in the list adds an entry to the time span and keeps it
## in the list, so the same activity can be added several times
## (e.g. two cigarettes in one hour).
func _move_from_all_to_sel(_parent):
	_enable_save_button()
	var sel = _owner_card().sel_activities
	var copy = load("res://scenes/ui_scenes/log/log2/activity_item.tscn").instantiate()
	sel.add_child(copy)
	copy.set_style(id, color, label)
	copy.set_interactive(true)  # the card is in edit mode
	_fly_to(copy)


## Entries in the time span react to touch only in edit mode, otherwise a swipe over them scrolls the list.
func set_interactive(on: bool) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


## The activity card (activity.gd) this item sits in.
func _owner_card():
	var n: Node = get_parent()
	while n != null:
		if "sel_activities" in n and "all_activities" in n:
			return n
		n = n.get_parent()
	return null


## Feedback for a tap: the item is pushed in like a button and a copy flies up into the
## time-range card, which may be scrolled out of view (then it flies to the top edge of the list).
func _fly_to(target: Control) -> void:
	# Everything below must not depend on this picker item staying alive (it is freed when the
	# picker is rebuilt, e.g. by a save): otherwise the new entry would stay invisible.
	var tree := get_tree()
	var src_pos := global_position
	var src_size := size
	var src_id = id
	var src_color = color
	var src_label = label
	target.modulate.a = 0.0  # shown when the flying copy arrives
	tree.create_timer(1.6).timeout.connect(func():  # safety net
		if is_instance_valid(target):
			target.modulate.a = 1.0)
	# button push
	pivot_offset = size * 0.5
	var push := create_tween()
	push.tween_property(self, "scale", Vector2(1.18, 1.18), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	push.tween_property(self, "scale", Vector2(1, 1), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tree.create_timer(0.22).timeout  # the flight starts when the item is back at its normal size
	if not is_instance_valid(target):
		return

	var fly := ITEM_SCENE.instantiate()
	fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree.root.add_child(fly)
	fly.set_style(src_id, src_color, src_label)
	for n in [fly.get_node("MarginContainer"), fly.get_node("MarginContainer/HBoxContainer"), fly.get_node("MarginContainer/HBoxContainer/Button"), fly.get_node("MarginContainer/HBoxContainer/ColorPart")]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly.set_process(false)
	fly.size = src_size
	fly.pivot_offset = src_size * 0.5
	fly.global_position = src_pos
	fly.z_index = 100
	await tree.process_frame
	await tree.process_frame  # layout of the new entry
	if not is_instance_valid(target) or not is_instance_valid(fly):
		if is_instance_valid(fly): fly.queue_free()
		if is_instance_valid(target): target.modulate.a = 1.0
		return
	var dest: Vector2 = target.global_position
	var view: Rect2 = target.get_viewport().get_visible_rect()
	var sc = Data.node_log.log2.get_node_or_null("MarginContainer/ScrollContainer")
	var top: float = sc.global_position.y if sc != null else 0.0
	var bottom: float = sc.global_position.y + sc.size.y if sc != null else view.size.y
	var arrives := true
	if dest.y < top or dest.y > bottom - 40:
		dest.y = top + 8  # card is out of view: fly to the top edge
		arrives = false
	var tw := fly.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fly, "global_position", dest, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fly, "scale", Vector2(0.8, 0.8) if not arrives else Vector2(1, 1), 0.45)
	if not arrives:
		tw.tween_property(fly, "modulate:a", 0.0, 0.2).set_delay(0.3)
	await tree.create_timer(0.47).timeout
	if is_instance_valid(target):
		target.modulate.a = 1.0
		if arrives:
			target.pivot_offset = target.size * 0.5
			var pop := target.create_tween()
			pop.tween_property(target, "scale", Vector2(1.08, 1.08), 0.07)
			pop.tween_property(target, "scale", Vector2(1, 1), 0.1)
	if is_instance_valid(fly):
		fly.queue_free()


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
