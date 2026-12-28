extends Control

@onready var list_node = get_node("MarginContainer/ScrollContainer/VBoxContainer")

var node_activity = null
var flag_first_time = true
var is_up2date = false
var is_building = false
var _rebuild_pending := false
var notes := {}  # notes of the current day: {"hhmm-hhmm": "text"}

var ITEM = preload("res://scenes/ui_scenes/log/log2/activity.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	get_node("MarginContainer/ScrollContainer").scroll_deadzone = 24


func activate():
	
	self.show()
	
	# load data
	load_data(Data.year_month_day)

		
	if flag_first_time:
		init_list()
		flag_first_time = false
	else:
		init_list()


func init_list():
	if not is_up2date:
		_init_list()
		is_up2date = true


var _usage_cache = null

## Activity usage over the last 30 days (for suggestions), cached per build
func get_usage() -> Dictionary:
	if _usage_cache == null:
		_usage_cache = Store.activity_usage(Data.year_month_day, 30)
	return _usage_cache


func _init_list():
	_usage_cache = null
	if is_building:
		_rebuild_pending = true  # a newer request (other day): run it after this build
		return
	is_building = true
	var cards := _cards()
	if cards.is_empty():
		# first build: remove everything and add the top spacer and hint
		for child in list_node.get_children():
			child.queue_free()
		await get_tree().process_frame  # allow frees to process
		var pad = Control.new()
		pad.custom_minimum_size.y = 50
		pad.set_meta("is_padding", true)
		pad.set_meta("is_padding_scroll", false)
		list_node.add_child(pad)
		UI.add_hint(list_node, "log2", "🕒 Log what you did and when. Each card is one time span: set start and end with the wheels, tap the pencil to pick activities (e.g. sleep, work, a walk). Add your own activities in Setup.", -1, Data.margin_side)
	_build_items_async(cards)


## The time span cards currently in the list (in order)
func _cards() -> Array:
	var out := []
	for c in list_node.get_children():
		if c.has_method("reuse") and not c.is_queued_for_deletion():
			out.append(c)
	return out


## Fills the list for the current day. Existing cards are reused (much faster than
## creating new ones); missing cards are created in slices of ~12 ms per frame.
func _build_items_async(cards: Array = []) -> void:
	var keys = Data.activity_dict.keys()
	var total = keys.size()
	# reuse existing cards, remove the ones that are not needed
	for i in cards.size():
		if i < total:
			var t = _split_time(keys[i])
			cards[i].reuse(t[0], t[1], t[2], t[3], Data.activity_dict[keys[i]], str(notes.get(keys[i], "")))
		else:
			list_node.remove_child(cards[i])
			cards[i].queue_free()
	var t_slice := Time.get_ticks_usec()
	for i in range(cards.size(), total):
		_add_item(keys[i])
		if Time.get_ticks_usec() - t_slice > 12000:
			Data.node_main.loading_overlay.show()
			Data.node_main.loading_overlay.set_value(float(i + 1) / total)
			await get_tree().process_frame
			t_slice = Time.get_ticks_usec()
	Data.node_main.loading_overlay.hide()
	_add_scroll_spacer()
	list_node.queue_sort()
	is_building = false
	_update_edit_pointer()
	if _rebuild_pending:
		_rebuild_pending = false
		load_data(Data.year_month_day)
		_init_list()


## First-use pointer only on the first card
func _update_edit_pointer() -> void:
	var cards := _cards()
	for i in cards.size():
		if i == 0:
			cards[i].show_edit_pointer()
		else:
			cards[i].hide_edit_pointer()


func _split_time(hhmm_hhmm: String) -> Array:
	return [hhmm_hhmm.substr(0, 2), hhmm_hhmm.substr(2, 2), hhmm_hhmm.substr(5, 2), hhmm_hhmm.substr(7, 2)]


func _add_item(a):
	var new_item = ITEM.instantiate()
	new_item.set_meta("is_padding_scroll", false)
	new_item.set_meta("is_padding", false)
	# keep the bottom spacer last
	var spacer = null
	for c in list_node.get_children():
		if c.get_meta("is_padding_scroll", false) and not c.is_queued_for_deletion():
			spacer = c
	list_node.add_child(new_item)
	if spacer != null:
		list_node.move_child(new_item, spacer.get_index())
	var t = _split_time(a)
	new_item.set_times(t[0], t[1], t[2], t[3])
	new_item.add_sel_activities(Data.activity_dict[a])
	new_item.set_note(str(notes.get(a, "")))

func _add_scroll_spacer():
	# if spacer already there, remove it (because maybe new item is after it)
	for child in list_node.get_children():
		if child.get_meta("is_padding_scroll", false):
			list_node.remove_child(child)
			child.queue_free()
	
	# bottom area: a spacer to scroll items up
	var pad_scroll = VBoxContainer.new()
	pad_scroll.custom_minimum_size.y = 800
	pad_scroll.set_meta("is_padding_scroll", true)
	pad_scroll.set_meta("is_padding", false)
	list_node.add_child(pad_scroll)	

## Adds a card right after `activity` (the card whose plus was pressed).
## Start = end of that card; end = start of the next card. Without a next card:
## the current time (today) or the start time (other days).
func add_new_item(_idx_new, activity):
	activity.update_times()
	var from_hh: String = activity.time_end.get_hh()
	var from_mm: String = activity.time_end.get_mm()
	var from_min := int(from_hh) * 60 + int(from_mm)

	var to_min := from_min
	var cards := _cards()
	var pos := cards.find(activity)
	if pos >= 0 and pos + 1 < cards.size():
		var nxt = cards[pos + 1]
		nxt.update_times()
		to_min = int(nxt.time_beg.get_hh()) * 60 + int(nxt.time_beg.get_mm())
	elif Data.is_today():
		Data.update_time()
		to_min = int(Data.hour) * 60 + int(Data.minute)
	to_min = max(to_min, from_min)  # never before the start

	var new_item = ITEM.instantiate()
	new_item.set_meta("is_padding_scroll", false)
	new_item.set_meta("is_padding", false)
	list_node.add_child(new_item, true)
	list_node.move_child(new_item, activity.get_index() + 1)
	new_item.set_times(from_hh, from_mm, "%02d" % (to_min / 60), "%02d" % (to_min % 60))
	_add_scroll_spacer()


##########################################
# Save/Load Data
##########################################


func auto_save():
	# save it to json file
	save_data()
	Data.node_main.show_saved()


func load_log2(year_month_day_new: String):
	var log2_dict = {}
	
	#var folder = OS.get_user_data_dir() + "/" + Data.folder_log2
	#if DirAccess.dir_exists_absolute(folder):
	#	Data.print("Folder log2 exists -> no conversion needed")
	#else:
	#	Data.print("Folder log2 does not exists -> convert files!")
	#	_convert_all_logs_to_new_format()
	
	var filename_new = year_month_day_new + ".json"
	var full_path_new = OS.get_user_data_dir() + "/" + Data.folder_log2 + "/" + filename_new

	# 1) load dict
	if FileAccess.file_exists(full_path_new):
		Data.print("LOG2: activity file exists: load it")
		log2_dict = Data.load_from_file_1(full_path_new)
		if len(log2_dict) == 0:
			Data.print("LOG2: ATTENTION!!!! activity file was empty, use default values")
			log2_dict = Data.activity_default.duplicate_deep()
	else:
		Data.print("LOG2: file does not exist yet: create it with default values")
		log2_dict = Data.activity_default.duplicate_deep()
		
	return log2_dict

func load_data(year_month_day_new: String):
	var log2_dict = load_log2(year_month_day_new)
	Data.activity_dict = log2_dict
	notes = load_notes(year_month_day_new)
	
	#print("Activity Dict:")
	#print(Data.activity_dict)
	
	# 2) load symptom collection (=settings)
	load_set2()


## Notes of the timeline cards of one day (optional, in their own folder so that the activity files keep their format)
func load_notes(day: String) -> Dictionary:
	var path: String = OS.get_user_data_dir() + "/" + Data.folder_log2_notes + "/" + day + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var d = SafeJSON.load_json(path)
	return d if typeof(d) == TYPE_DICTIONARY else {}


## The notes of the cards as {"hhmm-hhmm": "text"} (only cards with a note)
func collect_notes() -> Dictionary:
	var d := {}
	for child in _cards():
		if child.note.strip_edges() != "":
			child.update_times()
			d[child.time] = child.note
	return d


func _save_notes(d: Dictionary) -> void:
	var path: String = OS.get_user_data_dir() + "/" + Data.folder_log2_notes + "/" + Data.year_month_day + ".json"
	if d.is_empty():
		for p in [path, path + ".bak"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
		Store.forget(path)
		return
	Data.save_to_file(d, Data.folder_log2_notes, Data.year_month_day + ".json")


func _convert_all_logs_to_new_format():
	# 0) get all files from old folder "logs"
	var path = OS.get_user_data_dir() + "/" + Data.folder_logs2
	var files = Data.get_sorted_filenames(path)
	var path_new = OS.get_user_data_dir() + "/" + Data.folder_log2
	Data.make_folder_if_not_exists(path_new)
	for file in files:
		DirAccess.copy_absolute(path + "/" + file, path_new + "/" + file)
		
	# copy collection file
	var collection_path = OS.get_user_data_dir() + "/" + Data.folder_settings
	DirAccess.copy_absolute(collection_path + "/" + "set2.json", collection_path + "/" + "set2.json")
	

## The current day as {"hhmm-hhmm": [activity ids]}, read from the cards
func collect() -> Dictionary:
	var d := {}
	for child in list_node.get_children():
		if child.get_meta("is_padding", false) or child.get_meta("is_padding_scroll", false) or not child.has_method("reuse") or child.is_queued_for_deletion():
			continue
		child.update_times()  # important, otherwise old times
		var a_list = []
		for a in child.sel_activities.get_children():
			if not a.is_queued_for_deletion():
				a_list.append(str(a.id))
		d[child.time] = a_list
	return d


func save_data():
	var filename_new = Data.year_month_day + ".json"
	Data.save_to_file(collect(), Data.folder_log2, filename_new)
	notes = collect_notes()
	_save_notes(notes)
	save_set2()


## Undo: puts a saved state of a day back (only if that day is still shown)
func restore_day(day: String, d: Dictionary, notes_before := {}) -> void:
	if Data.year_month_day != day or is_building:
		return
	Data.activity_dict = d.duplicate(true)
	notes = notes_before.duplicate(true)
	is_building = true
	await _build_items_async(_cards())
	save_data()
	Data.node_main.show_saved()


func load_set2():
	# 2) if collection file already exists, just load from it
	var collection = {}
	var full_path_settings = OS.get_user_data_dir() + "/" + Data.folder_settings + "/set2.json"
	if FileAccess.file_exists(full_path_settings):
		Data.print("LOG2: collection exists: " + full_path_settings + " -> load it")
		collection = Data.load_from_file_1(full_path_settings)
		Data.set2 = collection
		return 
		#collection = Data.set2.duplicate_deep()
	else:
		# first start: use the starter activities, named in the phone's language
		Data.print("LOG2: collection does not exist yet: " + full_path_settings + " -> starter activities")
		for k in Data.set2:
			if typeof(Data.set2[k]) == TYPE_DICTIONARY and Data.set2[k].has("label"):
				Data.set2[k].label = tr(Data.set2[k].label)
		return
		# if collection file does not exists, use current dict
		#Data.print("LOG2 not exists:" + full_path_settings + " -> use current activity_dict")
		#collection = Data.set2.duplicate_deep()
		
	

	#_fix_set2()
	#print("Activity Collection:")
	#print(Data.set2)


func _fix_set2():
	for time in Data.activity_dict:
		for item in Data.activity_dict[time]:
			if item not in Data.set2:
				Data.set2[item] = {"color": "555555", "label": str(item)}
				Data.print("LOG2: FIX: Item was missing in acitivty collection: " + item)


func save_set2():
	var filename_new = "set2.json"
	var folder_new = Data.folder_settings
	
	if len(Data.set2) <= 2:
		Data.print("LOG2: ERROR SAVING: set2 has less than 3 elements! -> dont save it")
		return

	Data.save_to_file(Data.set2, folder_new, filename_new)
	# (the pickers of the cards notice a changed activity list themselves when they are opened)
