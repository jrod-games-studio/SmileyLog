extends Control

@onready var button_log1 = get_node("MarginContainer/HBoxContainer/ButtonLog1")
@onready var button_log2 = get_node("MarginContainer/HBoxContainer/ButtonLog2")

@onready var sep = get_node("Sep1")

@onready var space_l = get_node("MarginContainer/HBoxContainer/Space0")
@onready var space_r = get_node("MarginContainer/HBoxContainer/Space1")


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_set_style()
	# show the mode that is actually active (e.g. after a theme change)
	if Data.mode_log1_log2 == 2:
		enable_log1_button()
	else:
		enable_log2_button()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _set_style():
	sep.color = Data.color_sep1
	UI.set_button_icon(button_log1, "mode_day", "🙂", 64, Data.color_font_dim)
	UI.set_button_icon(button_log2, "mode_time", "🕒", 64, Data.color_font_dim)
	_style_tab(button_log1)
	_style_tab(button_log2)
	# names next to the icons
	for pair in [[button_log1, "Daily check-in", "mode_day", "🙂"], [button_log2, "Timeline", "mode_time", "🕒"]]:
		# without an icon image (emoji style) the emoji is part of the text
		var emoji: String = "" if UI.icon_texture(pair[2]) != null else pair[3]
		if Data.show_labels:
			pair[0].text = (emoji + "  " if emoji != "" else "") + tr(pair[1])
		else:
			pair[0].text = emoji
		pair[0].set_meta("emoji_only", emoji != "" and not Data.show_labels)
		pair[0].add_theme_font_size_override("font_size", 48 if pair[0].get_meta("emoji_only", false) else 32)
		pair[0].icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if Data.show_labels else HORIZONTAL_ALIGNMENT_CENTER
		pair[0].alignment = HORIZONTAL_ALIGNMENT_CENTER
		pair[0].add_theme_constant_override("h_separation", 14)
		pair[0].add_theme_color_override("font_color", Data.color_font_dim)
		pair[0].add_theme_color_override("font_hover_color", Data.color_font_dim)


## Like the main menu buttons: outline only, the selected tab gets the second
## accent color. (The selected tab is "disabled" because tapping it again does nothing.)
func _style_tab(b: Button) -> void:
	var normal := UI.box(Data.color_bg, 40, 8, Data.color_sep1)
	var selected := UI.box(Color(Data.color_area2, 0.12), 40, 8, Data.color_area2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", selected)
	b.add_theme_stylebox_override("disabled", selected)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if UI.icon_tintable("mode_day"):
		b.add_theme_color_override("icon_disabled_color", Data.color_area2)
	else:
		b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1))
		b.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.6))
	b.add_theme_color_override("font_disabled_color", Data.color_area2)
	space_l.custom_minimum_size = Vector2(Data.margin_side, 0)
	space_r.custom_minimum_size = Vector2(Data.margin_side, 0)

func enable_log1_button():
	# called when mode 2 is active: tab 2 shows as selected
	button_log1.disabled = false
	button_log2.disabled = true
	
func enable_log2_button():
	button_log1.disabled = true
	button_log2.disabled = false

func _on_button_log_1_pressed() -> void:
	enable_log2_button()
	Data.mode_log1_log2 = 1
	_refresh()

func _on_button_log_2_pressed() -> void:
	enable_log1_button()
	Data.mode_log1_log2 = 2
	_refresh()
	
func _refresh():
	UndoToast.dismiss()
	if Data.menu == 1:
		Data.node_log.show_log1_log2()
	if Data.menu == 2:
		Data.node_chart.show_log1_log2()
	if Data.menu == 3:
		Data.node_mod.show_log1_log2()
