extends Control
## In-game browser for original APK 1.99969 ScriptableObject catalogs, icons and audio.
## This is a provenance/data browser. It does not replace active remake gameplay rules.

const PER_PAGE := 24
const TABS := [
	["items", "VẬT PHẨM • 1.003"],
	["units", "QUÁI / UNIT • 208"],
	["craft", "CHẾ TẠO • 218"],
	["combine", "KẾT HỢP • 141"],
	["audio", "ÂM THANH • 51"],
]
const TAB_COLORS := {
	"items": "#79c9ff", "units": "#ffab86", "craft": "#7fe0b0", "combine": "#ffd479", "audio": "#c3a6ff",
}

var main: Node
var data: Dictionary = {}
var localization: Dictionary = {}
var active_tab := "items"
var filtered: Array = []
var page := 0
var rows_box: VBoxContainer
var search_field: LineEdit
var status_label: Label
var page_label: Label
var audio_label: Label
var audio_player: AudioStreamPlayer
var tab_buttons: Dictionary = {}
var prev_button: Button
var next_button: Button


func setup(main_node: Node) -> void:
	main = main_node
	data = GameData.originals()
	localization = GameData.original_localization("en")
	_build()
	_apply_filter()


func _panel(bg: Color, border: Color, radius: int = 8, margin: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


func _label(text: String, size: int = 14, color: Color = Color("#e8f0fb")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("#07101de8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	add_child(margin)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel(Color("#0d1829"), Color("#456187"), 12, 14.0))
	margin.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	v.add_child(header)
	header.add_child(_label("KHO NGUYÊN BẢN  •  APK 1.99969", 21, Color("#ffe0a0")))
	header.add_child(_label("ScriptableObject đã giải mã từ libil2cpp/metadata; cây gốc không bị sửa.", 12, Color("#8daed2")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var stop := Button.new()
	stop.text = "■ DỪNG ÂM"
	stop.add_theme_stylebox_override("normal", _panel(Color("#1c2d49"), Color("#536d94"), 6, 6.0))
	stop.pressed.connect(func() -> void:
		if audio_player != null:
			audio_player.stop()
			audio_label.text = "Âm thanh gốc: đang dừng."
	)
	header.add_child(stop)
	var close := Button.new()
	close.text = "ĐÓNG  [Esc]"
	close.add_theme_stylebox_override("normal", _panel(Color("#633d36"), Color("#cf806a"), 6, 7.0))
	close.pressed.connect(func() -> void: main._on_close_overlay())
	header.add_child(close)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for tab in TABS:
		var b := Button.new()
		b.text = str(tab[1])
		b.custom_minimum_size = Vector2(182, 34)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_stylebox_override("normal", _panel(Color("#182942"), Color("#405c80"), 6, 6.0))
		b.add_theme_stylebox_override("hover", _panel(Color("#233b5c"), Color("#75a7db"), 6, 6.0))
		b.pressed.connect(_set_tab.bind(str(tab[0])))
		tabs.add_child(b)
		tab_buttons[str(tab[0])] = b

	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 10)
	v.add_child(search_row)
	search_field = LineEdit.new()
	search_field.placeholder_text = "Tìm theo tên asset, từ khóa bản địa hóa, mã gốc…"
	search_field.clear_button_enabled = true
	search_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_field.custom_minimum_size = Vector2(400, 34)
	search_field.add_theme_font_size_override("font_size", 14)
	search_field.add_theme_color_override("font_color", Color("#eff6ff"))
	search_field.add_theme_stylebox_override("normal", _panel(Color("#091321"), Color("#4d6b92"), 6, 8.0))
	search_field.text_changed.connect(func(_q: String) -> void:
		page = 0
		_apply_filter()
	)
	search_row.add_child(search_field)
	status_label = _label("", 13, Color("#aac4e4"))
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	search_row.add_child(status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 420)
	v.add_child(scroll)
	rows_box = VBoxContainer.new()
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_box.add_theme_constant_override("separation", 4)
	scroll.add_child(rows_box)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	v.add_child(footer)
	prev_button = Button.new()
	prev_button.text = "◀ TRANG TRƯỚC"
	prev_button.pressed.connect(func() -> void:
		if page > 0:
			page -= 1
			_refresh()
	)
	footer.add_child(prev_button)
	page_label = _label("", 13, Color("#d6e4f7"))
	page_label.custom_minimum_size.x = 270
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(page_label)
	next_button = Button.new()
	next_button.text = "TRANG SAU ▶"
	next_button.pressed.connect(func() -> void:
		if (page + 1) * PER_PAGE < filtered.size():
			page += 1
			_refresh()
	)
	footer.add_child(next_button)
	audio_label = _label("Âm thanh gốc: chọn một clip để nghe thử. Đây là 51 AudioClip WAV trích từ APK.", 12, Color("#a698ce"))
	audio_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(audio_label)
	audio_player = AudioStreamPlayer.new()
	audio_player.volume_db = -5.0
	add_child(audio_player)


func _clear() -> void:
	for child in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()


func _set_tab(tab_name: String) -> void:
	active_tab = tab_name
	page = 0
	if search_field != null:
		search_field.text = ""
	_apply_filter()


func _localized(term: String) -> String:
	if term == "":
		return ""
	return str(localization.get(term, ""))


func _item_name(asset: String) -> String:
	for r in data["items_full"]:
		if str(r["asset"]) == asset:
			var loc := _localized(str(r.get("title", "")))
			return loc if loc != "" else str(r.get("_display_fallback", asset))
	return asset


func _apply_filter() -> void:
	var q := search_field.text.strip_edges().to_lower() if search_field != null else ""
	filtered = []
	var source: Array = data.get({"items": "items_full", "units": "units_full", "craft": "crafting_original", "combine": "combine_recipes", "audio": "audio_manifest"}.get(active_tab, "items_full"), [])
	for record in source:
		if q == "":
			filtered.append(record)
			continue
		var hay := ""
		match active_tab:
			"items":
				hay = "%s %s %s %s %s" % [str(record.get("asset", "")), str(record.get("title", "")), _localized(str(record.get("title", ""))), str(record.get("_id", "")), str(record.get("desc", ""))]
			"units":
				hay = "%s %s %s" % [str(record.get("asset", "")), str(record.get("_id", "")), str(record.get("prefab", {}).get("name", "")) if record.get("prefab") != null else ""]
			"craft":
				hay = "%s %s" % [str(record.get("asset", "")), _ref_name(record.get("productAsset"))]
			"combine":
				hay = "%s %s %s %s" % [str(record.get("asset", "")), _ref_name(record.get("item1")), _ref_name(record.get("item2")), _ref_name(record.get("product"))]
			"audio":
				hay = "%s %s" % [str(record.get("name", "")), str(record.get("path_id", ""))]
		if hay.to_lower().contains(q):
			filtered.append(record)
	_refresh()


func _ref_name(ref: Variant) -> String:
	return str(ref.get("name", "?")) if ref != null and typeof(ref) == TYPE_DICTIONARY else "?"


func _refresh() -> void:
	_clear()
	if rows_box == null:
		return
	for key in tab_buttons:
		var b: Button = tab_buttons[key]
		b.add_theme_color_override("font_color", Color(TAB_COLORS.get(key, "#ffffff")) if key == active_tab else Color("#9bb1cd"))
		b.add_theme_stylebox_override("normal", _panel(Color("#1b304b") if key == active_tab else Color("#111e31"), Color(TAB_COLORS.get(key, "#456187")) if key == active_tab else Color("#344b69"), 6, 6.0))
	var pages := maxi(1, int(ceil(float(filtered.size()) / float(PER_PAGE))))
	page = clampi(page, 0, pages - 1)
	prev_button.disabled = page <= 0
	next_button.disabled = page >= pages - 1
	page_label.text = "TRANG %d / %d  •  %d bản ghi khớp" % [page + 1, pages, filtered.size()]
	status_label.text = "Bộ lọc: %d / %d  •  nguồn: data/ps2" % [filtered.size(), data.get({"items": "items_full", "units": "units_full", "craft": "crafting_original", "combine": "combine_recipes", "audio": "audio_manifest"}.get(active_tab, "items_full"), []).size()]
	var start := page * PER_PAGE
	for idx in range(start, mini(start + PER_PAGE, filtered.size())):
		var r: Dictionary = filtered[idx]
		match active_tab:
			"items": rows_box.add_child(_item_row(r))
			"units": rows_box.add_child(_unit_row(r))
			"craft": rows_box.add_child(_craft_row(r))
			"combine": rows_box.add_child(_combine_row(r))
			"audio": rows_box.add_child(_audio_row(r, idx))


func _row_panel(border: Color = Color("#2b4565")) -> Array:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel(Color("#111e31"), border, 6, 6.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	return [panel, h]


func _item_row(r: Dictionary) -> PanelContainer:
	var pair := _row_panel()
	var h: HBoxContainer = pair[1]
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(38, 38)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var res := str(r.get("_icon_res", ""))
	if res != "" and ResourceLoader.exists(res):
		icon.texture = load(res) as Texture2D
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var loc := _localized(str(r.get("title", "")))
	var shown := loc if loc != "" else str(r.get("_display_fallback", r["asset"]))
	var title := _label("%s  •  %s" % [str(r["asset"]), shown], 14, Color("#e9f3ff"))
	v.add_child(title)
	var stats: Array = []
	if float(r.get("_minDamage", 0)) > 0 or float(r.get("_maxDamage", 0)) > 0:
		stats.append("DMG %s–%s" % [str(r.get("_minDamage", 0)), str(r.get("_maxDamage", 0))])
	if float(r.get("toolDamage", 0)) > 0:
		stats.append("toolDamage %s" % str(r["toolDamage"]))
	if float(r.get("_weaponSpeed", 0)) > 0:
		stats.append("speed %.2f" % float(r["_weaponSpeed"]))
	if float(r.get("_weaponCrit", 0)) > 0:
		stats.append("crit %.2f" % float(r["_weaponCrit"]))
	for entry in [["_extraHP", "+HP"], ["_extraAtk", "+ATK"], ["_extraDef", "+DEF"], ["_extraMagicAtk", "+MAG"], ["_hp", "heal HP"], ["_energy", "energy"]]:
		if float(r.get(entry[0], 0)) != 0:
			stats.append("%s %s" % [entry[1], str(r[entry[0]])])
	if stats.is_empty():
		stats.append("không có chỉ số chiến đấu trực tiếp")
	var second := "type %s  •  ID %s  •  rarity %s  •  stack %s  •  mua %s / bán %s  •  %s" % [str(r.get("type", "?")), str(r.get("_id", "?")), str(r.get("rarity", "?")), str(r.get("_stackSize", "?")), str(r.get("_buyPrice", 0)), str(r.get("_sellPrice", 0)), " • ".join(stats)]
	var meta := _label(second, 12, Color("#9eb9d8"))
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(meta)
	var desc_loc := _localized(str(r.get("desc", "")))
	if desc_loc != "":
		var d := _label("Mô tả gốc (%s): %s" % [str(r.get("desc", "")), desc_loc], 11, Color("#7896b9"))
		v.add_child(d)
	return pair[0]


func _unit_row(r: Dictionary) -> PanelContainer:
	var pair := _row_panel(Color("#60443c"))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	pair[1].add_child(v)
	var tag := "BOSS" if bool(r.get("_boss", false)) else "THƯỜNG"
	v.add_child(_label("%s  •  %s  •  ID %s" % [str(r["asset"]), tag, str(r.get("_id", "?"))], 14, Color("#ffe1c9") if tag == "BOSS" else Color("#e9edf6")))
	var prefab := _ref_name(r.get("prefab"))
	var line1 := "HP %s  •  DMG %s  •  DEF %s  •  move %s  •  maxVel %s  •  attackSpeed %.2f  •  sight %.1f  •  recheck %.2f" % [str(r.get("_maxHp", 0)), str(r.get("_damage", 0)), str(r.get("_defense", 0)), str(r.get("_moveSpeed", 0)), str(r.get("_maxVelocity", 0)), float(r.get("_attackSpeed", 0)), float(r.get("_sightRange", 0)), float(r.get("_recheckTarget", 0))]
	v.add_child(_label(line1, 12, Color("#a9bedb")))
	var line2 := "level %s  •  rarity %.1f  •  loot %s–%s  •  air %s  •  jump %s  •  teleport %s  •  wallPasser %s  •  prefab %s  •  hit/death sound %s/%s" % [str(r.get("_level", "?")), float(r.get("_rarity", 0)), str(r.get("_minLoot", 0)), str(r.get("_maxLoot", 0)), str(r.get("_air", false)), str(r.get("_canJump", false)), str(r.get("_canTeleport", false)), str(r.get("_wallPasser", false)), prefab, str(r.get("hitSound", "?")), str(r.get("deathSound", "?")), ]
	v.add_child(_label(line2, 11, Color("#829ebf")))
	return pair[0]


func _craft_row(r: Dictionary) -> PanelContainer:
	var pair := _row_panel(Color("#2b5a50"))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	pair[1].add_child(v)
	v.add_child(_label("%s  →  %s ×%s   [%s]" % [str(r["asset"]), _ref_name(r.get("productAsset")), str(r.get("_productQty", 1)), _ref_name(r.get("productAsset"))], 14, Color("#e5fff3")))
	var ingredients: Array = []
	for ing in r.get("receipes", []):
		ingredients.append("%s ×%s" % [_ref_name(ing.get("itemAsset")), str(ing.get("_quantity", 0))])
	var line := "NVL: %s   •   duration %s  •  minVersion %.1f  •  productAsset %s  •  sfsId %s" % [" + ".join(ingredients) if not ingredients.is_empty() else "(không có)", str(r.get("_duration", 0)), float(r.get("_minVersion", 0)), _ref_name(r.get("productAsset")), str(r.get("sfsId", 0))]
	var l := _label(line, 12, Color("#a7d6cb"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return pair[0]


func _combine_row(r: Dictionary) -> PanelContainer:
	var pair := _row_panel(Color("#66552f"))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	pair[1].add_child(v)
	v.add_child(_label("%s  •  tier %s" % [str(r["asset"]), str(r.get("tier", "?"))], 14, Color("#fff0c4")))
	var recipe := "%s + %s" % [_ref_name(r.get("item1")), _ref_name(r.get("item2"))]
	if r.get("item3") != null:
		recipe += " + %s" % _ref_name(r.get("item3"))
	recipe += "  →  %s ×%s" % [_ref_name(r.get("product")), str(r.get("_quantity", 1))]
	var l := _label("%s   •   _success %s  •  requireBook %s  •  sound success/fail %s/%s" % [recipe, str(r.get("_success", "?")), _ref_name(r.get("requireBook")), str(r.get("successSound", "?")), str(r.get("failSound", "?"))], 12, Color("#e3d29e"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return pair[0]


func _audio_row(r: Dictionary, idx: int) -> PanelContainer:
	var pair := _row_panel(Color("#493e69"))
	var title := _label("%s   •   AudioClip pathID %s" % [str(r["name"]), str(r["path_id"])], 14, Color("#eee8ff"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pair[1].add_child(title)
	pair[1].add_child(_label("%.1f KiB" % (float(r["bytes"]) / 1024.0), 12, Color("#a89cc8")))
	var play := Button.new()
	play.text = "▶ NGHE THỬ"
	play.custom_minimum_size = Vector2(126, 30)
	play.pressed.connect(_play_audio.bind(idx))
	pair[1].add_child(play)
	return pair[0]


func _play_audio(idx: int) -> void:
	if idx < 0 or idx >= filtered.size():
		return
	var r: Dictionary = filtered[idx]
	var stream := load(str(r["res"])) as AudioStream
	if stream == null:
		audio_label.text = "Không nạp được: " + str(r["file"])
		return
	audio_player.stop()
	audio_player.stream = stream
	audio_player.play()
	audio_label.text = "Đang phát %s  •  %.2fs" % [str(r["name"]), stream.get_length()]


func stop_audio() -> void:
	if audio_player != null:
		audio_player.stop()


func on_open() -> void:
	page = 0
	if search_field != null:
		search_field.text = ""
	_apply_filter()


func visible_count() -> int:
	return filtered.size()


func total_pages() -> int:
	return maxi(1, int(ceil(float(filtered.size()) / float(PER_PAGE))))
