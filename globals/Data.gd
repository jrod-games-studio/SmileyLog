extends Node

# SmileyLog – daily tracker & journal (formerly "SymptomTracker")

# TODO
# csv export
# test .json Import function.
# better symptom edit (drag+drop), new window for edit attributes
# maybe cathegories (sport, stress ect)
# UI improvement: new buttons, 
# UI improvments: smileys work on any phone?
# UI improvements: menu icons
# chart: add x and y axis. vertical lines every sunday
#
# add android plugin: google payment (or similar) that allows user to pay money as a donation

# sleep duration: duration = (end - start + 24) % 24
# func calc_sleep_hours(start_hour: float, end_hour: float) -> float:
#    return fmod((end_hour - start_hour + 24.0), 24.0)

# https://www.reddit.com/r/godot/comments/17rebyb/made_a_pie_chart_with_godot_here_is_the_code_and/

var node_main = null
var node_log = null
var node_log_note = null
var node_mod = null
var node_chart = null
var node_export = null

signal node_main_ready(node: Node)

# ---------------------------------------------------------------
# Colors: all UI code reads these variables. They are filled from the
# active palette (see THEME_PRESETS / apply_palette below), so changing the
# palette and reloading the main scene re-colors the whole app.
# ---------------------------------------------------------------
var color_bg = Color("141F23")
var color_field = Color("37454E")
var color_sep1 = Color("202E34")
var color_sep2 = Color("27353A")
var color_area = Color("00CD9D")  # accent
var color_area2 = Color("FFB547")  # second accent (sub tabs, highlights)
var color_font = Color("F2F7FB")
var color_font_dim = Color("8B989F")
var color_button_font = Color("F2F7FB")  # text on accent
var color_button_big_face = Color("00b489ff")
var color_button_big_border = Color("009672ff")
var color_weekend = Color("2B3B3C")
var color_good = Color("5CC98A")
var color_mid = Color("E9A23B")
var color_bad = Color("E05D5D")
var is_dark_theme = true
var color_darken = 0.25
var line_width = 8

var margin_side = 40

var current_user = "user1"
var folder_logs = current_user + "/logs" # TODO delete
var folder_logs2 = current_user + "/logs2" # TODO delete
var folder_log1 = current_user + "/log1"
var folder_log2 = current_user + "/log2"
var folder_settings = current_user + "/settings"
var folder_exports = current_user + "/exports"
var folder_imports = current_user + "/imports"

var datetime = {}
var year_month_day = ""
var year = ""
var month = ""
var month_name = ""
var day = ""
var hour = ""
var minute = ""
var second = ""
var weekday = ""
const DAY := 86400
var day_offset = 0

var mode_log1_log2 = 1  # 1 or 2
var menu = 1 # 1 2 3 4

var flag_value_changed = false

var save_button_mod = null


