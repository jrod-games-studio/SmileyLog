extends Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	self.disabled = true
	set_style()

func set_style(corner=40, border=8):
	# flat accent button (same style as the other new buttons, no shadow)
	var normal := UI.box(Data.color_area, corner)
	var pressed := UI.box(Data.color_area.lerp(Data.color_font, 0.15), corner)
	self.add_theme_stylebox_override("normal", normal)
	self.add_theme_stylebox_override("hover", normal)
	self.add_theme_stylebox_override("pressed", pressed)
	self.add_theme_stylebox_override("disabled", UI.box(Data.color_sep1, corner))
	self.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
