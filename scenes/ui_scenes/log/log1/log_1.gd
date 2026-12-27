extends Control

@onready var symptom_node = get_node("MarginContainer/ScrollContainer/VBoxContainer")

var flag_first_time = true
var is_up2date = false
var is_building = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	get_node("MarginContainer/ScrollContainer").scroll_deadzone = 24 # Replace with function body.


func activate():
	
	self.show()
	
	# load data
	load_data(Data.year_month_day)
	
	if flag_first_time:
		# wait for the main screen only if it isn't ready yet (the signal fires once;
		# waiting for it later would wait forever and leave the list empty)
		if Data.node_main == null or not Data.node_main.is_node_ready():
			await Data.node_main_ready
		await get_tree().process_frame
		await get_tree().process_frame
		init_list()
		flag_first_time = false
	else:
		init_list()


func init_list():
	if not is_up2date:
		_init_list()
		is_up2date = true


func _init_list():
	
	if is_building:
		_rebuild_pending = true  # a newer request (other day / settings): run it after this build
		return
	# Same trackers as last time (only the day changed)? Then just fill in the new values.
	var sig := _structure_signature()
	if sig == _built_signature and _refill_values():
		update_group_counts()
		Data.node_log._disable_save_button()
		return
	is_building = true
	_built_signature = sig
	
	# remove all children (=symptoms and group headers)
	for child in symptom_node.get_children():
		child.queue_free()
	group_headers.clear()
	await get_tree().process_frame

	# Order: ungrouped features first, then each user group (with a header)
	var groups = Store.load_groups().log1
	var group_ids = []
	for g in groups:
		group_ids.append(g.id)
	var ids = Store.set1_ids_sorted(Data.set1, true)
	var sections = [{"id": "", "name": "", "ids": []}]
	for g in groups:
		sections.append({"id": g.id, "name": g.name, "ids": [], "collapsed": g.get("collapsed", false)})
	for s in ids:
		var gid = str(Data.set1[s].get("group", ""))
		var target = sections[0]
		for sec in sections:
			if sec.id == gid and gid in group_ids:
				target = sec
		target.ids.append(s)

	var num_items = max(1, ids.size())
	var i = 0
	var t_slice := Time.get_ticks_usec()
	for sec in sections:
		if sec.id != "":
			if sec.ids.is_empty():
				continue
			var header = _make_group_header(sec)
			symptom_node.add_child(header)
		for s in sec.ids:
			var new_symptom = _add_symptom(s)
			if sec.id != "":
				new_symptom.set_meta("group", sec.id)
				new_symptom.visible = not sec.collapsed
			i += 1
			# build for ~12 ms, then let a frame pass (keeps the loading smiley moving)
			if Time.get_ticks_usec() - t_slice > 12000:
				Data.node_main.loading_overlay.show()
				Data.node_main.loading_overlay.set_value(float(i) / num_items)
				await get_tree().process_frame
				t_slice = Time.get_ticks_usec()

	symptom_node.add_child(UI.edit_link("Edit trackers", func(): Data.node_main._on_button_mod_pressed()))
	symptom_node.add_child(UI.spacer(0, 200))
	UI.add_hint(symptom_node, "log1", "👋 Welcome! Rate how you feel today by moving the sliders. Tap a number to type it, tap the note icon to add a note. Everything is saved automatically. Want other trackers? Change them in Setup.", 0, Data.margin_side)
	update_group_counts()
	Data.node_main.loading_overlay.hide()
	Data.node_log._disable_save_button()
	
	is_building = false
	_run_pending()


var _rebuild_pending := false


## If something asked for the list while it was being built, fill it again now
## with the data of the day that is shown now.
func _run_pending() -> void:
	if not _rebuild_pending:
		return
	_rebuild_pending = false
	load_data(Data.year_month_day)
	_init_list()


var group_headers = {}  # group id -> {"button": Button, "count": Label, "arrow": Label, "ids": Array}
var _built_signature := ""  # trackers + groups the list was built for


## Everything that changes how the list looks (not the values of a day)
func _structure_signature() -> String:
	var parts := []
	for s in Store.set1_ids_sorted(Data.set1, true):
		var f: Dictionary = Data.set1[s]
		parts.append([s, f.label, f.min, f.max, f.positive, str(f.get("group", "")), str(f.get("unit", ""))])
	return JSON.stringify([parts, Store.load_groups().log1, Data.lang])


