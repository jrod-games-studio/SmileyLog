extends Control

@onready var log1 = get_node("ModLog1")
@onready var log2 = get_node("ModLog2")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass


func activate():
	self.show()
	show_log1_log2()
	
		
func show_log1_log2():
	if Data.mode_log1_log2 == 1:
		log2.hide()
		log1.activate()
	if Data.mode_log1_log2 == 2:
		log1.hide()
		log2.activate()		
