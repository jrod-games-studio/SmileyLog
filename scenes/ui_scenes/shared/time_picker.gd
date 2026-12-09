extends Control

@onready var hh = get_node("MarginContainer/HBoxContainer/WheelHH")
@onready var mm = get_node("MarginContainer/HBoxContainer/WheelMM")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# one common rounded box behind hours and minutes
	hh.transparent_bg = true
	mm.transparent_bg = true
	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UI.box(Data.color_bg, 36))
	add_child(box)
	move_child(box, 0)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$MarginContainer/HBoxContainer.add_theme_constant_override("separation", 0)
	init()


func init():
	hh.init(0,23,1)
	mm.init(0,59,1)

func get_hh():
	return hh.value
	
func get_mm():
	return mm.value
	
func set_hh(value_new: String):
	hh.set_value(value_new)
	
func set_mm(value_new: String):
	mm.set_value(value_new)

func edit_activate(flag):
		hh.edit_activate(flag)
		mm.edit_activate(flag)
