class_name NoteEditor
extends RefCounted
## Overlay to write the note of a daily feature.
## - title: feature symbol + name, and the day the note belongs to
## - keyboard opens right away; the overlay moves above it
## - quick chips: insert the current time or one of your recent notes
## - Save / Cancel / Delete; tapping outside does not discard the text

var symptom: Control        # the symptom row (symptom.gd)
var content: VBoxContainer
var edit: TextEdit
var original := ""


static func open(symptom_row: Control) -> NoteEditor:
	var e := NoteEditor.new()
	e.symptom = symptom_row
	e._build()
	return e


func _build() -> void:
	var id: String = symptom.id
	original = str(Data.symptoms_dict.get(id, {}).get("n", ""))
	content = UI.open_modal(symptom.label.text, false, 0.94)
	content.set_meta("note_editor", self)

	var key: String = Data.year_month_day
	var day := UI.dim_label("%s %s" % [Store.weekday_name(key), Store.pretty_date(key, true)], 30)
	content.add_child(day)

	edit = TextEdit.new()
	edit.text = original
	edit.placeholder_text = "What happened? How did it feel?"
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.add_theme_font_size_override("font_size", 38)
	edit.add_theme_constant_override("line_spacing", 8)
	edit.context_menu_enabled = true
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UI.box(Data.color_sep1, 28)
	sb.set_content_margin_all(26)
	edit.add_theme_stylebox_override("normal", sb)
	edit.add_theme_stylebox_override("focus", UI.box(Data.color_sep1, 28, 4, Data.color_area))
	edit.get_theme_stylebox("focus").set_content_margin_all(26)
	content.add_child(edit)
	UI.modal_flex(content, edit, 640)

	# --- quick inserts
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 12)
	chips.add_theme_constant_override("v_separation", 12)
	if key == Store.today_key():
		var t := Time.get_datetime_dict_from_system(false)
		var stamp := "%02d:%02d" % [t.hour, t.minute]
		chips.add_child(_chip("🕒 " + stamp, stamp + " "))
	for n in _recent_notes(id, key, 4):
		chips.add_child(_chip(_short(n, 26), n))
	if chips.get_child_count() > 0:
		content.add_child(chips)

	# --- buttons
	var btns := UI.hbox(16)
	if original.strip_edges() != "":
		var del := UI.button("Delete", "danger", 34)
		del.pressed.connect(func():
			UI.confirm("Delete note?", "The note for this day will be removed.", "Delete", func(): _save(""), true))
		btns.add_child(del)
	var cancel := UI.button("Cancel", "field", 36)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_cancel)
	var save := UI.button("Save", "accent", 36)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func(): _save(edit.text))
	btns.add_child(cancel)
	btns.add_child(save)
	content.add_child(btns)

	# open the keyboard with the cursor at the end
	_focus.call_deferred()


func _focus() -> void:
	if not is_instance_valid(edit):
		return
	edit.grab_focus()
	edit.set_caret_line(edit.get_line_count() - 1)
	edit.set_caret_column(edit.get_line(edit.get_line_count() - 1).length())


func _chip(text: String, insert: String) -> Button:
	var b := UI.button(text, "chip", 30, Vector2(0, 84))
	b.pressed.connect(func():
		var t := edit.text
		if t != "" and not t.ends_with(" ") and not t.ends_with("\n"):
			edit.insert_text_at_caret(" ")
		edit.insert_text_at_caret(insert)
		edit.grab_focus())
	return b


static func _short(t: String, n: int) -> String:
	t = t.replace("\n", " ").strip_edges()
	return t if t.length() <= n else t.substr(0, n - 1) + "…"


## Distinct notes of this feature from the last 60 days (newest first)
static func _recent_notes(id: String, key: String, max_n: int) -> Array:
	var out := []
	for i in range(1, 61):
		var d := Store.log1_day(Store.key_add_days(key, -i))
		var e = d.get(id, {})
		if typeof(e) == TYPE_DICTIONARY:
			var n := str(e.get("n", "")).strip_edges()
			if n != "" and not (n in out):
				out.append(n)
				if out.size() >= max_n:
					break
	return out


func _cancel() -> void:
	if edit.text == original:
		UI.close_modal(content)
		return
	UI.confirm("Discard changes?", "Your changes to this note will be lost.", "Discard", func(): UI.close_modal(content), true)


func _save(text: String) -> void:
	text = text.strip_edges(false, true)
	UI.close_modal(content)
	if is_instance_valid(symptom):
		symptom.set_note(text)
