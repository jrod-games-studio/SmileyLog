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
	# One control draws all numbers (much faster than one Label per number).
	# Slots: 0 = empty padding, 1...n = numbers, n+1 = empty padding.
	for c in item_node.get_children():
		c.queue_free()
	strip = WheelStrip.new()
	strip.texts = []
	for i in range(value_start, value_end + 1, value_step):
		strip.texts.append("%02d" % i)
	strip.item_h = custom_minimum_y
	strip.custom_minimum_size.y = _count() * custom_minimum_y
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_node.add_child(strip)
	item_node.custom_minimum_size.y = _count() * custom_minimum_y


var strip: WheelStrip = null


## number of slots including the two paddings
func _count() -> int:
	return 0 if strip == null else strip.texts.size() + 2


func set_value(value_new: String):
	self.value = value_new
	
	# IMPORTANT, WAIT UNTIL READY, OTHERWISE SIZE.Y WILL BE ZERO
	while strip == null or strip.size.y <= 0 or scroll.size.y <= 0:
		await get_tree().process_frame
		
	var item_h = _get_item_height(item_node) 
	var viewport_h = scroll.size.y

	# scroll to value
	var k: int = strip.texts.find(value_new) if strip != null else -1
	if k >= 0:
		var idx_new = k + 1
		scroll.set_block_signals(true)
		var pos = idx_new * item_h - viewport_h * 0.5 + item_h * 0.5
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
	
	# prevent the wheel from going beyond the last number
	idx = clamp(idx, 1, _count() - 2)
	return idx
	
## Marks the number in slot selected_idx as chosen (drawn bigger and brighter)
func _update_highlight(selected_idx: int):
	if strip == null or selected_idx < 1 or selected_idx > strip.texts.size():
		return
	value = strip.texts[selected_idx - 1]
	if strip.selected != selected_idx:
		strip.selected = selected_idx
		strip.queue_redraw()

func _get_item_height(_vbox: VBoxContainer) -> float:
	if _count() == 0 or strip.size.y <= 0:
		return 0.0
	return strip.size.y / _count()

func _on_scroll_container_scroll_ended() -> void:
	is_scrolling = false
	var idx = _snap_scroll()
	_update_highlight(idx)
	Data.node_log.enable_save_button()
	Data.node_log.log2.auto_save()

	


func _on_scroll_container_scroll_started() -> void:
	is_scrolling = true
