extends Control

@onready var text_node = get_node("MarginContainer/PanelContainer/VBoxContainer/MarginContainer/TextEdit")
@onready var panel = get_node("MarginContainer/PanelContainer")

var id = ""
var small_note = null # this holds a reference to the small note text edit field 

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	self.hide()
	Data.node_log_note = self
	_set_style()
	_set_style_text_edit()

func _set_style():
	var corner = 40
	var border = 8
	var normal := StyleBoxFlat.new()
	normal.bg_color = Data.color_sep2#Data.color_bg
	normal.set_corner_radius_all(corner)
	normal.set_border_width_all(border)
	normal.border_color = Data.color_sep1
	panel.add_theme_stylebox_override("panel", normal)

func _set_style_text_edit(corner=40, border=8):
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Data.color_bg
	panel_style.border_color = Data.color_bg #Data.color_sep2
	panel_style.set_corner_radius_all(corner)
	panel_style.set_border_width_all(border)
	text_node.add_theme_stylebox_override("normal", panel_style)
	text_node.add_theme_stylebox_override("focus", panel_style)

func activate(id_new:String, small_note_new):
	id = id_new
	small_note = small_note_new
	text_node.text = Data.symptoms_dict[id].n
	self.show()


func _on_button_cancel_pressed() -> void:
	self.hide()


func _on_button_ok_pressed() -> void:
	Data.symptoms_dict[self.id].n = text_node.text
	small_note.text = text_node.text
	Data.node_log.enable_save_button()
	
	Data.node_log.log1.auto_save()

	self.hide()
