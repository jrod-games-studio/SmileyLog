extends Control
## Tab 3a: manage daily features. Tap a feature to edit it, hold and drag to
## reorder or to move it into a group. Changes are saved immediately.

const TYPE_ICONS := {0: "😄→😢", 1: "😢→😄", 2: "▂→█", 3: "🕒", 4: "🌑→🌕"}

var list: ReorderList
var scroll: ScrollContainer


func _ready() -> void:
	set_process(false)
	var root := UI.vbox(20)
	var m := UI.margin(root, Data.margin_side, 30, Data.margin_side, 0)
	add_child(m)
	UI.full_rect(m)
	var top := UI.hbox(16)
	var add_f := UI.button("+  New tracker", "accent", 36)
	add_f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_f.pressed.connect(func(): FeatureEditor.open("", func(_id): _refresh_all()))
	var add_g := UI.button("+  New group", "field", 36)
	add_g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_g.pressed.connect(func(): _edit_group(""))
	top.add_child(add_f)
	top.add_child(add_g)
	root.add_child(top)
	UI.add_hint(root, "mod1", "⚙️ Here you choose what you rate in your daily check-in, e.g. Energy, Pain or Sleep. Each tracker gets an emoji and a range. Groups keep long lists tidy.")
	var hint := UI.dim_label("Tap to edit  ·  hold and drag to reorder or move into a group", 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)
	scroll = UI.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	list = ReorderList.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.scroll = scroll
	scroll.add_child(list)
	list.item_tapped.connect(func(id): FeatureEditor.open(id, func(_id): _refresh_all()))
	list.header_tapped.connect(func(gid): if gid != "": _edit_group(gid))
	list.order_changed.connect(_save_order)


func activate():
	self.show()
	_build_list()


# kept for compatibility with older callers
func enable_save_button():
	pass


func disable_save_button():
	pass


func _build_list() -> void:
	for c in list.get_children():
		c.queue_free()
	var groups: Array = Store.load_groups().log1
	var gids := [""]
	for g in groups:
		gids.append(g.id)
	var ids := Store.set1_ids_sorted(Data.set1, false)
	var by_group := {}
	for gid in gids:
		by_group[gid] = []
	for id in ids:
		var gid := str(Data.set1[id].get("group", ""))
		if not by_group.has(gid):
			gid = ""
		by_group[gid].append(id)
	if not groups.is_empty():
		list.add_header_row(_header_row("Not in a group", "", by_group[""].size()), "")
	for id in by_group[""]:
		list.add_item_row(_item_row(id), id)
	for g in groups:
		list.add_header_row(_header_row(str(g.name), g.id, by_group[g.id].size()), g.id)
		for id in by_group[g.id]:
			list.add_item_row(_item_row(id), id)
	list.add_child(UI.spacer(0, 160))


