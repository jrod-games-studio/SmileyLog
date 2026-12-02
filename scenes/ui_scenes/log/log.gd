extends Control

@onready var log1 = get_node("MarginContainer/VBoxContainer/Middle/Log1")
@onready var log2 = get_node("MarginContainer/VBoxContainer/Middle/Log2")

@onready var save_button = get_node("MarginContainer/VBoxContainer/Bottom/MarginContainer/HBoxContainer/ButtonSave")

@onready var symptom_node = get_node("MarginContainer/VBoxContainer/Middle/Log1/MarginContainer/ScrollContainer/VBoxContainer")

@onready var space_bottom_l = get_node("MarginContainer/VBoxContainer/Bottom/MarginContainer/HBoxContainer/Space0")
@onready var space_bottom_r = get_node("MarginContainer/VBoxContainer/Bottom/MarginContainer/HBoxContainer/Space1")


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_process(false)
	
	_set_style()
	
	_disable_save_button()
	show_log1_log2()


func activate():
	self.show()
	show_log1_log2()
	

func _set_style():
	space_bottom_l.custom_minimum_size = Vector2(Data.margin_side, 0)
	space_bottom_r.custom_minimum_size = Vector2(Data.margin_side, 0)
	
	
func _disable_save_button():
	if false:
		save_button.hide()
		save_button.disabled = true
		save_button.modulate = Color(1, 1, 1, 0.8)


func enable_save_button():
	if false:
		save_button.show()
		save_button.disabled = false
		save_button.modulate = Color(1, 1, 1, 1)


func _on_button_save_pressed() -> void:
	# disable save button
	_disable_save_button()
	
	# save it to json file
	log1.save_data()
	log2.save_data()

		
func show_log1_log2():
	if Data.mode_log1_log2 == 1:
		log2.hide()
		log1.activate()
	if Data.mode_log1_log2 == 2:
		log1.hide()
		log2.activate()		
