extends Control
## Tab 3b: manage the activities of the timeline (set2).
## - "My groups": user defined groups (e.g. Food, Medication); hold & drag to sort
##   or to move an activity into a group.
## - "By usage": automatic groups from the last 30 days (daily / often / rarely / unused).
## Activities are never deleted, only hidden: their id stays in set2 so that
## all past days keep their meaning.

const SWATCHES := ["6A8CAF", "7FB3A6", "8FB996", "A3C4BC", "C9D6A3", "D9B26F", "E3A587", "C98B6B", "D98E9E", "B58DB6", "9A8C98", "8C9BB5", "5E9FA3", "B5A48C", "E0C9A6", "7C7C8A"]
const USAGE_NAMES := {"daily": "Almost every day", "often": "Often", "rarely": "Rarely", "unused": "Not used in the last 30 days"}

static var view := "groups"

var list: ReorderList
var scroll: ScrollContainer
var usage := {}


func _ready() -> void:
	var root := UI.vbox(20)
	var m := UI.margin(root, Data.margin_side, 30, Data.margin_side, 0)
	add_child(m)
	UI.full_rect(m)
	var top := UI.hbox(16)
	var add_a := UI.button("+  New activity", "accent", 36)
	add_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_a.pressed.connect(func(): _edit_activity(""))
	var add_g := UI.button("+  New group", "field", 36)
	add_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_g.pressed.connect(func(): _edit_group(""))
	top.add_child(add_a)
	top.add_child(add_g)
	root.add_child(top)
	UI.add_hint(root, "mod2", "⚙️ These are the activities for your timeline, e.g. Rest, Work or a walk. Sort them into groups to find them faster.")
	var sw := UI.segmented([["groups", "My groups"], ["usage", "By usage"]], view, func(k):
		view = k
		_build_list(), 28, true)
	root.add_child(UI.margin(sw, 60, 0, 60, 0))
	scroll = UI.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	list = ReorderList.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.scroll = scroll
	scroll.add_child(list)
	list.item_tapped.connect(_edit_activity)
	list.header_tapped.connect(func(gid): if view == "groups" and gid != "": _edit_group(gid))
	list.order_changed.connect(_save_order)


func activate():
	self.show()
	Data.node_log.log2.load_set2()
	usage = Store.activity_usage(Store.today_key(), 30)
	_build_list()


func _ids_sorted() -> Array:
	var ids := Store.set2_ids(Data.set2, true)
	ids.sort_custom(func(a, b):
		var ia := int(Data.set2[a].get("idx", 1000 + int(a) if str(a).is_valid_int() else 9999))
		var ib := int(Data.set2[b].get("idx", 1000 + int(b) if str(b).is_valid_int() else 9999))
		return ia < ib)
	return ids


func _build_list() -> void:
	for c in list.get_children():
		c.queue_free()
	var ids := _ids_sorted()
	if view == "groups":
		var groups: Array = Store.load_groups().log2
		var gids := groups.map(func(g): return g.id)
		var ungrouped := ids.filter(func(i): return not str(Data.set2[i].get("group", "")) in gids)
		list.add_child(_hint("Tap to edit  ·  hold and drag to sort or move into a group"))
		if not groups.is_empty():
			list.add_header_row(_header_row("Not in a group", "", ungrouped.size()), "")
		for id in ungrouped:
			list.add_item_row(_item_row(id), id)
		for g in groups:
			var members := ids.filter(func(i): return str(Data.set2[i].get("group", "")) == g.id)
			list.add_header_row(_header_row(str(g.name), g.id, members.size()), g.id)
			for id in members:
				list.add_item_row(_item_row(id), id)
	else:
		list.add_child(_hint("Grouped automatically by how often you logged them in the last 30 days."))
		for cls in ["daily", "often", "rarely", "unused"]:
			var members := ids.filter(func(i): return Store.usage_class(usage.get(i)) == cls)
			if members.is_empty():
				continue
			members.sort_custom(func(a, b): return (usage[a].count if usage.has(a) else 0) > (usage[b].count if usage.has(b) else 0))
			var h := _header_row(USAGE_NAMES[cls], "", members.size())
			h.set_meta("kind", "static")
			list.add_child(h)
			for id in members:
				list.add_tap_row(_item_row(id), id)
	list.add_child(UI.spacer(0, 160))


