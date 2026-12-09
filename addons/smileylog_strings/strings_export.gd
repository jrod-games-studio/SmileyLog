@tool
extends EditorExportPlugin
## On every Android (gradle) export, all texts from translations/strings.csv are
## written into android/build/res/values/strings.xml, between two marker
## comments. Google Play's automatic translation (Gemini) translates exactly
## this file; the app reads the result at startup (see globals/lang.gd).

const CSV := "res://translations/strings.csv"
const XML := "res://android/build/res/values/strings.xml"
const BEGIN := "<!-- SMILEYLOG STRINGS BEGIN (generated on export, do not edit) -->"
const END := "<!-- SMILEYLOG STRINGS END -->"


func _get_name() -> String:
	return "SmileyLogStrings"


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	if not ("android" in features):
		return
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://android/build/res/values")):
		push_warning("SmileyLog strings: no Android build template (android/build) – strings.xml not written")
		return
	var ids := _read_msgids()
	if ids.is_empty():
		return
	var block := BEGIN + "\n" + Lang.android_xml_entries(ids) + "\n    " + END
	var xml := ""
	if FileAccess.file_exists(XML):
		xml = FileAccess.get_file_as_string(XML)
		var a := xml.find(BEGIN)
		var b := xml.find(END)
		if a >= 0 and b > a:
			xml = xml.substr(0, a) + block + xml.substr(b + END.length())
		else:
			var close := xml.rfind("</resources>")
			xml = xml.substr(0, close) + "    " + block + "\n" + xml.substr(close)
	else:
		xml = '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    ' + block + "\n</resources>\n"
	var f := FileAccess.open(XML, FileAccess.WRITE)
	f.store_string(xml)
	f.close()
	print("SmileyLog strings: %d texts written to strings.xml" % ids.size())


static func _read_msgids() -> Array:
	var out := []
	var f := FileAccess.open(CSV, FileAccess.READ)
	if f == null:
		return out
	f.get_csv_line()  # header
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 0 and row[0] != "":
			out.append(row[0])
	return out
