class_name SpanNoteEditor
extends RefCounted
## Overlay to write the note of one timeline card (time span). Same look as the tracker note editor.

var card: Control   # the time span card (activity.gd)
var content: VBoxContainer
var edit: TextEdit
var original := ""


static func open(span_card: Control) -> SpanNoteEditor:
	var e := SpanNoteEditor.new()
	e.card = span_card
	e._build()
	return e


func _build() -> void:
	original = card.note
	card.update_times()
	var t: String = card.time
	var span := "%s:%s–%s:%s" % [t.substr(0, 2), t.substr(2, 2), t.substr(5, 2), t.substr(7, 2)]
	content = UI.open_modal(span, false, 0.94)
	content.set_meta("note_editor", self)

	var names := []
	for a in card.sel_activities.get_children():
		if Data.set2.has(str(a.id)):
			names.append(UI.split_entry(Data.set2[str(a.id)])[1])
	var key: String = Data.year_month_day
	var day_txt := "%s %s" % [Store.weekday_name(key), Store.pretty_date(key, true)]
	if not names.is_empty():
		day_txt += " · " + ", ".join(names)
	var day := UI.dim_label(day_txt, 30)
	day.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(day)

	edit = TextEdit.new()
	edit.text = original
	edit.placeholder_text = "What happened? How did it feel?"
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.add_theme_font_size_override("font_size", 36)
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

	var btns := UI.hbox(16)
	if original.strip_edges() != "":
		var del := UI.button("Delete", "danger", 34)
		del.pressed.connect(func():
			UI.confirm("Delete note?", "The note of this time span will be removed.", "Delete", func(): _save(""), true))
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
	_focus.call_deferred()


func _focus() -> void:
	if not is_instance_valid(edit):
		return
	edit.grab_focus()
	edit.set_caret_line(edit.get_line_count() - 1)
	edit.set_caret_column(edit.get_line(edit.get_line_count() - 1).length())


func _cancel() -> void:
	if edit.text == original:
		UI.close_modal(content)
		return
	UI.confirm("Discard changes?", "Your changes to this note will be lost.", "Discard", func(): UI.close_modal(content), true)


func _save(text: String) -> void:
	text = text.strip_edges(false, true)
	UI.close_modal(content)
	if is_instance_valid(card):
		card.set_note(text)
		Data.node_log.log2.auto_save()
