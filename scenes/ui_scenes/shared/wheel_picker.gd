extends Control

@onready var item_node = get_node("PanelContainer/ScrollContainer/VBoxContainer")
@onready var panel = get_node("PanelContainer")
@onready var scroll = get_node("PanelContainer/ScrollContainer")

var custom_minimum_y = 100

var value_start = 0
var value_end = 0
var value_step = 1
var value = ""

var is_scrolling = false
var transparent_bg = false  # true when the parent draws a common box (time picker)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_set_style()

func _process(delta: float) -> void:
	if is_scrolling:
		var idx = _get_current_idx()
		_update_highlight(idx)
		

func edit_activate(flag):
	if flag:
		scroll.mouse_filter = Control.MOUSE_FILTER_STOP
		self.modulate = Color(1,1,1,1)
	else:
		scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		self.modulate = Color(1,1,1,0.75)
	
func _set_style():
	var corner = 40
	var border = 8
	
	# Panel
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0, 0, 0, 0) if transparent_bg else Data.color_bg
	panel_style.border_color = Color(0, 0, 0, 0) if transparent_bg else Data.color_sep2
	panel_style.set_corner_radius_all(corner)
	panel_style.set_border_width_all(border)
	panel.add_theme_stylebox_override("panel", panel_style)


func init(value_start_new=0, value_end_new=23, value_step_new=1):
	value_start = value_start_new
	value_end = value_end_new
	value_step = value_step_new
	
	for i in range(value_start, value_end+1):	
		
		# add padding
		if i == value_start:
			var pad = Control.new()
			pad.custom_minimum_size.y = int(custom_minimum_y)
			pad.set_meta("is_padding", true)
			item_node.add_child(pad)
		
		# add label
		var lbl = Label.new()
		lbl.text = "%02d" % i
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.custom_minimum_size.y = custom_minimum_y
		lbl.add_theme_font_size_override("font_size", 60)
		lbl.set_meta("is_padding", false)
		item_node.add_child(lbl)
		
		# add padding
		if i == value_end:
			var pad = Control.new()
			pad.custom_minimum_size.y = int(custom_minimum_y)
			pad.set_meta("is_padding", true)
			item_node.add_child(pad)



	var needed_h = item_node.get_child_count() * custom_minimum_y
	item_node.custom_minimum_size.y = needed_h

func set_value(value_new: String):
	self.value = value_new
	
	# IMPORTANT, WAIT UNTIL READY, OTHERWISE SIZE.Y WILL BE ZERO
	while item_node.size.y <= 0 or scroll.size.y <= 0:
		await get_tree().process_frame
		
	var item_h = _get_item_height(item_node) 
	var viewport_h = scroll.size.y

	# scroll to value
	for idx in range(item_node.get_child_count()):
		var child = item_node.get_child(idx)
		
		# scip padding elements at beginning and end
		if child.get_meta("is_padding"):
			continue
			
		if child.text == value_new:
			var idx_new = idx
			scroll.set_block_signals(true)
			var pos = idx_new * item_h - viewport_h * 0.5 + item_h * 0.5 #+ int(self.custom_minimum_y*0.2)
			scroll.call_deferred("set", "scroll_vertical", pos)
			scroll.set_block_signals(false)
			_update_highlight(idx_new)
	
func _snap_scroll() -> int:
	var item_h = _get_item_height(item_node) 
	var viewport_h = scroll.size.y
	var idx = _get_current_idx()

	scroll.set_block_signals(true)
	scroll.scroll_vertical = idx * item_h - viewport_h * 0.5 + item_h * 0.5 # + int(self.custom_minimum_y*0.2)
	scroll.set_block_signals(false)

	return idx
	
func _get_current_idx():
	var item_h = _get_item_height(item_node) 
	var viewport_h = scroll.size.y
	var center_y = scroll.scroll_vertical + viewport_h * 0.3

	var idx = int(round((center_y / item_h)))
	
	# prevent wheel to go beyond number 59
	if idx > value_end+1:
		idx = value_end+1
	return idx
	
func _update_highlight(selected_idx: int):
	for i in item_node.get_child_count():
		var lbl = item_node.get_child(i)
		
		if lbl.get_meta("is_padding"):
			continue
		
		if i == selected_idx:
			lbl.modulate = Color(1,1,1,1)
			lbl.add_theme_font_size_override("font_size", 70)
			value = lbl.text
		else:
			lbl.modulate = Color(1,1,1,0.25)
			lbl.add_theme_font_size_override("font_size", 60)

func _get_item_height(vbox: VBoxContainer) -> float:
	if vbox.get_child_count() == 0:
		return 0.0
	var item_h = vbox.size.y / vbox.get_child_count()
	return item_h

func _on_scroll_container_scroll_ended() -> void:
	is_scrolling = false
	var idx = _snap_scroll()
	_update_highlight(idx)
	Data.node_log.enable_save_button()
	Data.node_log.log2.auto_save()

	


func _on_scroll_container_scroll_started() -> void:
	is_scrolling = true
