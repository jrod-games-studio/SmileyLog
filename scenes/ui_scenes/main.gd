# TODO
# - export: csv
# - export: gui (new buttons)
# - mod: add log1 log2 screen
# - mod: add cathegories in log2
# - chart: pie chart: text list left and right from circle, bottom: counts

extends Control

@onready var scene_node = get_node("MarginContainer/VBoxContainer/Mid")
@onready var node_log = get_node("MarginContainer/VBoxContainer/Mid/Log")
@onready var node_mod = get_node("MarginContainer/VBoxContainer/Mid/Mod")
@onready var node_chart = get_node("MarginContainer/VBoxContainer/Mid/Chart")
@onready var node_export = get_node("MarginContainer/VBoxContainer/Mid/Export")
@onready var node_debug = get_node("MarginContainer/VBoxContainer/TopTop/TextEdit")

@onready var node_calendar = get_node("MarginContainer/VBoxContainer/Top")
@onready var node_log1_log2_menu = get_node("MarginContainer/VBoxContainer/Mid2")

@onready var save_state = get_node("MarginContainer/VBoxContainer/Bottom/MarginContainer/AnimationPlayer")

@onready var button_log = get_node("MarginContainer/VBoxContainer/Menu/MarginContainer/HBoxContainer/ButtonLog")
@onready var button_mod = get_node("MarginContainer/VBoxContainer/Menu/MarginContainer/HBoxContainer/ButtonMod")
@onready var button_chart = get_node("MarginContainer/VBoxContainer/Menu/MarginContainer/HBoxContainer/ButtonChart")
@onready var button_export = get_node("MarginContainer/VBoxContainer/Menu/MarginContainer/HBoxContainer/ButtonExport")

@onready var space_l = get_node("MarginContainer/VBoxContainer/Menu/MarginContainer/HBoxContainer/Space0")
@onready var space_r = get_node("MarginContainer/VBoxContainer/Menu/MarginContainer/HBoxContainer/Space4")

@onready var loading_overlay = get_node("LoadingOverlay")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_process(false)
	Data.node_main = self
	Data.register_node_main(self)
	Data.node_log = node_log
	Data.node_mod = node_mod
	Data.node_chart = node_chart
	Data.node_export = node_export
	_swap_nav_order()
	_set_style()
	_setup_safe_area()
	_activate_scene(["Log", "Chart", "Mod", "Export"][clamp(Data.menu_after_reload, 1, 4) - 1])
	Data.menu_after_reload = 1


## Menu order: Log, Setup, Insights, More (default) or Log, Insights, Setup, More (setting in tab 4;
## the scene file has Insights before Setup).
func _swap_nav_order() -> void:
	var hb: Node = button_chart.get_parent()
	var ic := button_chart.get_index()
	var im := button_mod.get_index()
	if (Data.menu_order == "setup") == (im > ic):
		hb.move_child(button_mod, ic)
		hb.move_child(button_chart, im)


func _set_style():
	$ColorRect.color = Data.color_bg
	$MarginContainer/VBoxContainer/Menu/Sep.color = Data.color_sep1
	
	# own icons for the menu if available (assets/icons), else keep the emojis
	for pair in [[button_log, "nav_log"], [button_chart, "nav_chart"], [button_mod, "nav_settings"], [button_export, "nav_more"]]:
		var lbl: Label = pair[0].get_node("Label")
		if UI.icon_texture(pair[1]) != null:
			lbl.text = ""
			var ic := UI.icon(pair[1], "", 68)
			pair[0].add_child(ic)
			ic.set_anchors_preset(Control.PRESET_CENTER)
			ic.offset_left = -34
			ic.offset_right = 34
			# with captions the icon sits higher, without them it is centered
			ic.offset_top = -52 if Data.show_labels else -34
			ic.offset_bottom = 16 if Data.show_labels else 34
			pair[0].set_meta("icon", ic)
		# text label under the icon (standard Android navigation bar)
		var cap := UI.label(NAV_NAMES[pair[1]], 26, Data.color_font_dim, HORIZONTAL_ALIGNMENT_CENTER)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair[0].add_child(cap)
		cap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		cap.offset_left = -90
		cap.offset_right = 90
		cap.offset_top = -50
		cap.offset_bottom = -12
		pair[0].set_meta("caption", cap)
		cap.visible = Data.show_labels
	space_l.custom_minimum_size = Vector2(Data.margin_side,0)
	space_r.custom_minimum_size = Vector2(Data.margin_side,0)

