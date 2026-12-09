extends Button


#@onready var panel = get_node("PanelContainer")
@onready var weekday = get_node("VBoxContainer/Weekday")
@onready var day_month = get_node("VBoxContainer/DayMonth")
@onready var year = get_node("VBoxContainer/Year")

# Called when the node enters the scene tree for the first time.
var icon_node: Control


func _ready() -> void:
	_set_style(40, 8)
	weekday.add_theme_color_override("font_color", Data.color_area)
	weekday.add_theme_font_size_override("font_size", 32)
	day_month.add_theme_color_override("font_color", Data.color_font)
	day_month.add_theme_font_size_override("font_size", 48)
	day_month.add_theme_font_override("font", UI.bold_font())
	year.add_theme_color_override("font_color", Data.color_font_dim)
	year.add_theme_font_size_override("font_size", 28)
	# small calendar icon: shows that the card opens the calendar
	icon_node = UI.icon("calendar", "📅", 40, Data.color_font_dim)
	add_child(icon_node)
	icon_node.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	icon_node.offset_left = -64
	icon_node.offset_right = -24
	icon_node.offset_top = -20
	icon_node.offset_bottom = 20


func _set_style(corner=40, border=8):
	# calm card (the date itself is the highlight, not the background)
	var normal := UI.box(Data.color_sep2, corner)
	var pressed := UI.box(Data.color_sep2.lerp(Data.color_font, 0.1), corner)
	self.add_theme_stylebox_override("normal", normal)
	self.add_theme_stylebox_override("hover", normal)
	self.add_theme_stylebox_override("pressed", pressed)
	self.add_theme_stylebox_override("disabled", UI.box(Data.color_sep1, corner))
	self.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## relative: "Today", "Yesterday", "3 days ago" ...; main: "Sunday, 6 December"
func set_date(relative: String, main: String, year_text: String):
	weekday.text = relative
	day_month.text = main
	year.text = year_text
	year.visible = year_text != ""
