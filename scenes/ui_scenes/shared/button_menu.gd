extends Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_style()

func _set_style():
	
	var corner = 40
	var border = 8
	
	var normal := StyleBoxFlat.new()
	normal.bg_color = Data.color_bg
	normal.set_corner_radius_all(corner)
	normal.set_border_width_all(border)
	normal.border_color = Data.color_sep1

	var pressed := normal.duplicate()
	pressed.bg_color = Data.color_bg
	pressed.border_color = Data.color_area
	pressed.set_corner_radius_all(corner)
	pressed.set_border_width_all(border)
	

	self.add_theme_stylebox_override("normal", normal)
	self.add_theme_stylebox_override("hover", normal)
	self.add_theme_stylebox_override("pressed", pressed)
	self.add_theme_stylebox_override("disabled", pressed)
	self.add_theme_stylebox_override("focus", pressed)