func _activate_scene(scene_name):
	UndoToast.dismiss()
	_tint_nav(scene_name)
	if scene_name == "Log":
		node_calendar.show()
		node_log1_log2_menu.show()
		Data.menu = 1
		button_log.disabled = true
		button_mod.disabled = false
		button_chart.disabled = false
		button_export.disabled = false
		scene_node.get_node("Log").activate()
		scene_node.get_node("Mod").hide()
		scene_node.get_node("Chart").hide()
		scene_node.get_node("Export").hide()
	if scene_name == "Chart":
		node_calendar.show()
		node_log1_log2_menu.show()
		Data.menu = 2
		button_log.disabled = false
		button_mod.disabled = false
		button_chart.disabled = true
		button_export.disabled = false
		scene_node.get_node("Log").hide()
		scene_node.get_node("Mod").hide()
		scene_node.get_node("Chart").activate()
		scene_node.get_node("Export").hide()
	if scene_name == "Mod":
		node_calendar.hide()
		node_log1_log2_menu.show()
		Data.menu = 3
		button_log.disabled = false
		button_mod.disabled = true
		button_chart.disabled = false
		button_export.disabled = false
		scene_node.get_node("Log").hide()
		scene_node.get_node("Mod").activate()
		scene_node.get_node("Chart").hide()
		scene_node.get_node("Export").hide()
	if scene_name == "Export":
		node_calendar.hide()
		node_log1_log2_menu.hide()
		Data.menu = 4
		button_log.disabled = false
		button_mod.disabled = false
		button_chart.disabled = false
		button_export.disabled = true
		scene_node.get_node("Log").hide()
		scene_node.get_node("Mod").hide()
		scene_node.get_node("Chart").hide()
		scene_node.get_node("Export").show()
		
		

const NAV_NAMES := {"nav_log": "Log", "nav_chart": "Insights", "nav_settings": "Setup", "nav_more": ""}  # the three dots need no word


func _tint_nav(active: String) -> void:
	for pair in [[button_log, "Log"], [button_chart, "Chart"], [button_mod, "Mod"], [button_export, "Export"]]:
		if pair[0].has_meta("caption"):
			pair[0].get_meta("caption").add_theme_color_override("font_color", Data.color_area if pair[1] == active else Data.color_font_dim)
	for pair in [[button_log, "Log", "nav_log"], [button_chart, "Chart", "nav_chart"], [button_mod, "Mod", "nav_settings"], [button_export, "Export", "nav_more"]]:
		if pair[0].has_meta("icon"):
			var on: bool = pair[1] == active
			if UI.icon_tintable(pair[2]):
				pair[0].get_meta("icon").modulate = Data.color_area if on else Data.color_font_dim
			else:
				pair[0].get_meta("icon").modulate = Color(1, 1, 1, 1.0 if on else 0.55)


# ---------------------------------------------------------------- safe area
## Keeps the UI out of the camera cutout / status bar (top) and the gesture
## bar (bottom). Android reports these as the display "safe area".
var safe_top: Control
var safe_bottom: Control


func _setup_safe_area() -> void:
	# the page area never draws over the date strip or the menus, even if a page
	# would need more height than the screen has (large text size, short phones)
	scene_node.clip_contents = true
	var vb = get_node("MarginContainer/VBoxContainer")
	safe_top = Control.new()
	safe_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(safe_top)
	vb.move_child(safe_top, 0)
	safe_bottom = Control.new()
	safe_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(safe_bottom)
	get_viewport().size_changed.connect(_update_safe_area)
	_update_safe_area()


func _update_safe_area() -> void:
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return
	var safe := DisplayServer.get_display_safe_area()
	var scale := get_viewport_rect().size.y / float(win.y)
	var top: float = max(0.0, safe.position.y) * scale
	var bottom: float = max(0.0, win.y - safe.end.y) * scale
	if safe.size.y <= 0 or safe.size.y > win.y:
		top = 0.0
		bottom = 0.0
	safe_top.custom_minimum_size.y = top
	safe_bottom.custom_minimum_size.y = bottom


func show_saved():
	save_state.play("fade")

func refresh_all():
	Data.node_log.log1.is_up2date = false
	Data.node_log.log2.is_up2date = false
	Data.node_chart.log1.is_up2date = false
	Data.node_chart.log2.is_up2date = false


func _on_button_log_pressed() -> void:
	_activate_scene("Log")


func _on_button_mod_pressed() -> void:
	_activate_scene("Mod")


func _on_button_chart_pressed() -> void:
	_activate_scene("Chart")


func _on_button_export_pressed() -> void:
	_activate_scene("Export")