## Puts the values of the current day into the existing tracker cards.
## Returns false if the list doesn't match (then it is rebuilt).
func _refill_values() -> bool:
	var cards := []
	for c in symptom_node.get_children():
		if c.has_method("set_symptom") and not c.is_queued_for_deletion():
			cards.append(c)
	if cards.is_empty():
		return false
	for c in cards:
		var s = c.id
		if not Data.set1.has(s):
			return false
		var notes = ""
		var value = null
		if Data.symptoms_dict.has(s):
			if not Data.symptoms_dict[s].has("n"):
				Data.symptoms_dict[s]["n"] = ""
			notes = Data.symptoms_dict[s].n
			value = Data.symptoms_dict[s].v
		c.set_symptom(s, Data.set1[s].label, Data.set1[s].min, Data.set1[s].max, Data.set1[s].positive, value, notes, notes != "")
	return true


func _add_symptom(s):
	# if entry exists load values
	var notes = ""
	var value = null
	if Data.symptoms_dict.has(s):
		if not Data.symptoms_dict[s].has("n"):
			Data.symptoms_dict[s]["n"] = ""
		notes = Data.symptoms_dict[s].n
		value = Data.symptoms_dict[s].v
	var new_symptom = load("res://scenes/ui_scenes/log/log1/symptom.tscn").instantiate()
	symptom_node.add_child(new_symptom)
	new_symptom.set_symptom(
		s,
		Data.set1[s].label,
		Data.set1[s].min,
		Data.set1[s].max,
		Data.set1[s].positive,
		value,
		notes,
		notes != "")
	return new_symptom


func _make_group_header(sec: Dictionary) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 120)
	UI.style_button(b, "ghost", 30)
	var h := UI.hbox(16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(h)
	var arrow := UI.label("▾" if not sec.collapsed else "▸", 50, Data.color_area)
	var name_l := UI.title(sec.name, 50, Data.color_font)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count := UI.dim_label("", 32)
	for c in [arrow, name_l, count]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UI.spacer(Data.margin_side - 10, 0))
	h.add_child(arrow)
	h.add_child(name_l)
	h.add_child(count)
	h.add_child(UI.spacer(Data.margin_side, 0))
	b.add_child(h)
	var line := ColorRect.new()
	line.color = Data.color_sep1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -4
	line.offset_left = Data.margin_side
	line.offset_right = -Data.margin_side
	b.pressed.connect(func(): _toggle_group(sec.id))
	group_headers[sec.id] = {"button": b, "count": count, "arrow": arrow, "ids": sec.ids}
	return b


func _toggle_group(gid: String) -> void:
	var g = Store.load_groups()
	var collapsed = false
	for grp in g.log1:
		if grp.id == gid:
			grp["collapsed"] = not grp.get("collapsed", false)
			collapsed = grp.collapsed
	Store.save_groups(g)
	group_headers[gid].arrow.text = "▸" if collapsed else "▾"
	for c in symptom_node.get_children():
		if c.get_meta("group", "") == gid:
			c.visible = not collapsed


## "3/5" filled per group header
func update_group_counts() -> void:
	for gid in group_headers:
		var filled = 0
		for s in group_headers[gid].ids:
			if Data.symptoms_dict.has(s) and Data.symptoms_dict[s].get("v") != null:
				filled += 1
		var gh = group_headers[gid]
		if is_instance_valid(gh.count):
			gh.count.text = "%d/%d" % [filled, gh.ids.size()]


##########################################
# Save/Load Data
##########################################

func auto_save():
	# save it to json file
	save_data()
	Data.node_main.show_saved()


func load_log1(year_month_day_new: String):
	
	var log1_dict = {}
	
	#var folder = OS.get_user_data_dir() + "/" + Data.folder_log1
	#if DirAccess.dir_exists_absolute(folder):
	#	Data.print("Folder log1 exists -> no conversion needed")
	#else:
	#	Data.print("Folder log1 does not exists -> convert files!")
	#	#_extract_imported_file_to_logs()
	#	_convert_all_logs_to_new_format()
	
	# 1) load symptoms dict
	var full_path_new = OS.get_user_data_dir() + "/" + Data.folder_log1 + "/" + year_month_day_new + ".json"
	if FileAccess.file_exists(full_path_new):
		Data.print("LOG1: log file exists, load it: " + full_path_new)
		log1_dict = Data.load_from_file_1(full_path_new)
	else:
		Data.print("LOG1: log file does not exist yet: create it with default values")
		log1_dict = Data.symptoms_default.duplicate_deep()
		
	return log1_dict