func _hint(t: String) -> Label:
	var l := UI.dim_label(t, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _header_row(name: String, gid: String, count: int) -> Control:
	var h := UI.hbox(12)
	h.custom_minimum_size = Vector2(0, 100)
	var l := UI.label(name, 38, Data.color_area if gid != "" else Data.color_font_dim)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(UI.spacer(8, 0))
	h.add_child(l)
	h.add_child(UI.dim_label(str(count), 30))
	if gid != "":
		h.add_child(UI.icon("edit", "✎", 44, Data.color_font_dim))
	h.add_child(UI.spacer(12, 0))
	for c in h.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _item_row(id: String) -> Control:
	var a: Dictionary = Data.set2[id]
	var hidden := bool(a.get("hidden", false))
	var p := UI.panel(Data.color_sep2, 30, 20)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := UI.hbox(18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sw := Panel.new()
	sw.custom_minimum_size = Vector2(22, 70)
	sw.add_theme_stylebox_override("panel", UI.box(Color(str(a.get("color", "888888"))), 11))
	var nm := UI.label(str(a.label), 38, Data.color_font if not hidden else Data.color_font_dim)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	var u = usage.get(id)
	var info := UI.dim_label((tr("%d days") % u.days) if u != null else "–", 26)
	h.add_child(UI.icon("drag", "⋮⋮", 44, Data.color_font_dim) if view == "groups" else UI.spacer(4, 0))
	h.add_child(sw)
	h.add_child(nm)
	h.add_child(info)
	var eye := UI.button("👁" if not hidden else "—", "ghost" if not hidden else "chip", 32, Vector2(96, 80))
	UI.set_button_icon(eye, "eye" if not hidden else "eye_off", "👁" if not hidden else "—", 50, Data.color_font_dim)
	eye.pressed.connect(func():
		Data.set2[id]["hidden"] = not hidden
		_save_set2()
		_build_list())
	h.add_child(eye)
	for c in h.get_children():
		if c != eye:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if hidden:
		p.modulate = Color(1, 1, 1, 0.6)
	return p


func _save_set2() -> void:
	Data.node_log.log2.save_set2()
	Data.node_log.log2.is_up2date = false
	Data.node_chart.log2.is_up2date = false
	Data.node_main.show_saved()


func _save_order() -> void:
	var idx := 0
	for section in list.get_structure():
		var gid: String = section[0]
		for id in section[1]:
			Data.set2[id]["idx"] = idx
			if gid == "":
				Data.set2[id].erase("group")
			else:
				Data.set2[id]["group"] = gid
			idx += 1
	_save_set2()
	_build_list.call_deferred()


# ------------------------------------------------------------------ activity editor
func _edit_activity(id: String) -> void:
	var is_new := id == "" or not Data.set2.has(id)
	var a: Dictionary = {"label": "", "color": SWATCHES[randi() % SWATCHES.size()]} if is_new else Data.set2[id].duplicate()
	var modal := UI.open_modal("New activity" if is_new else "Edit activity", false, 0.94)
	var sc := UI.scroll()
	modal.add_child(sc)
	UI.modal_flex(modal, sc, 1300)
	var v := UI.vbox(26)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var parts := UI.split_entry(a)
	v.add_child(UI.dim_label("Symbol and name", 30))
	var row := UI.hbox(16)
	var sym := LineEdit.new()
	sym.text = parts[0]
	sym.placeholder_text = "🚬"
	sym.custom_minimum_size = Vector2(150, 110)
	sym.alignment = HORIZONTAL_ALIGNMENT_CENTER
	sym.add_theme_font_size_override("font_size", 48)
	sym.max_length = 16
	sym.emoji_menu_enabled = true
	sym.select_all_on_focus = true
	var nm := LineEdit.new()
	nm.text = parts[1]
	nm.placeholder_text = "Name"
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.add_theme_font_size_override("font_size", 42)
	row.add_child(sym)
	row.add_child(nm)
	v.add_child(row)

	var sym_hint := UI.dim_label("Any emoji works: tap the field and use your keyboard's emoji button, or pick one below.", 26)
	sym_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sym_hint)
	var emo := GridContainer.new()
	emo.columns = 7
	emo.add_theme_constant_override("h_separation", 8)
	emo.add_theme_constant_override("v_separation", 8)
	for e in ["😴", "🛋️", "💨", "🧘", "🚶", "🚴", "🍽️", "☕", "🚬", "🍷", "💊", "💻", "📱", "📺", "📖", "🧹", "🛒", "🚗", "👥", "📞", "🚿", "🌳", "🎮", "🎵", "🩺", "🤕", "😵", "❤️"]:
		var b := UI.button(e, "chip", 44, Vector2(0, 96))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): sym.text = e)
		emo.add_child(b)
	v.add_child(emo)

	v.add_child(UI.dim_label("Color", 30))
	var colors := GridContainer.new()
	colors.columns = 8
	colors.add_theme_constant_override("h_separation", 10)
	colors.add_theme_constant_override("v_separation", 10)
	var chosen := {"c": str(a.color)}
	var picker := ColorPickerButton.new()
	var refresh_sw := func():
		for c in colors.get_children():
			if c.has_meta("hex"):
				var sel: bool = c.get_meta("hex").to_lower() == chosen.c.to_lower()
				c.add_theme_stylebox_override("normal", UI.box(Color(c.get_meta("hex")), 24, 6 if sel else 0, Data.color_font))
				c.add_theme_stylebox_override("hover", c.get_theme_stylebox("normal"))
	for hex in SWATCHES:
		var b := Button.new()
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("hex", hex)
		b.pressed.connect(func():
			chosen.c = hex
			picker.color = Color(hex)
			refresh_sw.call())
		colors.add_child(b)
	v.add_child(colors)
	refresh_sw.call()
	var custom := UI.hbox(16)
	custom.add_child(UI.dim_label("Custom color", 30))
	picker.color = Color(chosen.c)
	picker.custom_minimum_size = Vector2(0, 84)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.edit_alpha = false
	picker.color_changed.connect(func(c):
		chosen.c = c.to_html(false)
		refresh_sw.call())
	custom.add_child(picker)
	v.add_child(custom)

	v.add_child(UI.dim_label("Group", 30))
	var gitems := [["", "No group"]]
	var gnames := {"": "No group"}
	for g in Store.load_groups().log2:
		gitems.append([g.id, str(g.name)])
		gnames[g.id] = str(g.name)
	var gsel := {"id": str(a.get("group", ""))}
	if not gnames.has(gsel.id):
		gsel.id = ""
	var gbtn := UI.dropdown_button(gnames[gsel.id], 38)
	gbtn.pressed.connect(func():
		UI.pick("Group", gitems, gsel.id, func(id):
			gsel.id = id
			UI.set_dropdown_text(gbtn, gnames[id])))
	v.add_child(gbtn)

	if not is_new:
		var hide := UI.button("Show in the picker again" if a.get("hidden", false) else "Hide (delete)", "field" if a.get("hidden", false) else "danger", 34)
		hide.pressed.connect(func():
			var now_hidden := not bool(Data.set2[id].get("hidden", false))
			Data.set2[id]["hidden"] = now_hidden
			_save_set2()
			UI.close_modal(v)
			_build_list()
			if now_hidden:
				UI.toast("Hidden. Past entries are kept and still shown in charts."))
		v.add_child(hide)

	var btns := UI.hbox(20)
	var cancel := UI.button("Cancel", "field")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): UI.close_modal(v))
	var save := UI.button("Save", "accent")
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func():
		var label := UI.join_label(sym.text, nm.text)
		if nm.text.strip_edges() == "" and sym.text.strip_edges() == "":
			UI.toast("Please enter a name", "", "warn")
			return
		var target := id if not is_new else Store.next_id(Data.set2)
		a["label"] = label
		a["color"] = chosen.c
		if sym.text.strip_edges() != "":
			a["symbol"] = sym.text.strip_edges()
		else:
			a.erase("symbol")
		var gid: String = gsel.id
		if gid == "":
			a.erase("group")
		else:
			a["group"] = gid
		if is_new:
			a["idx"] = Store.set2_ids(Data.set2).size()
		Data.set2[target] = a
		_save_set2()
		UI.close_modal(v)
		_build_list())
	btns.add_child(cancel)
	btns.add_child(save)
	modal.add_child(btns)


