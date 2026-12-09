## "Open-source licenses" screen: app license, Godot, plugins, fonts and the
## third-party parts of the Godot engine. Texts are only built when expanded.
class_name LicensesView

const REPO_URL := "https://github.com/jrod-games-studio/smileylog"


static func open() -> void:
	var modal := UI.open_modal("Open-source licenses", true, 0.94)
	var sc := UI.scroll()
	modal.add_child(sc)
	var v := UI.vbox(18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	UI.modal_flex(modal, sc, 1500)

	var intro := UI.dim_label("SmileyLog is free software and is built with the open-source components below. Thank you to everyone who made them.", 28)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(intro)

	_entry(v, "SmileyLog", "GPL-3.0-or-later · © 2026 JRod Games\n" + REPO_URL,
		func(): return "SmileyLog is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.\n\nThe names \"SmileyLog\" and \"JRod Games\" and the app icon are not covered by this license.\n\n" + LicenseTexts.GPL3)
	_entry(v, "Godot Engine", "MIT License · godotengine.org",
		func(): return Engine.get_license_text())
	_entry(v, "OmnEmoji (Godot plugin)", "MIT License · © 2024-2025 gllm",
		func(): return LicenseTexts.OMNEMOJI_MIT)
	_entry(v, "Roboto (font)", "SIL Open Font License 1.1 · © 2011 The Roboto Project Authors",
		func(): return LicenseTexts.ROBOTO_OFL)
	_entry(v, "Noto Color Emoji (font)", "SIL Open Font License 1.1 · © 2022 Google Inc.",
		func(): return LicenseTexts.NOTO_COLOR_EMOJI_OFL)
	_entry(v, "Noto Sans (font)", "SIL Open Font License 1.1 · © 2022 The Noto Project Authors",
		func(): return LicenseTexts.NOTO_SANS_OFL)

	v.add_child(UI.margin(UI.label("Parts of the Godot Engine", 38), 0, 24, 0, 0))
	var note := UI.dim_label("The Godot Engine itself includes these third-party components.", 26)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	_entry(v, "Components and copyright", TranslationServer.translate("%d components") % Engine.get_copyright_info().size(),
		func(): return _godot_components(), false)
	var lic: Dictionary = Engine.get_license_info()
	var names := lic.keys()
	names.sort()
	for n in names:
		var key: String = n
		_entry(v, key, "", func(): return str(lic[key]))


static func _godot_components() -> String:
	var lines := PackedStringArray()
	for c in Engine.get_copyright_info():
		var parts: Array = c.get("parts", [])
		for p in parts:
			var cr := PackedStringArray(p.get("copyright", []))
			lines.append("%s\n%s\nLicense: %s\n" % [c.get("name", ""), "\n".join(cr), p.get("license", "")])
	return "\n".join(lines)


## A card with title, subtitle and a toggle that shows the full license text.
static func _entry(parent: Control, title: String, sub: String, text_fn: Callable, flow := true) -> void:
	var card := UI.panel(Data.color_bg, 30, 28)
	var v := UI.vbox(10)
	card.add_child(v)
	var t := UI.label(title, 34)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if sub != "":
		var s := UI.dim_label(sub, 24)
		s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(s)
	var b := UI.button(TranslationServer.translate("Show license text"), "ghost", 28, Vector2(0, 80))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(b)
	var st := {"body": null}  # lambdas copy local variables, so keep state in a dictionary
	b.pressed.connect(func():
		if st.body == null:
			var l := UI.dim_label("", 22)
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.text = reflow(text_fn.call()) if flow else text_fn.call()
			v.add_child(l)
			st.body = l
		else:
			st.body.visible = not st.body.visible
		b.text = TranslationServer.translate("Hide license text" if st.body.visible else "Show license text"))
	parent.add_child(card)


## License files are wrapped at ~80 characters. Join the lines of each paragraph
## so the text wraps nicely on a phone; keep blank lines and list items.
static func reflow(text: String) -> String:
	var out := PackedStringArray()
	for para in text.replace("\r\n", "\n").split("\n\n"):
		var lines := PackedStringArray()
		for line in para.split("\n"):
			var t := line.strip_edges()
			if t == "":
				continue
			var starts_item := t.begins_with("-") or t.begins_with("*") or (t.length() > 2 and t[0].is_valid_int() and t[1] in [".", ")"]) or t.begins_with("Copyright") or t.begins_with("©")
			if lines.is_empty() or starts_item:
				lines.append(t)
			else:
				lines[lines.size() - 1] += " " + t
		out.append("\n".join(lines))
	return "\n\n".join(out)