func load_data(year_month_day_new: String):
	
	var log1_dict = load_log1(year_month_day_new)
	Data.symptoms_dict = log1_dict
		
	# 2) load symptom collection (=settings)
	load_set1()
	
	# 3) remove meta data	
	Data.set1.erase("_m")
	Data.symptoms_dict.erase("_m")
	
	# 4) sync symptom dict with set1
	Data.symptoms_dict = sync_symptoms_dict_with_set1(Data.symptoms_dict, Data.set1)


func OLDload_data(year_month_day_new):
	
	# TMP: extract Imported/file.json to logs
	#TMP_extract_imported_file_to_logs()
	#TMP_check_all_logs_and_repair()
	#TMP_convert_all_logs_to_new_format()
	
	# 1) load symptoms dict
	var full_path_new = OS.get_user_data_dir() + "/" + Data.folder_logs + "/" + year_month_day_new + ".json"
	if FileAccess.file_exists(full_path_new):
		Data.print("LOG1: log file exists, load it: " + full_path_new)
		Data.symptoms_dict = Data.load_from_file_1(full_path_new)
	else:
		Data.print("LOG1: log file does not exist yet: create it with default values")
		Data.symptoms_dict = Data.symptoms_default.duplicate_deep()
		
	# 2) load symptom collection (=settings)
	load_set1()
		
	# 3) sync symptom dict with set1
	Data.symptoms_dict = sync_symptoms_dict_with_set1(Data.symptoms_dict, Data.set1)


func save_data():
	#Data.save_to_file(Data.symptoms_dict, Data.folder_logs, Data.year_month_day + ".json")
	Data.save_to_file(Data.symptoms_dict, Data.folder_log1, Data.year_month_day + ".json")


func load_set1():
	# 2) if collection file already exists, just load from it
	var collection = {}
	var full_path_settings = OS.get_user_data_dir() + "/" + Data.folder_settings + "/set1.json"
	if FileAccess.file_exists(full_path_settings):
		Data.print("LOG1: collection exists: " + full_path_settings + " -> load it")
		collection = Data.load_from_file_1(full_path_settings)
		if typeof(collection) != TYPE_DICTIONARY:
			collection = Data.set1.duplicate_deep()
		for symptom in collection:
			if typeof(collection[symptom]) == TYPE_DICTIONARY:
				collection[symptom].erase("value")  # legacy key, not used
	else:
		# if collection file does not exists, use defalt
		Data.print("LOG1: collection does not exist:" + full_path_settings + " -> use current symptoms collection")
		collection = Data.set1.duplicate_deep()
		for k in collection:
			if typeof(collection[k]) == TYPE_DICTIONARY and collection[k].has("label"):
				collection[k].label = tr(collection[k].label)  # starter names in the phone's language
		
	Data.set1 = collection


func OLDload_set1():
	# 2) if collection file already exists, just load from it
	var collection = {}
	var full_path_settings = OS.get_user_data_dir() + "/" + Data.folder_settings + "/set1.json"
	if FileAccess.file_exists(full_path_settings):
		Data.print("LOG1: collection exists: " + full_path_settings + " -> load it")
		collection = Data.load_from_file_1(full_path_settings)
		for symptom in collection:
			collection[symptom].value = null
	else:
		# if collection file does not exists, use current symptoms_dict
		Data.print("LOG1: collection does not exist:" + full_path_settings + " -> use current symptoms_dict")
		collection = Data.symptoms_dict.duplicate_deep()
		
	Data.set1 = collection


func save_set1():
	var filename_new = "set1" + ".json"
	var folder_new = Data.folder_settings
	Data.save_to_file(Data.set1, folder_new, filename_new)