var symptoms_default_old = {
	"energy":{
		"label": "⚡Energy",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
	"mood":{
		"label": "🙂Mood/Emotional Stability",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
	"battery":{
		"label": "🔋Body Battery",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
	"brainfog":{
		"label": "🌫️Brain Fog",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"social":{
		"label": "👥Social Contact",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"stress_rela":{
		"label": "💔Stress (Relationship)",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"stress_work":{
		"label": "💼Stress (Work)",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"work_home":{
		"label": "🏠Work (Home)",
		"min": 0,
		"max": 10,
		"positive": 4,
		"value": 0,
		"note": "",
		"active": true
		},
	"work_lab":{
		"label": "🏢Work (Lab)",
		"min": 0,
		"max": 10,
		"positive": 4,
		"value": 0,
		"note": "",
		"active": true
		},
	"sleep_start":{
		"label": "🛏️Sleep start",
		"min": 0,
		"max": 24,
		"positive": 3,
		"value": 0,
		"note": "",
		"active": true
		},
	"sleep_end":{
		"label": "🛏️Sleep end",
		"min": 0,
		"max": 24,
		"positive": 3,
		"value": 0,
		"note": "",
		"active": true
		},
	"medication":{
		"label": "💊Medications",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"drugs":{
		"label": "🍷Drugs (incl. coffein, nic, alc)",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"sport":{
		"label": "🚴Sport/Physical activity",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"sleep":{
		"label": "😴Sleep Quality",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
	"pain":{
		"label": "🤕Pain Level",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"stimulation":{
		"label": "🤯Stimulation Overload",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"nutrition":{
		"label": "🥗Nutrition Quality",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
	"health":{
		"label": "🤒Feever",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"felt_harder":{
		"label": "😓Today felt harder than normal",
		"min": 0,
		"max": 10,
		"positive": 0,
		"value": 0,
		"note": "",
		"active": true
		},
	"hyperfocus":{
		"label": "🎯Time spent hyperfocused",
		"min": 0,
		"max": 24,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"selfcare":{
		"label": "💆Selfcare/Hobby",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
	"custom1":{
		"label": "❤️6",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"custom2":{
		"label": "6self",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"custom3":{
		"label": "🚬Cigaretts",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"custom4":{
		"label": "☕Coffein",
		"min": 0,
		"max": 10,
		"positive": 2,
		"value": 0,
		"note": "",
		"active": true
		},
	"custom5":{
		"label": "❤️Vani",
		"min": 0,
		"max": 10,
		"positive": 4,
		"value": 0,
		"note": "",
		"active": true
		},
	"overall":{
		"label": "🌈Overall Day",
		"min": 0,
		"max": 10,
		"positive": 1,
		"value": 0,
		"note": "",
		"active": true
		},
}


var symptoms_default = {
	#"energy": {
	#	"label" = "⚡Energy",
	#	"value" = null,
	#	"note" = "",
	#	"idx" = 1,
	#	"min" = 0, 
	#	"max" = 10,
	#	"positive" = 1,
	#	"active" = true,
	#}
	"0":{
		"v": null,
		"n": "",
		},
	"_m":{"v": 2}
}

var symptoms_dict = symptoms_default.duplicate_deep()


var set1 = {
	"0": {
		"label" = "⚡Energy",
		"idx" = 0,
		"min" = 0, 
		"max" = 10,
		"positive" = 1,
		"active" = true,
	},
	"_m":{"v": 2}
}



var activity_default = {
	"0000-0000": []
}

var activity_dict = activity_default.duplicate_deep()

var set2 = {
	"0": {
		"label": "😴Sleeping",
		"color": "00FF00",
		},
	"1": {
		"label": "💨Breathwork",
		"color": "0000FF",
			}
		}



#############################
# Theme / color palettes
#############################

# Roles: bg (app background), surface_low (tracks, separators), surface (cards),
# field (raised chips/inputs), accent, text, on_accent (text on accent buttons)
const THEME_PRESETS = {
	"original": {"name": "Original", "bg": "141F23", "surface_low": "202E34", "surface": "27353A", "field": "37454E", "accent": "00CD9D", "accent2": "FFB547", "text": "F2F7FB", "on_accent": "F2F7FB"},
	"midnight": {"name": "Midnight", "bg": "11151C", "surface_low": "181E27", "surface": "1E2530", "field": "2B3442", "accent": "7AA2F7", "accent2": "C3A6FF", "text": "E6EAF2", "on_accent": "0E1320"},
	"oled": {"name": "OLED Black", "bg": "000000", "surface_low": "0D0D0D", "surface": "151515", "field": "242424", "accent": "4FD1C5", "accent2": "F6C177", "text": "EDEDED", "on_accent": "001312"},
	"graphite_rose": {"name": "Graphite Rose", "bg": "1D1D1D", "surface_low": "262626", "surface": "2E2E2E", "field": "3D3D3D", "accent": "D56199", "accent2": "E95420", "text": "F6F6F6", "on_accent": "FFFFFF"},
	"sunset_dark": {"name": "Sunset Dusk", "bg": "1B1328", "surface_low": "241A35", "surface": "2D2042", "field": "3E2D57", "accent": "FF8A5C", "accent2": "F25F9A", "text": "FBEFF0", "on_accent": "2A1220"},
	"sunset_light": {"name": "Sunset Glow", "bg": "FFF4EC", "surface_low": "F8E2D6", "surface": "FFFFFF", "field": "F5D7CB", "accent": "E0567E", "accent2": "F28C38", "text": "3B2340", "on_accent": "FFFFFF"},
	"paper": {"name": "Paper", "bg": "F5F1EA", "surface_low": "E8E1D6", "surface": "FFFDF9", "field": "DDD5C8", "accent": "5B8C7B", "accent2": "D9915A", "text": "2F2A24", "on_accent": "FFFFFF"},
	"lavender": {"name": "Lavender", "bg": "F3F1F8", "surface_low": "E5E1EF", "surface": "FFFFFF", "field": "D9D3E8", "accent": "8A6FCF", "accent2": "E07BA8", "text": "2A2638", "on_accent": "FFFFFF"},
}
## themes that were renamed/replaced: old saved choice -> new theme
const THEME_RENAMED = {"yaru_dark": "graphite_rose", "ubuntu_dark": "graphite_rose", "sage_dark": "sunset_dark", "yaru_light": "sunset_light"}
const THEME_ROLES = ["bg", "surface_low", "surface", "field", "accent", "accent2", "text", "on_accent"]
const THEME_ROLE_NAMES = {"bg": "Background", "surface_low": "Tracks & lines", "surface": "Cards", "field": "Buttons & fields", "accent": "Accent", "accent2": "Second accent", "text": "Text", "on_accent": "Text on accent"}

var menu_after_reload := 1  # tab to show after the UI was rebuilt (theme change, restore)
var theme_preset := "original"
var theme_custom := {}  # role -> hex, overrides on top of the preset
## "emoji" (phone emojis), "line" (assets/icons) or "color" (assets/icons_color)
var icon_style := "color"


func current_palette() -> Dictionary:
	var p: Dictionary = THEME_PRESETS.get(theme_preset, THEME_PRESETS["original"]).duplicate()
	for role in theme_custom:
		p[role] = theme_custom[role]
	return p


func apply_palette(p: Dictionary) -> void:
	color_bg = Color(p.bg)
	color_sep1 = Color(p.surface_low)
	color_sep2 = Color(p.surface)
	color_field = Color(p.field)
	color_area = Color(p.accent)
	color_area2 = Color(p.get("accent2", Color(p.accent).lerp(Color("FFB547"), 0.7).to_html(false)))
	color_font = Color(p.text)
	color_button_font = Color(p.on_accent)
	is_dark_theme = color_bg.get_luminance() < 0.5
	color_font_dim = color_font.lerp(color_bg, 0.45)
	color_button_big_face = color_area.darkened(0.12) if is_dark_theme else color_area
	color_button_big_border = color_area.darkened(0.3)
	color_weekend = color_sep2.lerp(color_area, 0.13)
	if is_dark_theme:
		color_good = Color("5CC98A"); color_mid = Color("E9A23B"); color_bad = Color("E05D5D")
	else:
		color_good = Color("2E9E5E"); color_mid = Color("D98A1A"); color_bad = Color("C94141")


func load_theme_settings() -> void:
	var path = OS.get_user_data_dir() + "/" + folder_settings + "/theme.json"
	if FileAccess.file_exists(path):
		var d = SafeJSON.load_json(path)
		theme_preset = str(d.get("preset", "original"))
		theme_preset = THEME_RENAMED.get(theme_preset, theme_preset)
		theme_custom = d.get("custom", {})
		icon_style = str(d.get("icons", "color"))
	apply_palette(current_palette())


func save_theme_settings() -> void:
	save_to_file({"preset": theme_preset, "custom": theme_custom, "icons": icon_style}, folder_settings, "theme.json")


func build_godot_theme() -> Theme:
	# A global Theme so that every control without explicit overrides
	# (popups, line edits, option buttons, ...) follows the palette.
	var t := Theme.new()
	t.default_font_size = 36
	var r := 28
	var fld := UI.box(color_field, r)
	var fld_p := UI.box(color_field.lerp(color_area, 0.25), r)
	var low := UI.box(color_sep1, r)
	var low_focus := UI.box(color_sep1, r, 4, color_area)
	for typ in ["Button", "OptionButton", "MenuButton", "ColorPickerButton"]:
		t.set_stylebox("normal", typ, fld)
		t.set_stylebox("hover", typ, fld)
		t.set_stylebox("pressed", typ, fld_p)
		t.set_stylebox("hover_pressed", typ, fld_p)
		t.set_stylebox("focus", typ, StyleBoxEmpty.new())
		t.set_stylebox("disabled", typ, UI.box(color_sep1, r))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color"]:
			t.set_color(c, typ, color_font)
		t.set_color("font_disabled_color", typ, color_font_dim)
	for typ in ["Label", "CheckBox", "CheckButton"]:
		t.set_color("font_color", typ, color_font)
	for typ in ["CheckBox", "CheckButton"]:
		for c in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, typ, color_font)
		t.set_stylebox("focus", typ, StyleBoxEmpty.new())
	for typ in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", typ, low)
		t.set_stylebox("focus", typ, low_focus)
		t.set_stylebox("read_only", typ, low)
		t.set_color("font_color", typ, color_font)
		t.set_color("font_placeholder_color", typ, color_font_dim)
		t.set_color("caret_color", typ, color_area)
		t.set_color("selection_color", typ, Color(color_area, 0.35))
		t.set_color("font_readonly_color", typ, color_font)
		t.set_color("background_color", typ, Color(0, 0, 0, 0))
	var pm_panel := UI.box(color_sep2, 24, 3, color_field)
	pm_panel.set_content_margin_all(16)
	t.set_stylebox("panel", "PopupMenu", pm_panel)
	t.set_stylebox("hover", "PopupMenu", UI.box(Color(color_area, 0.25), 16))
	t.set_color("font_color", "PopupMenu", color_font)
	t.set_color("font_hover_color", "PopupMenu", color_font)
	t.set_font_size("font_size", "PopupMenu", 42)
	t.set_constant("v_separation", "PopupMenu", 28)
	t.set_stylebox("panel", "PanelContainer", UI.box(color_sep2, 36))
	t.set_stylebox("panel", "PopupPanel", UI.box(color_sep2, 36))
	# slim scroll bars
	var grab := UI.box(Color(color_font, 0.18), 6)
	var grab_h := UI.box(Color(color_font, 0.3), 6)
	for typ in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", typ, StyleBoxEmpty.new())
		t.set_stylebox("grabber", typ, grab)
		t.set_stylebox("grabber_highlight", typ, grab_h)
		t.set_stylebox("grabber_pressed", typ, grab_h)
	return t


func apply_godot_theme() -> void:
	get_tree().root.theme = build_godot_theme()


func _ready() -> void:
	load_theme_settings()
	apply_godot_theme()


func reload_ui() -> void:
	# Re-create the whole UI so that every node re-reads the palette.
	apply_palette(current_palette())
	apply_godot_theme()
	Store.invalidate_cache()
	get_tree().call_deferred("reload_current_scene")


func register_node_main(n: Node) -> void:
	node_main = n
	call_deferred("_emit_node_main_ready")

func _emit_node_main_ready():
	emit_signal("node_main_ready", node_main)

func print(text):
	
	return
	#await Data.node_main_ready
	await get_tree().process_frame
	await get_tree().process_frame
	
	Data.node_main.node_debug.text = text + "\n" + Data.node_main.node_debug.text
	print(text)


#############################
# Calender
############################

func init_current_date_time():
	Data.update_date_variables(Data.get_date_offset(0))
	Data.day_offset = 0


func get_date_offset(days:int) -> Dictionary:
	# Get current date and set time to zero
	# Important to get e.g. -1 day, and not -12h from now on
	var today = Time.get_datetime_dict_from_system(false)
	today.hour = 0
	today.minute = 0
	today.second = 0
	# convert to timestamp and add/substract days*86400
	var today_ts = Time.get_unix_time_from_datetime_dict(today)
	var ts = today_ts + days * DAY
	return Time.get_datetime_dict_from_unix_time(ts)


func update_date_variables(datetime_new: Dictionary): 
	var formatted = format_datetime(datetime_new)
	Data.datetime = datetime_new
	Data.year = formatted["year"]
	Data.month = formatted["month"]
	Data.day = formatted["day"]
	Data.hour = formatted["hour"]
	Data.minute = formatted["minute"]
	Data.second = formatted["second"]
	Data.weekday = formatted["weekday_name"]
	Data.month_name = formatted["month_name"]
	Data.month = formatted["month"]
	Data.year_month_day = Data.year + Data.month + Data.day


func update_time():
	var formatted = get_current_formatted_datetime()
	Data.hour = formatted["hour"]
	Data.minute = formatted["minute"]
	Data.second = formatted["second"]


func get_current_formatted_datetime():
	var now = Time.get_datetime_dict_from_system(false)
	var formatted = format_datetime(now)
	return formatted


func format_datetime(datetime_new: Dictionary) -> Dictionary:
	var year_new = str(datetime_new["year"])
	var month_new = str(datetime_new["month"])
	var day_new = str(datetime_new["day"])
	var hour_new = str(datetime_new["hour"])
	var minute_new = str(datetime_new["minute"])
	var second_new = str(datetime_new["second"])
	
	if len(month_new) == 1:
		month_new = "0" + month_new
	if len(day_new) == 1:
		day_new = "0" + day_new
	if len(hour_new) == 1:
		hour_new = "0" + hour_new
	if len(minute_new) == 1:
		minute_new = "0" + minute_new
	if len(second_new) == 1:
		second_new = "0" + second_new

	var month_names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var month_name_new = month_names[datetime_new["month"]-1]
	
	var weekdays = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "So"]
	var weekday_new = weekdays[datetime_new["weekday"]-1]
	
	var datetime_formatted = {
		"year": year_new,
		"month": month_new,
		"day": day_new,
		"hour": hour_new,
		"minute": minute_new,
		"second": second_new,
		"month_name": month_name_new,
		"weekday_name": weekday_new, 
	}
	
	return datetime_formatted


func is_today() -> bool:
	var now = Time.get_datetime_dict_from_system(false)
	var formatted = format_datetime(now)
	var now_year = formatted["year"]
	var now_month = formatted["month"]
	var now_day = formatted["day"]
		
	if Data.year == now_year and Data.month == now_month and Data.day == now_day:
		return true
	else:
		return false
	

################################
# File Load 
################################

func get_sorted_filenames(folder_path_abs: String, ending: String = ".json") -> Array[String]:
	var result: Array[String] = []

	var dir := DirAccess.open(folder_path_abs)
	if dir == null:
		push_error("Cannot open folder: %s" % folder_path_abs)
		return result

	dir.list_dir_begin()
	while true:
		var file_name = dir.get_next()
		if file_name == "":
			break

		if not dir.current_is_dir():
			if ending == "" or file_name.ends_with(ending):
				result.append(file_name)

	dir.list_dir_end()

	result.sort() # alphabetical sort
	return result


func load_sorted_filenames(folder: String, files: Array) -> Dictionary:

	var full_dataset = {}


	if folder == Data.folder_logs:
		for file in files:
			var symptoms = Data.load_from_file_2(folder, file)
			
			symptoms = Data.node_log.log1.sync_symptoms_dict_with_set1(symptoms, Data.set1)

			if len(full_dataset) == 0:
				full_dataset = {file.replace(".json",""): symptoms}
			else:
				full_dataset[file.replace(".json","")] = symptoms
			
		return full_dataset
				
	elif folder == Data.folder_logs2:
		for file in files:
			var file_dict = Data.load_from_file_2(folder, file)
			
			if len(full_dataset) == 0:
				full_dataset = {file.replace(".json",""): file_dict}
			else:
				full_dataset[file.replace(".json","")] = file_dict
			
		return full_dataset
			
	else:
		for file in files:
			var file_dict = Data.load_from_file_2(folder, file)
			
			if len(full_dataset) == 0:
				full_dataset = {file.replace(".json",""): file_dict}
			else:
				full_dataset[file.replace(".json","")] = file_dict
			
		return full_dataset
			
	return full_dataset


################################
# File Delete 
################################

func delete_all_files_of_folder(folder_path_abs: String):
	if not DirAccess.dir_exists_absolute(folder_path_abs):
		print("Folder does not exist: " + folder_path_abs)
		return
	var files = get_sorted_filenames(folder_path_abs, "")
	for file in files:
		var full_path = folder_path_abs + "/" + file
		var err = DirAccess.remove_absolute(full_path)
		if err != OK:
			push_warning("Error deleting file: " + full_path)

##########################################
# Load/Save
##########################################

func make_folder_if_not_exists(path_rel: String):
	var dir := DirAccess.open(OS.get_user_data_dir())
	if not dir.dir_exists(path_rel):
		Data.print("create dir: " + path_rel)
		dir.make_dir_recursive(path_rel)
	else:
		print("dir already exists: " + path_rel)


func save_to_file(content: Dictionary, folder_new: String, filename_new: String):
	make_folder_if_not_exists(folder_new)
	var full_path_new = OS.get_user_data_dir() + "/" + folder_new + "/" + filename_new 
	
	SafeJSON.save_json(full_path_new, content)
	Store.forget(full_path_new)
	#var file = FileAccess.open(full_path_new, FileAccess.WRITE)
	#var json_string = JSON.stringify(content)
	#file.store_string(json_string)
	#file.close()
	Data.print("Saved json file to: " + folder_new + "/" + filename_new)
	

func save_to_file_extern(content: Dictionary, full_path: String):
	var file = FileAccess.open(full_path, FileAccess.WRITE)
	var json_string = JSON.stringify(content)
	file.store_string(json_string)
	Data.print("Saved json file to: " + full_path)
	file.close()


func load_from_file_2(folder_rel, filename_new):
	var full_path = ""
	if folder_rel == "":
		full_path = OS.get_user_data_dir() + "/" + filename_new
	else:
		full_path = OS.get_user_data_dir() + "/" + folder_rel + "/" + filename_new
		
	var data = SafeJSON.load_json(full_path)
	if len(data) == 0:
		Data.print("Load file failed: " + full_path)
		return false
	else:
		Data.print("Load file: " + full_path)
		return data
	
	if 0:
		var file = FileAccess.open(full_path, FileAccess.READ)
		var json_string = file.get_as_text()
		var content = _json_string_to_godot_dict(json_string)
		file.close()
		return content


func load_from_file_1(full_path: String):	
	var data = SafeJSON.load_json(full_path)
	if len(data) == 0:
		Data.print("Load file failed: " + full_path)
		return false
	else:
		Data.print("Load file: " + full_path)
		return data
	
	if 0:
		var file = FileAccess.open(full_path, FileAccess.READ)
		if file:
			var json_string = file.get_as_text()
			var content = _json_string_to_godot_dict(json_string)
			file.close
			return content
		else:
			Data.print("Load file failed: " + full_path)
			return false
	

func _json_string_to_godot_dict(json_string):
	var json = JSON.new()
	var error = json.parse(json_string)
	if error == OK:
		var data_received = json.data
		#print(typeof(data_received))
		if typeof(data_received) == TYPE_DICTIONARY:
			return data_received 
		else:
			print("Unexpected data")
	else:
		print("JSON Parse Error: ", json.get_error_message(), " in ", json_string, " at line ", json.get_error_line())
