extends Button


#@onready var panel = get_node("PanelContainer")
@onready var weekday = get_node("VBoxContainer/Weekday")
@onready var day_month = get_node("VBoxContainer/DayMonth")
@onready var year = get_node("VBoxContainer/Year")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_style(40, 8)
	for l in [weekday, day_month, year]:
		l.add_theme_color_override("font_color", Data.color_button_font)

	
func _set_style(corner=40, border=8):
	# flat accent card, no shadow
	var normal := UI.box(Data.color_area, corner)
	var pressed := UI.box(Data.color_area.lerp(Data.color_font, 0.15), corner)
	self.add_theme_stylebox_override("normal", normal)
	self.add_theme_stylebox_override("hover", normal)
	self.add_theme_stylebox_override("pressed", pressed)
	self.add_theme_stylebox_override("disabled", UI.box(Data.color_sep1, corner))
	self.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func set_date(weekday_new: String, day_month_new: String, year_new: String):
	weekday.text = weekday_new
	day_month.text = day_month_new
	year.text = year_new
	