# ------------------------------------------------------------------ groups
func _edit_group(gid: String) -> void:
	var g := Store.load_groups()
	var gi := -1
	for i in g.log2.size():
		if g.log2[i].id == gid:
			gi = i
	var v := UI.open_modal("New group" if gi < 0 else "Edit group")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "e.g. Food, Medication, Rest"
	name_edit.text = "" if gi < 0 else str(g.log2[gi].name)
	name_edit.custom_minimum_size = Vector2(0, 110)
	name_edit.add_theme_font_size_override("font_size", 42)
	v.add_child(name_edit)
	if gi >= 0:
		var mv := UI.hbox(16)
		for d in [-1, 1]:
			var b := UI.button("Move up" if d < 0 else "Move down", "field", 34)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = (gi == 0 and d < 0) or (gi == g.log2.size() - 1 and d > 0)
			b.pressed.connect(func():
				var g2 := Store.load_groups()
				var j: int = clamp(gi + d, 0, g2.log2.size() - 1)
				var tmp = g2.log2[gi]
				g2.log2[gi] = g2.log2[j]
				g2.log2[j] = tmp
				Store.save_groups(g2)
				UI.close_modal(v)
				_build_list())
			mv.add_child(b)
		v.add_child(mv)
		var del := UI.button("Delete group", "danger", 34)
		del.pressed.connect(func():
			UI.close_modal(v)
			UI.confirm("Delete group?", "The activities stay, they are just no longer in this group.", "Delete", func():
				var g2 := Store.load_groups()
				g2.log2 = g2.log2.filter(func(x): return x.id != gid)
				Store.save_groups(g2)
				for id in Store.set2_ids(Data.set2):
					if str(Data.set2[id].get("group", "")) == gid:
						Data.set2[id].erase("group")
				_save_set2()
				_build_list(), true))
		v.add_child(del)
	var save := UI.button("Save", "accent")
	save.pressed.connect(func():
		var name := name_edit.text.strip_edges()
		if name == "":
			UI.toast("Please enter a name", "", "warn")
			return
		var g2 := Store.load_groups()
		if gi < 0:
			g2.log2.append({"id": Store.new_group_id(g2.log2), "name": name})
		else:
			g2.log2[gi].name = name
		Store.save_groups(g2)
		UI.close_modal(v)
		_build_list())
	v.add_child(save)
