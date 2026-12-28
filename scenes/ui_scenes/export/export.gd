extends Control
## Tab 4: backup / restore, spreadsheet export, appearance, donation.
##
## Backup file format (unchanged, compatible with older versions):
##   {"log1": {"YYYYMMDD": {...}}, "log2": {...}, "set1": {...}, "set2": {...},
##    "groups": {...} (new, optional), "app": {...} (new, optional)}
##
## Where files go:
##  - "Share backup" writes into the app's private exports folder and opens the
##    Android share sheet (Google Drive, e-mail, Nextcloud, ...).
##  - "Save backup to…" / "Restore from backup…" open the system file picker,
##    so the user decides where the file lives.
##  - Before every restore an automatic safety backup is written; the private
##    exports folder keeps only the newest KEEP_BACKUPS files.

const KEEP_BACKUPS := 10
const DONATION_URL := "https://www.paypal.com/donate/?hosted_button_id=CA42TDRX39B5A"
## Project homepage shown in the Google Play build (must not lead to a payment page,
## see Google Play Payments policy).
const HOMEPAGE_URL := "https://jrod-studio.de/SmileyLog/"
## Donation page with PayPal, GitHub Sponsors and Liberapay (only used by the F-Droid build)
const FEEDBACK_URL := "https://jrod-studio.de/SmileyLog/feedback.html"
const PRIVACY_URL := "https://jrod-studio.de/SmileyLog/privacy.html"
const SUPPORT_URL := "https://jrod-studio.de/SmileyLog/support.html"


## The F-Droid export preset sets the custom feature tag "fdroid".
## Every other build (Google Play, editor) shows no payment link.
static func is_fdroid_build() -> bool:
	return OS.has_feature("fdroid")

var share = null
var last_backup_label: Label


func _ready() -> void:
	if Engine.has_singleton("Share"):
		share = Engine.get_singleton("Share")
	_build()


func _build() -> void:
	var scroll := UI.scroll()
	add_child(scroll)
	UI.full_rect(scroll)
	var v := UI.vbox(30)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER  # centered when everything fits
	var m := UI.margin(v, Data.margin_side, 40, Data.margin_side, 40)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(m)
	scroll.resized.connect(func(): m.custom_minimum_size.y = scroll.size.y)

	# --- data: one entry that opens the backup / export sub menu
	var b := _section(v, "Your data", "")
	_action(b, "data", "🗂️", "Backup & export", "Back up, restore, or export for spreadsheets", _open_data_menu)
	last_backup_label = UI.dim_label("", 26)
	b.add_child(last_backup_label)
	_update_last_backup()

	# --- appearance
	var a := _section(v, "Appearance", "")
	# each setting: its name above, the choices below over the full width
	var cur_scale := "1.0"
	for o in Data.UI_SCALES:
		if abs(float(o[0]) - Data.ui_scale) < 0.01:
			cur_scale = o[0]
	_setting(a, "Text size", UI.segmented(Data.UI_SCALES, cur_scale, func(k):
		Data.ui_scale = float(k)
		_save_and_reload(), 28))
	_setting(a, "Icons", UI.segmented([["color", "Colorful"], ["line", "Simple"], ["emoji", "Emoji"]], Data.icon_style, func(k):
		Data.icon_style = k
		_save_and_reload(), 30))
	var lopts := []
	for c in Lang.CHOICES:
		lopts.append([c[0], c[1]])
	_setting(a, "Language", UI.segmented(lopts, Data.lang, func(k):
		Data.lang = k
		Lang.apply(k)
		_save_and_reload(), 30))
	_setting(a, "Second menu button", UI.segmented([["setup", "Setup"], ["insights", "Insights"]], Data.menu_order, func(k):
		Data.menu_order = k
		_save_and_reload(), 30))
	_setting(a, "Text under the menu icons", UI.segmented([["1", "Show"], ["0", "Hide"]], "1" if Data.show_labels else "0", func(k):
		Data.show_labels = k == "1"
		_save_and_reload(), 30))
	_action(a, "palette", "🎨", "Colors & theme", tr(Data.THEME_PRESETS.get(Data.theme_preset, {"name": "Custom"}).name) + (" " + tr("(customized)") if not Data.theme_custom.is_empty() else ""), func(): ThemeEditor.open())

	# --- support / about
	if is_fdroid_build():
		var d := _section(v, "Support", "This app is free and has no ads. If it helps you, you can support its development.")
		_action(d, "heart", "❤️", "Donate", "PayPal, GitHub Sponsors or Liberapay", func(): OS.shell_open(SUPPORT_URL))
		_action(d, "chat", "💬", "Feedback & bug reports", "Report a bug or suggest a feature", func(): OS.shell_open(FEEDBACK_URL))
		_action(d, "license", "📜", "Open-source licenses", "Software used in this app", func(): LicensesView.open())
		_action(d, "lock", "🔒", "Privacy policy", PRIVACY_URL.replace("https://", ""), func(): OS.shell_open(PRIVACY_URL))
	else:
		var d := _section(v, "About", "This app is free, has no ads and no tracking. News, source code and contact are on the project website.")
		_action(d, "globe", "🌐", "Project website", HOMEPAGE_URL.replace("https://", ""), func(): OS.shell_open(HOMEPAGE_URL))
		_action(d, "chat", "💬", "Feedback & bug reports", "Report a bug or suggest a feature", func(): OS.shell_open(FEEDBACK_URL))
		_action(d, "license", "📜", "Open-source licenses", "Software used in this app", func(): LicensesView.open())
		_action(d, "lock", "🔒", "Privacy policy", PRIVACY_URL.replace("https://", ""), func(): OS.shell_open(PRIVACY_URL))

	var priv := UI.dim_label("Your data is stored only on this phone unless you share or save a backup.", 26)
	priv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	priv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(priv)
	var ver := UI.dim_label(tr("Version %s") % Data.version, 26)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ver)