func _header_row(name: String, gid: String, count: int) -> Control:
	var h := UI.hbox(12)
	h.custom_minimum_size = Vector2(0, 100)
	var l := UI.label(name, 40, Data.color_area if gid != "" else Data.color_font_dim)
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
	var f: Dictionary = Data.set1[id]
	var active := bool(f.get("active", true))
	var p := UI.panel(Data.color_sep2, 30, 22)
	var h := UI.hbox(18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var handle := UI.icon("drag", "⋮⋮", 44, Data.color_font_dim)
	var parts := UI.split_entry(f)
	var sym := UI.label(parts[0] if parts[0] != "" else "•", 44, null, HORIZONTAL_ALIGNMENT_CENTER)
	sym.custom_minimum_size.x = 64
	var nm := UI.label(parts[1], 38, Data.color_font if active else Data.color_font_dim)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	var info := UI.dim_label("%s  %d–%d" % [TYPE_ICONS.get(int(f.get("positive", 1)), ""), int(f.get("min", 0)), int(f.get("max", 10))], 26)
	h.add_child(handle)
	h.add_child(sym)
	h.add_child(nm)
	h.add_child(info)
	var eye := UI.button("👁" if active else "—", "ghost" if active else "chip", 32, Vector2(96, 80))
	UI.set_button_icon(eye, "eye" if active else "eye_off", "👁" if active else "—", 50, Data.color_font_dim)
	eye.tooltip_text = "Show / hide in the daily list"
	eye.pressed.connect(func():
		Data.set1[id]["active"] = not active
		Data.node_log.log1.save_set1()
		_refresh_all())
	h.add_child(eye)
	for c in [handle, sym, nm, info]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if not active:
		p.modulate = Color(1, 1, 1, 0.6)
	return p


func _save_order() -> void:
	var idx := 0
	for section in list.get_structure():
		var gid: String = section[0]
		for id in section[1]:
			Data.set1[id]["idx"] = idx
			if gid == "":
				Data.set1[id].erase("group")
			else:
				Data.set1[id]["group"] = gid
			idx += 1
	Data.node_log.log1.save_set1()
	_mark_dirty()
	# refresh group counters
	_build_list.call_deferred()


func _refresh_all() -> void:
	_mark_dirty()
	_build_list()


func _mark_dirty() -> void:
	Data.node_log.log1.is_up2date = false
	Data.node_chart.log1.is_up2date = false
	Data.node_main.show_saved()


# ------------------------------------------------------------------ groups
func _edit_group(gid: String) -> void:
	var g := Store.load_groups()
	var list_g: Array = g.log1
	var gi := -1
	for i in list_g.size():
		if list_g[i].id == gid:
			gi = i
	var v := UI.open_modal("New group" if gi < 0 else "Edit group")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "e.g. Sleep, Food, Medication"
	name_edit.text = "" if gi < 0 else str(list_g[gi].name)
	name_edit.custom_minimum_size = Vector2(0, 110)
	name_edit.add_theme_font_size_override("font_size", 42)
	v.add_child(name_edit)
	if gi >= 0:
		var mv := UI.hbox(16)
		var up := UI.button("Move up", "field", 34)
		up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		up.disabled = gi == 0
		var down := UI.button("Move down", "field", 34)
		down.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		down.disabled = gi == list_g.size() - 1
		up.pressed.connect(func(): _move_group(gid, -1); UI.close_modal(v))
		down.pressed.connect(func(): _move_group(gid, 1); UI.close_modal(v))
		mv.add_child(up)
		mv.add_child(down)
		v.add_child(mv)
		var del := UI.button("Delete group", "danger", 34)
		del.pressed.connect(func():
			UI.close_modal(v)
			UI.confirm("Delete group?", "The trackers stay, they are just no longer in this group.", "Delete", func(): _delete_group(gid), true))
		v.add_child(del)
	var save := UI.button("Save", "accent")
	save.pressed.connect(func():
		var name := name_edit.text.strip_edges()
		if name == "":
			UI.toast("Please enter a name", "", "warn")
			return
		var g2 := Store.load_groups()
		if gi < 0:
			g2.log1.append({"id": Store.new_group_id(g2.log1), "name": name, "collapsed": false})
		else:
			for grp in g2.log1:
				if grp.id == gid:
					grp.name = name
		Store.save_groups(g2)
		UI.close_modal(v)
		_refresh_all())
	v.add_child(save)


func _move_group(gid: String, d: int) -> void:
	var g := Store.load_groups()
	for i in g.log1.size():
		if g.log1[i].id == gid:
			var j: int = clamp(i + d, 0, g.log1.size() - 1)
			var tmp = g.log1[i]
			g.log1[i] = g.log1[j]
			g.log1[j] = tmp
			break
	Store.save_groups(g)
	_refresh_all()


func _delete_group(gid: String) -> void:
	var g := Store.load_groups()
	g.log1 = g.log1.filter(func(x): return x.id != gid)
	Store.save_groups(g)
	for id in Store.set1_ids_sorted(Data.set1, false):
		if str(Data.set1[id].get("group", "")) == gid:
			Data.set1[id].erase("group")
	Data.node_log.log1.save_set1()
	_refresh_all()