func sync_symptoms_dict_with_set1(sd: Dictionary, sc: Dictionary):
	# sd: symptoms_dict, sc: set1
	for key in sc:
		if not sd.has(key):
			print("LOG1: New symptom added: " + key)
			sd[key] = {
				"v": null,
				"n": ""
				}
		else:
			if not sd[key].has("n"):
				sd[key].n = ""
	return sd


##########################################
# Only for development
##########################################

func _fix_logs():
	var folder_path_abs = OS.get_user_data_dir() + "/" + Data.folder_log1
	var files = Data.get_sorted_filenames(folder_path_abs)
	
	for file in files:
		var logs = Data.load_from_file_1(folder_path_abs + "/" + file)
		for l in logs:
			if logs[l].has("note"):
				print("Fix: note: " + logs[l].note + " n: " + logs[l].n)
				logs[l].n = logs[l].n + logs[l].note
				logs[l].erase("note")
		
		Data.save_to_file(logs, Data.folder_log1, file)
		

# For Development purposes (DANGER OF DATA LOSS)
func _convert_all_logs_to_new_format():
	# 0) get all files from old folder "logs"
	var folder_path_abs = OS.get_user_data_dir() + "/" + Data.folder_logs
	var files = Data.get_sorted_filenames(folder_path_abs)
	
	# 1) first define collection from latest file
	var file_latest = files[len(files)-1]
	var symptoms_dict_latest = Data.load_from_file_1(folder_path_abs + "/" + file_latest)
	var keys_latest = symptoms_dict_latest.keys()
	var num_symptoms_latest = len(keys_latest)
	var set1_new = {}
	for idx_symptom in range(num_symptoms_latest):
		var key = keys_latest[idx_symptom]
		var old = symptoms_dict_latest[key]
		set1_new[str(idx_symptom)] = {
			"key_old": key,
			"label": old.label,
			"idx": int(old.idx),
			"min": old.min,
			"max": old.max,
			"positive": int(old.positive),
			"active": old.active,
		}
	
	
	# 2) convert all log files based on the collection file
	for file in files:
		var symptoms_dict = Data.load_from_file_1(folder_path_abs + "/" + file)
		print(file)
		
		var symptoms_dict_new = {}
		for s in symptoms_dict:
			for c in set1_new:
				if s == set1_new[c].key_old:
					
					var old = symptoms_dict[s]
					
					# Normalize value if it is not a time or duration
					var value_norm = 0
					if (old.positive == 0 or old.positive == 1) and old.value != null:
						value_norm = old.value / old.max
					else:
						value_norm = old.value
					
					symptoms_dict_new[c] = {
						"v": value_norm,
						"n": old.note
					}
		
		symptoms_dict_new["_m"] = {"v": 2}
		Data.save_to_file(symptoms_dict_new, Data.folder_log1, file)
	
	set1_new["_m"] = {"v": 2}
	Data.save_to_file(set1_new, Data.folder_settings, "set1.json")
		#await get_tree().process_frame
		


# update labels to be like the symptoms_default:
# (needed for development only)
func _TMP_update_labels():
	for time in Data.full_dataset:
		if time != "user_name":
			for id in Data.full_dataset[time]:
				for id2 in Data.symptoms_default:
					if id == id2:
						Data.full_dataset[time][id].label = Data.symptoms_default[id2].label


func _TMP_convert_fulldata_set_to_single_files():

	var filename_new = Data.current_user + ".json"
	var full_path_new = "user://" + filename_new
	
	var full_data_set
	if FileAccess.file_exists(full_path_new):
		print("scr file exists: load it and convert it:")
		full_data_set = Data.load_from_file_1(full_path_new)
		
		for time in full_data_set:
			if time != "user_name":
				var data_set = full_data_set[time]
				var time_corrected = time[0] + time[1] + time[2] + time[3] + "0" + time[4] + time[5] + time[6]
				var filename_dst = time_corrected + ".json"
				Data.save_to_file(data_set, Data.folder_logs, filename_dst)


# In case new attributes (e.g. min, max, value ect.) were added
# (needed for development only)
func _TMP_add_missing_attribute(attr: String, value):
	for time in Data.full_dataset:
		if time != "user_name":
			for id in Data.full_dataset[time]:
				if not Data.full_dataset[time][id].has(attr):
					print("add key")
					Data.full_dataset[time][id][attr] = value
				else:
					print("key already there -> skip")