func _open_data_menu() -> void:
	var modal := UI.open_modal("Backup & export", true, 0.94)
	var sc := UI.scroll()
	modal.add_child(sc)
	var v := UI.vbox(18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	UI.modal_flex(modal, sc, 1000)
	var close := func(cb: Callable): return func():
		UI.close_modal(modal)
		cb.call()
	var info := UI.dim_label("A backup contains all entries and settings (.json). Keep a copy outside the phone, e.g. in your cloud drive.", 28)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	_action(v, "share", "📤", "Share backup…", "Send it to a cloud drive, e-mail, messenger…", close.call(_share_backup))
	_action(v, "save", "💾", "Save backup to…", "Choose a folder on this phone", close.call(_save_backup_to))
	_action(v, "restore", "📥", "Restore from backup…", "You'll see what's inside before anything changes", close.call(_restore_pick))
	v.add_child(UI.margin(UI.label("Spreadsheet (.csv)", 38), 0, 24, 0, 0))
	_action(v, "table", "📊", "Daily check-in", "One row per day, one column per tracker", close.call(func(): _share_csv("daily")))
	_action(v, "timeline", "🕒", "Timeline", "One row per activity and time span", close.call(func(): _share_csv("timeline")))


func _section(parent: Control, title: String, text: String) -> VBoxContainer:
	var card := UI.panel(Data.color_sep2, 40, 34)
	var v := UI.vbox(16)
	card.add_child(v)
	v.add_child(UI.label(title, 42))
	if text != "":
		var l := UI.dim_label(text, 28)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	parent.add_child(card)
	return v


func _action(parent: Control, icon_name: String, icon: String, title: String, sub: String, cb: Callable) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 130)
	UI.style_button(b, "field", 30)
	var h := UI.hbox(24)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := UI.margin(h, 24, 0, 24, 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(m)
	var ic := UI.icon(icon_name, icon, 58, Data.color_area)
	var tv := UI.vbox(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label(title, 36))
	if sub != "":
		var sl := UI.dim_label(sub, 25)
		sl.clip_text = true
		tv.add_child(sl)
	h.add_child(ic)
	h.add_child(tv)
	h.add_child(UI.icon("chevron_right", "›", 44, Data.color_font_dim))
	for c in [ic, tv] + tv.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	b.pressed.connect(cb)
	parent.add_child(b)


# ------------------------------------------------------------------ backup packing
func pack_all_days_to_json() -> Dictionary:
	var all1 := {}
	var all2 := {}
	for pair in [[Data.folder_log1, all1], [Data.folder_log2, all2]]:
		var folder: String = OS.get_user_data_dir() + "/" + pair[0]
		for f in Data.get_sorted_filenames(folder):
			var d = Data.load_from_file_1(folder + "/" + f)
			if typeof(d) == TYPE_DICTIONARY:
				pair[1][f.replace(".json", "")] = d
	var all_notes := {}
	var notes_folder: String = OS.get_user_data_dir() + "/" + Data.folder_log2_notes
	for f in Data.get_sorted_filenames(notes_folder):
		var nd = Data.load_from_file_1(notes_folder + "/" + f)
		if typeof(nd) == TYPE_DICTIONARY and not nd.is_empty():
			all_notes[f.replace(".json", "")] = nd
	var set1 := Store.read_settings("set1.json")
	if set1.is_empty():
		set1 = Data.set1.duplicate_deep()
	var set2 := Store.read_settings("set2.json")
	if set2.is_empty():
		set2 = Data.set2.duplicate_deep()
	return {
		"log1": all1,
		"log2": all2,
		"log2_notes": all_notes,  # optional (added later; older backups don't have it)
		"set1": set1,
		"set2": set2,
		"groups": Store.load_groups(),
		"app": {"format": 3, "created": Time.get_datetime_string_from_system()},
	}


func _timestamp_name(prefix: String, ext: String) -> String:
	var t: Dictionary = Data.get_current_formatted_datetime()
	return "%s_%s%s%s_%s%s%s%s" % [prefix, t.year, t.month, t.day, t.hour, t.minute, t.second, ext]


## Writes a backup into the private exports folder and returns its full path
func save_all_files_to_export_folder(prefix := "SmileyLog_backup") -> String:
	var filename := _timestamp_name(prefix, ".json")
	Data.make_folder_if_not_exists(Data.folder_exports)
	Data.save_to_file(pack_all_days_to_json(), Data.folder_exports, filename)
	_rotate_backups()
	return OS.get_user_data_dir() + "/" + Data.folder_exports + "/" + filename


func _rotate_backups() -> void:
	var folder: String = OS.get_user_data_dir() + "/" + Data.folder_exports
	var files := Data.get_sorted_filenames(folder, ".json")
	files.sort_custom(func(a, b): return FileAccess.get_modified_time(folder + "/" + a) > FileAccess.get_modified_time(folder + "/" + b))
	for i in range(KEEP_BACKUPS, files.size()):
		DirAccess.remove_absolute(folder + "/" + files[i])
		DirAccess.remove_absolute(folder + "/" + files[i] + ".bak")


func _setting(parent: Control, title: String, control: Control) -> void:
	var box := UI.vbox(8)
	box.add_child(UI.dim_label(title, 28))
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(control)
	parent.add_child(box)


func _save_and_reload() -> void:
	Data.save_theme_settings()
	Data.menu_after_reload = 4
	Data.reload_ui()


func _update_last_backup() -> void:
	var folder: String = OS.get_user_data_dir() + "/" + Data.folder_exports
	var newest := 0
	if not DirAccess.dir_exists_absolute(folder):
		folder = ""
	for f in ([] if folder == "" else Data.get_sorted_filenames(folder, ".json")):
		newest = max(newest, FileAccess.get_modified_time(folder + "/" + f))
	if last_backup_label != null:
		last_backup_label.text = tr("No backup made yet") if newest == 0 else tr("Last backup: %s") % Time.get_datetime_string_from_unix_time(newest + int(Time.get_time_zone_from_system().bias) * 60, true).substr(0, 16)


func _share_file(path: String) -> void:
	if share != null:
		share.shareFile(path)
	else:
		UI.toast("Saved", path.get_file())
		OS.shell_show_in_file_manager(path)


func _share_backup() -> void:
	_share_file(save_all_files_to_export_folder())
	_update_last_backup()


func _save_backup_to() -> void:
	var filename := _timestamp_name("SmileyLog_backup", ".json")
	DisplayServer.file_dialog_show("Save backup", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), filename, false,
		DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.json"]), _on_save_picked)


func _on_save_picked(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		return  # cancelled
	var f := FileAccess.open(paths[0], FileAccess.WRITE)
	if f == null:
		UI.toast("Could not write the file", "Please try \"Share backup\" instead.", "error")
		return
	f.store_string(JSON.stringify(pack_all_days_to_json()))
	f.close()
	save_all_files_to_export_folder()  # keep an internal copy too
	_update_last_backup()
	UI.toast("Backup saved", paths[0].get_file())


# ------------------------------------------------------------------ restore
func _restore_pick() -> void:
	DisplayServer.file_dialog_show("Choose a backup", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.json"]), _on_restore_picked)


func _on_restore_picked(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		return
	var f := FileAccess.open(paths[0], FileAccess.READ)
	if f == null:
		UI.toast("Could not open this file", "", "error")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	preview_restore(parsed)


## Checks a backup and returns a description of problems ("" = ok)
static func validate_backup(d) -> String:
	if typeof(d) != TYPE_DICTIONARY:
		return TranslationServer.translate("This is not a backup file of this app.")
	for k in ["log1", "log2", "set1", "set2"]:
		if not d.has(k) or typeof(d[k]) != TYPE_DICTIONARY:
			return TranslationServer.translate("The file is missing \"%s\" – it is not a complete backup.") % k
	for day in d.log1:
		if not (str(day).length() == 8 and str(day).is_valid_int()) or typeof(d.log1[day]) != TYPE_DICTIONARY:
			return TranslationServer.translate("Unexpected entry in the daily data: %s") % str(day)
	for day in d.log2:
		if not (str(day).length() == 8 and str(day).is_valid_int()) or typeof(d.log2[day]) != TYPE_DICTIONARY:
			return TranslationServer.translate("Unexpected entry in the timeline data: %s") % str(day)
	if Store.set1_ids_sorted(d.set1).is_empty():
		return TranslationServer.translate("The backup contains no trackers.")
	return ""


func preview_restore(d) -> void:
	var problem := validate_backup(d)
	if problem != "":
		UI.confirm("Can't restore", problem + "\n\n" + tr("Nothing was changed."), "OK", func(): pass)
		return
	var days := []
	for k in d.log1:
		days.append(str(k))
	for k in d.log2:
		if not (str(k) in days):
			days.append(str(k))
	days.sort()
	var text := tr("This backup contains:\n• %d days of daily check-ins\n• %d days of timeline\n• %d trackers, %d activities") % [
		d.log1.size(), d.log2.size(), Store.set1_ids_sorted(d.set1).size(), Store.set2_ids(d.set2).size()]
	if not days.is_empty():
		text += "\n" + tr("• from %s to %s") % [Store.pretty_date(days[0], true), Store.pretty_date(days[-1], true)]
	text += "\n\n" + tr("Restoring REPLACES everything currently in the app. A safety backup of the current state is saved first (you can share it from the private backups afterwards).")
	UI.confirm("Restore this backup?", text, "Replace my data", func(): extract_file_to_logs(d), true)


func extract_file_to_logs(dataset: Dictionary) -> void:
	if validate_backup(dataset) != "":
		return
	# 1) safety backup of the current state
	save_all_files_to_export_folder("SmileyLog_before_restore")
	# 2) replace
	Data.delete_all_files_of_folder(OS.get_user_data_dir() + "/" + Data.folder_log1)
	Data.delete_all_files_of_folder(OS.get_user_data_dir() + "/" + Data.folder_log2)
	for time in dataset.log1:
		Data.save_to_file(dataset.log1[time], Data.folder_log1, str(time) + ".json")
	for time in dataset.log2:
		Data.save_to_file(dataset.log2[time], Data.folder_log2, str(time) + ".json")
	Data.delete_all_files_of_folder(OS.get_user_data_dir() + "/" + Data.folder_log2_notes)
	if dataset.has("log2_notes") and typeof(dataset.log2_notes) == TYPE_DICTIONARY:
		for day in dataset.log2_notes:
			if typeof(dataset.log2_notes[day]) == TYPE_DICTIONARY and str(day).length() == 8:
				Data.save_to_file(dataset.log2_notes[day], Data.folder_log2_notes, str(day) + ".json")
	Data.save_to_file(dataset.set1, Data.folder_settings, "set1.json")
	Data.save_to_file(dataset.set2, Data.folder_settings, "set2.json")
	if dataset.has("groups") and typeof(dataset.groups) == TYPE_DICTIONARY:
		Store.save_groups(dataset.groups)
	else:
		Store.save_groups({"log1": [], "log2": []})
	# (theme settings are intentionally kept)
	Store.invalidate_cache()
	UI.toast("Backup restored")
	Data.menu_after_reload = 4
	Data.reload_ui()


# ------------------------------------------------------------------ csv
func _share_csv(kind: String) -> void:
	var name := _timestamp_name("SmileyLog_" + kind, ".csv")
	Data.make_folder_if_not_exists(Data.folder_exports)
	var path: String = OS.get_user_data_dir() + "/" + Data.folder_exports + "/" + name
	var text := build_csv_daily() if kind == "daily" else build_csv_timeline()
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("﻿" + text)  # BOM so that Excel detects UTF-8 (emojis, umlauts)
	f.close()
	# keep only the newest csv files
	var folder: String = OS.get_user_data_dir() + "/" + Data.folder_exports
	var csvs := Data.get_sorted_filenames(folder, ".csv")
	csvs.reverse()
	for i in range(6, csvs.size()):
		DirAccess.remove_absolute(folder + "/" + csvs[i])
	_share_file(path)


static func _csv_escape(value: String, sep := ";") -> String:
	if value.contains("\n") or value.contains("\r") or value.contains(sep) or value.contains("\""):
		return "\"" + value.replace("\"", "\"\"") + "\""
	return value


static func _date_iso(key: String) -> String:
	return "%s-%s-%s" % [key.substr(0, 4), key.substr(4, 2), key.substr(6, 2)]


## date;weekday;<feature>;<feature> (note);...  values in the scale shown in the app
static func build_csv_daily(sep := ";") -> String:
	var set1 := Store.read_settings("set1.json")
	if set1.is_empty():
		set1 = Data.set1
	var ids := Store.set1_ids_sorted(set1, false)
	var header := ["date", "weekday"]
	for id in ids:
		var lab: String = UI.split_entry(set1[id])[1]
		header.append(_csv_escape(lab, sep))
		header.append(_csv_escape(lab + " (note)", sep))
	var lines := [sep.join(header)]
	var folder: String = OS.get_user_data_dir() + "/" + Data.folder_log1
	for f in Data.get_sorted_filenames(folder):
		var key: String = f.replace(".json", "")
		if not (key.length() == 8 and key.is_valid_int()):
			continue
		var day := Store.log1_day(key)
		var row := [_date_iso(key), Store.weekday_name(key)]
		for id in ids:
			var e = day.get(id, {})
			var v = null
			var n := ""
			if typeof(e) == TYPE_DICTIONARY:
				v = Store.display_value(set1[id], e.get("v"))
				n = str(e.get("n", ""))
			row.append("" if v == null else Store.format_value(v, false))
			row.append(_csv_escape(n, sep))
		lines.append(sep.join(row))
	return "\n".join(lines) + "\n"


## One row per activity per time span
static func build_csv_timeline(sep := ";") -> String:
	var set2 := Store.read_settings("set2.json")
	if set2.is_empty():
		set2 = Data.set2
	var groups := {}
	for g in Store.load_groups().log2:
		groups[g.id] = g.name
	var lines := [sep.join(["date", "weekday", "start", "end", "minutes", "activity_id", "activity", "group", "note"])]
	var folder: String = OS.get_user_data_dir() + "/" + Data.folder_log2
	for f in Data.get_sorted_filenames(folder):
		var key: String = f.replace(".json", "")
		if not (key.length() == 8 and key.is_valid_int()):
			continue
		for s in Store.day_spans(key):
			for id in s.ids:
				var a = set2.get(id, {})
				var lab: String = str(a.get("label", "#" + id)) if typeof(a) == TYPE_DICTIONARY else "#" + id
				var grp := str(groups.get(a.get("group", ""), "")) if typeof(a) == TYPE_DICTIONARY else ""
				lines.append(sep.join([_date_iso(key), Store.weekday_name(key), "%02d:%02d" % [s.from / 60, s.from % 60],
					"24:00" if s.to >= 1440 else "%02d:%02d" % [s.to / 60, s.to % 60], str(s.to - s.from), id, _csv_escape(lab, sep), _csv_escape(grp, sep), _csv_escape(s.note, sep)]))
	return "\n".join(lines) + "\n"
