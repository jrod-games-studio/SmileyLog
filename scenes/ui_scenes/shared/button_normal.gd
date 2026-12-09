extends Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_style()

func set_style(corner=40, border=8):
	
	var normal := StyleBoxFlat.new()
	normal.bg_color = Data.color_bg
	normal.set_corner_radius_all(corner)
	normal.set_border_width_all(border)
	normal.border_color = Data.color_sep1
	
	# Should be transparent in order to see pressed button normally!
	var focus := normal.duplicate()
	focus.bg_color = Color(1,1,1,0)
	focus.border_color = Color(1,1,1,0)
	focus.set_corner_radius_all(corner)
	focus.set_border_width_all(border)

	var pressed := normal.duplicate()
	pressed.bg_color = Data.color_field
	pressed.border_color = Data.color_area
	pressed.set_corner_radius_all(corner)
	pressed.set_border_width_all(border)
	
	var disabled := normal.duplicate()
	disabled.bg_color = Data.color_bg
	disabled.border_color = Data.color_sep2
	disabled.set_corner_radius_all(corner)
	disabled.set_border_width_all(border)

	self.add_theme_stylebox_override("normal", normal)
	self.add_theme_stylebox_override("hover", normal)
	self.add_theme_stylebox_override("pressed", pressed)
	self.add_theme_stylebox_override("disabled", disabled)
	self.add_theme_stylebox_override("focus", focus)
