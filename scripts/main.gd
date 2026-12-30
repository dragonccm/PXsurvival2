extends Node
## Pixel Survival: Godot Remake — vertical slice / solo edition.
## Everything shown to the player is built in code from JSON tables plus the
## original pixel sprites extracted for this project. One root script keeps the
## state machine explicit and makes the game easy to drive from headless tests.

const PlayerScript = preload("res://scripts/player.gd")
const BackdropScript = preload("res://scripts/backdrop.gd")
const ResourceScript = preload("res://scripts/resource_node.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const PetScript = preload("res://scripts/pet_companion.gd")
const AudioDirectorScript = preload("res://scripts/original_audio_director.gd")
const OriginalArchiveScript = preload("res://scripts/original_archive.gd")

const ORIGINAL_SCALE := 3.2
const ORIGINAL_TILE_PX := 16.0
const SAVE_PATH := "user://pixel_survival_godot_save.json"
## CharacterRaceAsset 0_ManInSuit: startingWeapon 83_Plunger, WoodAxe + WoodPick.
const START_INVENTORY := {"83_Plunger": 1, "WoodAxe": 1, "WoodPick": 1}
## v0.14 solo QoL kit; START_INVENTORY stays the raw native race loadout.
const SOLO_STARTER_REMEDIES := {"50_Antidot": 1, "51_FatiguePotion": 1}
## v0.15 solo QoL samples of original blue/dual restoratives; not a native loadout.
const SOLO_STARTER_CONSUMABLES := {"21_ManaPotion": 1, "69_RejPotion": 1}
const STATUS_POISON := 1
const STATUS_FATIGUE := 2
const STATUS_MANA_BREAK := 3
const PRESET_ORDER := ["normal", "easy", "relaxed"]
const HEAL_ORDER := ["304_Apple", "16_Potion", "18_PotionBig"]
## Q/R selection policy is remake QoL; amounts always come from the raw catalog.
const HEAL_USE_ORDER := ["304_Apple", "16_Potion", "17_PotionMed", "18_PotionBig", "69_RejPotion", "70_RejPotionMed", "71_RejPotionBig", "515_HalloCandy 2", "383_EvilApple", "415_MoonCake", "658_EasterEgg", "658_EasterEgg2", "658_EasterEgg3", "658_EasterEgg4", "514_HalloCandy 1"]
const MANA_USE_ORDER := ["21_ManaPotion", "22_ManaPotionMed", "23_ManaPotionBig", "513_HalloCandy", "69_RejPotion", "70_RejPotionMed", "71_RejPotionBig", "514_HalloCandy 1", "304_Apple", "658_EasterEgg", "658_EasterEgg2", "658_EasterEgg3", "658_EasterEgg4", "383_EvilApple", "415_MoonCake"]
const EQUIP_KINDS := ["weapon", "tool_axe", "tool_pick", "armor"]
const LEGACY_ID_MAP := {"wood": "Wood", "rock": "Rock", "copper": "Copper", "iron": "Iron", "gold": "Gold", "coal": "130_Coal", "flower": "19_BlueFlower", "leather": "39_Leather", "gem": "122_Gem"}

# ---------- Data and persistent state ----------
var items_data: Dictionary = {}
var recipes_data: Array = []
var egg_hatches_data: Dictionary = {}
var pets_data: Dictionary = {}
var enemies_data: Dictionary = {}
var zones_data: Array = []
var presets_data: Dictionary = {}
var terrain_data: Dictionary = {}

var preset_id := "easy"
var inventory: Dictionary = {}
var coins := 0
var xp := 0
var level := 1
var kills := 0
var total_kills := 0
var cleared: Dictionary = {}
var saved_zone_id := "grasslands"
var saved_hp := -1
var _loaded_from_save := false
## Original timed crafting queue (ReceipesAsset._duration seconds).
var craft_queue: Array = []
var _next_craft_uid := 1
var _test_epoch := -1.0
var _craft_queue_ui_second := -1
var _craft_rng := RandomNumberGenerator.new()
## v0.8: selected original pet item; companion is a world actor, saved by ID.
var active_pet_id := ""
var companion: Node2D = null
## v0.10: original WAV playback; preference saved with the solo profile.
var _audio: Node = null
var audio_muted := false
## v0.11: resource layer driven by raw race/armor/mpUse inputs + documented bridge.
const DASH_STAMINA_COST := 5
var resources_data: Dictionary = {}
var accessories_data: Dictionary = {}
## v0.13: original CLICBINMACM ring codes, decoded names, and explicit solo bridge.
var ring_passives_data: Dictionary = {}
var worn_ring_properties: Array = []
var worn_ring_passive_names: Array = []
var worn_ring_hp_regen := 0
var worn_ring_mp_regen := 0
var worn_ring_poison_immune := false
var worn_ring_fatigue_immune := false
## v0.14: JFKMPOPGILI identities/remedies are original; tick rules are a solo bridge.
var statuses_data: Dictionary = {}
var status_timers: Dictionary = {}
var _status_effect_elapsed: Dictionary = {}
## v0.15: all19 original raw _hp/_energy foods; energy→MP is an explicit bridge.
var consumables_data: Dictionary = {}
## v0.16: raw weapon extraMagicAtk and worn gear magic bonuses; native get_WeaponDmgM operands.
var magic_weapons_data: Dictionary = {}
## v0.17: raw weapon→ammo/ammoLookup links; only22 explicit gun/bow/cannon families fly here.
var projectiles_data: Dictionary = {}
# v0.18: nine offensive staff/wand families join real flight; Healing/IronFist stay legacy.
var staff_projectiles_data: Dictionary = {}
var weapon_knockback_data: Dictionary = {}
var healing_staffs_data: Dictionary = {}
var weapon_crit_data: Dictionary = {}
const PROJECTILE_SPEED_SCALE := 600.0
var max_mp := 20
var mp := 20
var max_stamina := 40
var stamina := 40
var saved_mp := -1
var saved_stamina := -1
var _resource_regen_elapsed := 0.0
var last_attack_mp_spent := 0
var last_dash_stamina_spent := 0
## v0.12: raw _extraAtk summed over worn body/ring/hat/shield, added to each
## real swing as well as the HUD attack number so both stay consistent.
var worn_attack_bonus := 0
## v0.12-style gear sum for the alternate native magic weapon formula. This is
## only the worn raw _extraMagicAtk portion, not all five native stat entries.
var worn_magic_attack_bonus := 0

# Derived player stats and current equipment.
var max_hp := 120
var hp := 120
var player_damage := 16
var player_magic_damage := 0
var player_projectile_damage := 0
var damage_channel := "physical"
var last_attack_damage_channel := "physical"
var player_defense := 0
var equipped: Dictionary = {}

# ---------- Scene graph ----------
var backdrop: CanvasLayer
var actors: Node2D
var player: Node2D
var ground_y := 0.0
var world_width := 3400.0
var world_height := 3072.0
var tile_size := 51.2
var terrain_sprite: Sprite2D
var terrain_grid: Dictionary = {}
var current_map_name := ""
var spawn_point := Vector2.ZERO
var _walkable_floors: Array[Vector2i] = []
var _used_resource_floors: Dictionary = {}
var current_zone_index := 0
var zone: Dictionary = {}
var in_game := false
var current_overlay := ""
var physics_elapsed := 0.0

var enemies: Array = []
var resources: Array = []
var pickups: Array = []
## Ephemeral v0.17 shots: not inventory, not saved and cleared with the zone.
var player_projectiles: Array = []
var _next_projectile_uid := 1
var projectiles_fired := 0
var projectiles_hit := 0
var projectiles_expired := 0
var last_attack_ammo_spent := 0
var last_attack_spawned_projectile := false
var last_attack_dry_fire := false
var last_projectile_resolution := ""
var last_projectile_hit_damage := 0
var last_projectile_hit_enemy_id := 0
var last_projectile_weapon_id := ""
var last_projectile_ammo_id := ""
var last_projectile_channel := ""
## v0.19: raw ammo ItemAsset.knockbackMultiplier drives impact impulse via a documented bridge.
var last_projectile_hit_knockback_multiplier := 0.0
var last_projectile_hit_knockback_impulse := 0.0
## v0.20: immediate weapon swings pass their raw ItemAsset+0x318 multiplier.
var last_swing_knockback_multiplier := 0.0
var last_swing_knockback_impulse_total := 0.0
var last_swing_knockback_targets := 0
## v0.21: Healing Staff castMagic branch; potency is an explicit provisional bridge.
var healing_cast_count := 0
var healing_restored_total := 0
var last_healing_cast_id := ""
var last_healing_cast_tier := 0
var last_healing_cast_potency := 0
var last_healing_cast_restored := 0
var last_healing_cast_success := false
var last_heal_feedback := ""
## v0.24: raw critical-capable field; chance/multiplier native remain unresolved.
var last_attack_raw_weapon_crit := 0.0
## v0.26 provisional crit bridge: raw1 means1% per point, x2 damage, immediate only.
## Chance and multiplier are remake hypotheses, not recovered native constants.
var crit_bridge_chance_percent_per_raw := 1.0
var crit_bridge_multiplier := 2.0
var last_attack_critical := false
var last_attack_crit_chance_percent := 0.0
var critical_hits := 0
var last_critical_feedback := ""
## v0.28: dedicated RNG allows reproducible statistical checks without touching world loot rolls.
var crit_bridge_rng := RandomNumberGenerator.new()
var boss_enemy: Node2D = null

var zone_time := 0.0
var session_kills := 0
var _spawn_timer := 1.0
var boss_spawned := false
var wave_index := 0
var day := 1
var day_timer := 10.0
var survival_completed := false
var _survival_milestones: Dictionary = {}

# ---------- UI ----------
var hud_root: Control
var region_label: Label
var objective_label: Label
var level_label: Label
var hp_bar: ProgressBar
var hp_label: Label
var mp_bar: ProgressBar
var mp_label: Label
var stamina_bar: ProgressBar
var stamina_label: Label
var stats_label: Label
var coin_label: Label
var gem_label: Label
var preset_button: Button
var boss_bar: ProgressBar
var boss_title_label: Label
var hot_labels: Dictionary = {}
var toasts_box: VBoxContainer
var btn_craft: Button
var btn_map: Button
var overlay_layer: CanvasLayer
var start_overlay: Control
var start_preset_buttons: Dictionary = {}
var start_preset_desc: Label
var start_status_label: Label
var craft_overlay: Control
var inv_box: VBoxContainer
var recipe_box: VBoxContainer
var equip_label: Label
var craft_feedback_label: Label
var craft_queue_box: VBoxContainer
var map_overlay: Control
var map_rows_box: VBoxContainer
var result_overlay: Control
var result_title: Label
var result_subtitle: Label
var result_rewards: Label
var original_archive: Control
var btn_archive: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_craft_rng.randomize()
	crit_bridge_rng.randomize()
	_load_data()
	backdrop = BackdropScript.new()
	backdrop.name = "BiomeBackdrop"
	add_child(backdrop)
	terrain_sprite = Sprite2D.new()
	terrain_sprite.name = "OriginalUnityTilemaps"
	terrain_sprite.centered = false
	terrain_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	terrain_sprite.scale = Vector2(ORIGINAL_SCALE, ORIGINAL_SCALE)
	terrain_sprite.z_index = -5
	add_child(terrain_sprite)
	actors = Node2D.new()
	actors.name = "Actors"
	actors.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(actors)
	player = PlayerScript.new()
	player.name = "Knight"
	player.main = self
	add_child(player)
	_load_state()
	_audio = AudioDirectorScript.new()
	_audio.name = "OriginalAudioDirector"
	add_child(_audio)
	_audio.set_muted(audio_muted)
	_audio.play_music("menu")
	_build_ui()
	_recalc_stats(false)
	if saved_hp > 0:
		hp = clampi(saved_hp, 1, max_hp)
	else:
		hp = max_hp
	mp = clampi(saved_mp, 0, max_mp) if saved_mp >= 0 else max_mp
	stamina = clampi(saved_stamina, 0, max_stamina) if saved_stamina >= 0 else max_stamina
	_update_resource_ui()
	var start_idx := _find_zone(saved_zone_id)
	if start_idx < 0:
		start_idx = _find_zone("grasslands")
	enter_zone(start_idx, false)
	_refresh_preset_ui()
	_set_overlay("start")
	_refresh_start_overlay()


func _exit_tree() -> void:
	if not items_data.is_empty() and in_game:
		save_state()


func _load_data() -> void:
	items_data = GameData.items()
	recipes_data = GameData.recipes()
	egg_hatches_data = GameData.egg_hatches()
	pets_data = GameData.pets()
	resources_data = GameData.resources()
	accessories_data = GameData.accessories()
	ring_passives_data = GameData.ring_passives()
	statuses_data = GameData.statuses()
	consumables_data = GameData.consumables().get("items", {})
	magic_weapons_data = GameData.magic_weapons()
	projectiles_data = GameData.projectiles()
	staff_projectiles_data = GameData.staff_projectiles()
	weapon_knockback_data = GameData.weapon_knockback()
	healing_staffs_data = GameData.healing_staffs()
	weapon_crit_data = GameData.weapon_crit()
	enemies_data = GameData.enemies()
	zones_data = GameData.zones()
	presets_data = GameData.presets()
	terrain_data = GameData.terrain()


func _default_inventory() -> Dictionary:
	var d := {}
	for k in START_INVENTORY:
		d[k] = int(START_INVENTORY[k])
	for k in SOLO_STARTER_REMEDIES:
		d[k] = int(SOLO_STARTER_REMEDIES[k])
	for k in SOLO_STARTER_CONSUMABLES:
		d[k] = int(SOLO_STARTER_CONSUMABLES[k])
	return d


func _load_state() -> void:
	inventory = _default_inventory()
	preset_id = "easy"
	coins = 0
	xp = 0
	level = 1
	kills = 0
	total_kills = 0
	cleared = {}
	saved_zone_id = "grasslands"
	saved_hp = -1
	saved_mp = -1
	saved_stamina = -1
	_resource_regen_elapsed = 0.0
	status_timers = {}
	_status_effect_elapsed = {}
	craft_queue = []
	_next_craft_uid = 1
	active_pet_id = ""
	audio_muted = false
	_loaded_from_save = false
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	var loaded_inv = d.get("inventory", {})
	if typeof(loaded_inv) == TYPE_DICTIONARY:
		var clean_inv := {}
		for k in loaded_inv:
			var n := int(loaded_inv[k])
			var original_id := str(LEGACY_ID_MAP.get(str(k), str(k)))
			if items_data.has(original_id) and n > 0:
				clean_inv[original_id] = int(clean_inv.get(original_id, 0)) + n
		inventory = clean_inv
	var pid := str(d.get("preset", "easy"))
	if presets_data.has(pid):
		preset_id = pid
	coins = maxi(0, int(d.get("coins", 0)))
	xp = maxi(0, int(d.get("xp", 0)))
	level = maxi(1, int(d.get("level", 1)))
	kills = maxi(0, int(d.get("kills", 0)))
	total_kills = maxi(0, int(d.get("total_kills", kills)))
	saved_zone_id = str(d.get("zone", "grasslands"))
	saved_hp = int(d.get("hp", -1))
	saved_mp = int(d.get("mp", -1))
	saved_stamina = int(d.get("stamina", -1))
	var c = d.get("cleared", {})
	if typeof(c) == TYPE_DICTIONARY:
		cleared = c.duplicate(true)
	var loaded_queue = d.get("craft_queue", [])
	if typeof(loaded_queue) == TYPE_ARRAY:
		for entry in loaded_queue:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var rid := str(entry.get("recipe_id", ""))
			var recipe := _recipe_by_id(rid)
			if recipe.is_empty() or float(recipe.get("duration", 0.0)) <= 0.0 or not items_data.has(str(recipe["result"])):
				continue
			var uid := maxi(1, int(entry.get("uid", _next_craft_uid)))
			var started := float(entry.get("started_at", 0.0))
			var ready := float(entry.get("ready_at", started + float(recipe["duration"])))
			craft_queue.append({"uid": uid, "recipe_id": rid, "started_at": started, "ready_at": ready})
			_next_craft_uid = maxi(_next_craft_uid, uid + 1)
	active_pet_id = str(d.get("active_pet", ""))
	if not pets_data.has(active_pet_id) or _count_item(active_pet_id) <= 0:
		active_pet_id = ""
	audio_muted = bool(d.get("audio_muted", false))
	var loaded_statuses = d.get("status_timers", {})
	if typeof(loaded_statuses) == TYPE_DICTIONARY:
		for status_name in ["Poison", "Fatigue", "ManaBreak"]:
			var remaining := float(loaded_statuses.get(status_name, 0.0))
			if remaining > 0.0 and is_finite(remaining):
				status_timers[status_name] = minf(remaining, 3600.0)
	_loaded_from_save = true


func save_state() -> void:
	if not in_game or items_data.is_empty():
		return
	var payload := {
		"version": 3,
		"preset": preset_id,
		"inventory": inventory,
		"coins": coins,
		"xp": xp,
		"level": level,
		"kills": kills,
		"total_kills": total_kills,
		"cleared": cleared,
		"zone": saved_zone_id,
		"hp": hp,
		"mp": mp,
		"stamina": stamina,
		"craft_queue": craft_queue,
		"active_pet": active_pet_id,
		"audio_muted": audio_muted,
		"status_timers": status_timers.duplicate(true),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))


func _one_time_reset_for_tests() -> void:
	# Only the smoke test calls this; it never runs in normal gameplay.
	inventory = _default_inventory()
	preset_id = "easy"
	coins = 0
	xp = 0
	level = 1
	kills = 0
	total_kills = 0
	cleared = {}
	saved_zone_id = "grasslands"
	saved_hp = -1
	saved_mp = -1
	saved_stamina = -1
	_resource_regen_elapsed = 0.0
	status_timers = {}
	_status_effect_elapsed = {}
	craft_queue = []
	_next_craft_uid = 1
	active_pet_id = ""
	_craft_queue_ui_second = -1
	_recalc_stats(true)
	enter_zone(_find_zone("grasslands"), false)
	_refresh_preset_ui()


# ====================================================================
#  RULES / STATE
# ====================================================================

func _preset() -> Dictionary:
	return presets_data[preset_id]


func can_control() -> bool:
	return in_game and current_overlay == "" and hp > 0


func _find_zone(id: String) -> int:
	for i in range(zones_data.size()):
		if str(zones_data[i]["id"]) == id:
			return i
	return -1


func _zone_display_name(index: int) -> String:
	# Several source records share a display name (e.g. three Grasslands
	# variants at different tiers). A roman suffix keeps them distinguishable.
	if index < 0 or index >= zones_data.size():
		return ""
	var base := str(zones_data[index]["name_vi"])
	var seen := 0
	var total := 0
	for i in range(zones_data.size()):
		if str(zones_data[i]["name_vi"]) == base:
			total += 1
			if i <= index:
				seen += 1
	if total <= 1:
		return base
	var numerals := ["I", "II", "III", "IV", "V"]
	return "%s %s" % [base, numerals[clampi(seen - 1, 0, numerals.size() - 1)]]


func _zone_index_by_source(source_id: int) -> int:
	for i in range(zones_data.size()):
		if int(zones_data[i]["source_zone_id"]) == source_id:
			return i
	return -1


func _item_slot(id: String) -> String:
	## v0.12: Rings/Hats/Shields stay `material` in the canonical v0.4 item table;
	## this companion catalog assigns one active worn slot without rewriting it.
	if accessories_data.has(id):
		return str(accessories_data[id].get("slot", ""))
	if items_data.has(id):
		return str(items_data[id].get("slot", ""))
	return ""


func _is_equipment_id(id: String) -> bool:
	return _item_slot(id) != ""


func _best_equipped(slot: String) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1.0
	for id in inventory:
		if int(inventory[id]) <= 0 or not items_data.has(id):
			continue
		if _item_slot(str(id)) != slot:
			continue
		var accessory := accessories_data.has(str(id))
		var it: Dictionary = accessories_data[str(id)] if accessory else items_data[id]
		var score := float(it.get("tier", 0)) * 1000.0
		if slot == "weapon":
			# v0.16 QoL bridge: magic-only weapons have raw physical minimum 0.
			# Compare their positive modeled magic attack with physical minimum.
			# v0.17: real physical shots deal raw ammo damage; expose that in selection.
			var modeled_shot: Dictionary = (projectiles_data.get("modeled", {}) as Dictionary).get(str(id), {})
			if modeled_shot.is_empty():
				modeled_shot = (staff_projectiles_data.get("modeled", {}) as Dictionary).get(str(id), {})
			var shot_power := 0.0
			if not modeled_shot.is_empty() and str(modeled_shot.get("channel", "")) == "physical":
				shot_power = float(modeled_shot.get("bridge_physical_damage_normal", 0))
			score += maxf(maxf(float(it.get("damage", 0)), maxf(0.0, float(it.get("extra_magic_atk", 0)))), shot_power)
		elif slot == "armor":
			## v0.4: compare original survivability bonuses instead of curated tier.
			score += float(it.get("extra_hp", 0)) + float(it.get("defense", 0))
		elif slot in ["ring", "hat", "shield"]:
			## v0.12 QoL heuristic: prefer the larger sum of actually modeled raw
			## HP/MP/ST/ATK/DEF bonuses; rarity only breaks equal-shaped ties.
			score = float(it.get("modeled_bonus_sum", 0)) * 1000000.0 + float(it.get("original_rarity", 0))
		if score > best_score:
			best_score = score
			best = it.duplicate()
			best["_id"] = id
	return best


func _recalc_stats(full_heal: bool = false) -> void:
	var old_max := max_hp
	var old_max_mp := max_mp
	var old_max_stamina := max_stamina
	equipped = {
		"weapon": _best_equipped("weapon"),
		"axe": _best_equipped("axe"),
		"pick": _best_equipped("pick"),
		"armor": _best_equipped("armor"),
		"ring": _best_equipped("ring"),
		"hat": _best_equipped("hat"),
		"shield": _best_equipped("shield"),
	}
	# v0.13: resolve the worn ring's original CLICBINMACM codes. These flags are
	# derived state; they are never stored independently of the inventory.
	worn_ring_properties.clear()
	worn_ring_passive_names.clear()
	worn_ring_hp_regen = 0
	worn_ring_mp_regen = 0
	worn_ring_poison_immune = false
	worn_ring_fatigue_immune = false
	var worn_ring_id := str(equipped["ring"].get("_id", ""))
	var ring_passive_row: Dictionary = (ring_passives_data.get("rings", {}) as Dictionary).get(worn_ring_id, {})
	for raw_code in ring_passive_row.get("raw_codes", []):
		worn_ring_properties.append(int(raw_code))
	for raw_name in ring_passive_row.get("property_names", []):
		worn_ring_passive_names.append(str(raw_name))
	worn_ring_hp_regen = int(ring_passive_row.get("modeled_hp_regen_per_pulse", 0))
	worn_ring_mp_regen = int(ring_passive_row.get("modeled_mp_regen_per_pulse", 0))
	var ring_native_flags: Dictionary = ring_passive_row.get("native_flags", {})
	worn_ring_poison_immune = bool(ring_native_flags.get("poison_immune", false))
	worn_ring_fatigue_immune = bool(ring_native_flags.get("fatigue_immune", false))
	# v0.12: sum raw bonuses from every worn gear slot. Accessories come from
	# the original Ring/Hat/Shield catalogs; their combat-model rules are an
	# explicit remake layer, not a decoded native ApplyStats routine.
	var worn_hp := 0
	var worn_mp := 0
	var worn_stamina := 0
	var worn_atk := 0
	var worn_magic := 0
	var worn_def := 0
	for worn_slot in ["armor", "ring", "hat", "shield"]:
		var worn_item: Dictionary = equipped[worn_slot]
		worn_hp += int(worn_item.get("extra_hp", 0))
		worn_mp += int(worn_item.get("extra_mp", 0))
		worn_stamina += int(worn_item.get("extra_stam", 0))
		worn_atk += int(worn_item.get("extra_atk", 0))
		# v0.16: accessory catalog rows kept the raw field under an "_unmodeled"
		# alias. Read the canonical runtime ItemAsset field for every worn slot.
		var worn_id := str(worn_item.get("_id", ""))
		var worn_canonical: Dictionary = items_data.get(worn_id, worn_item)
		worn_magic += int(worn_canonical.get("extra_magic_atk", 0))
		worn_def += int(worn_item.get("extra_def", 0))
	worn_attack_bonus = worn_atk
	worn_magic_attack_bonus = worn_magic
	var p: Dictionary = _preset()
	max_hp = int(round((120.0 + float(worn_hp) + float(level - 1) * 12.0) * float(p["player_hp"])))
	max_hp = maxi(1, max_hp)
	# v0.11/v0.12 bridge: original race _bMP/_bS at x10, worn raw _extraMP/_extraStam
	# additive, then the same solo preset scalar. Native final caps remain open.
	var bridge: Dictionary = resources_data.get("bridge", {})
	var race_id := str(bridge.get("race_id", "0_ManInSuit"))
	var race_row: Dictionary = resources_data.get("races", {}).get(race_id, {})
	var mp_scale := float(bridge.get("mp_per_race_point", 10.0))
	var stamina_scale := float(bridge.get("stamina_per_race_point", 10.0))
	var preset_scale := float(p["player_hp"])
	max_mp = maxi(1, int(round((float(race_row.get("base_mp_raw", 2)) * mp_scale + float(worn_mp)) * preset_scale)))
	max_stamina = maxi(1, int(round((float(race_row.get("base_stamina_raw", 4)) * stamina_scale + float(worn_stamina)) * preset_scale)))
	var weapon: Dictionary = equipped["weapon"]
	var base_damage := float(weapon.get("damage", 6)) + float(level - 1) * 2.0 + float(worn_atk)
	player_damage = int(round(base_damage * float(p["player_damage"])))
	player_magic_damage = 0
	player_projectile_damage = 0
	damage_channel = "physical"
	if _is_offensive_magic_weapon(weapon):
		damage_channel = "magic"
		player_magic_damage = _magic_weapon_damage(weapon)
	elif _is_projectile_weapon(weapon):
		player_projectile_damage = _projectile_physical_damage(_projectile_profile(weapon))
	player_defense = worn_def + int((level - 1) / 2)
	if full_heal or old_max <= 0:
		hp = max_hp
	elif max_hp > old_max:
		hp += max_hp - old_max
	hp = clampi(hp, 1, max_hp)
	if full_heal or old_max_mp <= 0:
		mp = max_mp
	elif max_mp > old_max_mp:
		mp += max_mp - old_max_mp
	mp = clampi(mp, 0, max_mp)
	if full_heal or old_max_stamina <= 0:
		stamina = max_stamina
	elif max_stamina > old_max_stamina:
		stamina += max_stamina - old_max_stamina
	stamina = clampi(stamina, 0, max_stamina)
	var weapon_icon := str(weapon.get("icon", "res://assets/original/Tools-Sword01.png"))
	if player != null and player.has_method("update_weapon_icon"):
		player.update_weapon_icon(weapon_icon)
	if hp_bar != null:
		_update_hp_ui()
	if mp_bar != null:
		_update_resource_ui()


func xp_to_next() -> int:
	return 60 + (level - 1) * 45


func _add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var leveled := false
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		leveled = true
	if leveled:
		_recalc_stats(false)
		hp = mini(max_hp, hp + int(round(float(max_hp) * 0.35)))
		if _audio != null:
			_audio.play_sfx("level_up")
		_toast("LÊN CẤP %d! Chỉ số tăng, hồi 35%% HP." % level, "#ffe17d")
	_update_hud()


func _set_preset(id: String, announce: bool = true) -> void:
	if not presets_data.has(id):
		return
	preset_id = id
	_recalc_stats(true)
	_refresh_preset_ui()
	_update_hud()
	if in_game:
		save_state()
	if announce:
		var p: Dictionary = _preset()
		_toast("Độ khó: %s • %s" % [str(p["name"]), str(p["tag"])], str(p["color"]))


func _cycle_preset() -> void:
	var idx := PRESET_ORDER.find(preset_id)
	var next_id: String = PRESET_ORDER[(idx + 1) % PRESET_ORDER.size()]
	_set_preset(next_id, in_game and current_overlay != "start")
	if current_overlay == "start":
		_refresh_start_overlay()


func _count_item(id: String) -> int:
	return int(inventory.get(id, 0))


func _add_item(id: String, amount: int) -> void:
	if amount <= 0 or not items_data.has(id):
		return
	inventory[id] = _count_item(id) + amount


func _equipment_owned(id: String) -> bool:
	return _count_item(id) > 0 and _is_equipment_id(id)


func _adjusted_cost(recipe: Dictionary) -> Dictionary:
	var factor := float(_preset().get("craft_cost", 1.0))
	var out := {}
	for id in recipe["cost"]:
		var raw := float(int(recipe["cost"][id])) * factor
		out[str(id)] = maxi(1, int(ceil(raw - 0.00001)))
	return out


func _can_craft(recipe: Dictionary) -> bool:
	if _equipment_owned(str(recipe["result"])):
		return false
	var cost := _adjusted_cost(recipe)
	for id in cost:
		if _count_item(str(id)) < int(cost[id]):
			return false
	return true


func _recipe_by_id(recipe_id: String) -> Dictionary:
	for r in recipes_data:
		if str(r["id"]) == recipe_id:
			return r
	return {}


## Wall-clock epoch lets hatching continue while overlays pause the world and
## while the game is closed. Tests can pin it through _test_epoch.
func _now_epoch() -> float:
	return _test_epoch if _test_epoch >= 0.0 else Time.get_unix_time_from_system()


func _hatch_reward_id(recipe_id: String, rng: RandomNumberGenerator = null) -> String:
	var recipe := _recipe_by_id(recipe_id)
	if recipe.is_empty():
		return ""
	var fallback := str(recipe["result"])
	if not egg_hatches_data.has(recipe_id):
		return fallback
	var hatch: Dictionary = egg_hatches_data[recipe_id]
	var drops: Array = hatch.get("drops", [])
	if drops.is_empty():
		return fallback
	if drops.size() == 1:
		return str(drops[0]["item_id"])
	# Every original multi-drop hatch list has sameChance=true. Each entry is
	# one distinct ItemAsset ID (duplicate display titles remain distinct pets).
	var chooser := rng if rng != null else _craft_rng
	var index := chooser.randi_range(0, drops.size() - 1)
	return str(drops[index]["item_id"])


func _poll_craft_queue(now: float = NAN) -> int:
	if craft_queue.is_empty():
		return 0
	if is_nan(now):
		now = _now_epoch()
	var remaining: Array = []
	var finished_names: Array = []
	var finished := 0
	for job in craft_queue:
		if float(job.get("ready_at", INF)) > now:
			remaining.append(job)
			continue
		var recipe := _recipe_by_id(str(job.get("recipe_id", "")))
		if recipe.is_empty():
			continue
		var rid := str(job.get("recipe_id", ""))
		var reward_id := _hatch_reward_id(rid)
		var qty := 1 if egg_hatches_data.has(rid) else int(recipe.get("qty", 1))
		_add_item(reward_id, qty)
		finished_names.append("%s ×%d" % [str(items_data[reward_id]["name"]), qty])
		finished += 1
		if _is_equipment_id(reward_id):
			_recalc_stats(true)
	craft_queue = remaining
	if finished > 0:
		var msg := "Hoàn tất ấp trứng: " + ", ".join(finished_names)
		if craft_feedback_label != null:
			craft_feedback_label.text = msg
			craft_feedback_label.add_theme_color_override("font_color", Color("#8ff0a4"))
		if in_game:
			if _audio != null:
				_audio.play_sfx("craft_done")
			_toast(msg, "#8ff0a4")
			_refresh_craft_ui()
			_update_hud()
			save_state()
	return finished


func _craft(recipe_id: String) -> void:
	var recipe := _recipe_by_id(recipe_id)
	if recipe.is_empty() or not _can_craft(recipe):
		return
	var cost := _adjusted_cost(recipe)
	for id in cost:
		inventory[str(id)] = _count_item(str(id)) - int(cost[id])
		if int(inventory[str(id)]) <= 0:
			inventory.erase(str(id))
	var result_id := str(recipe["result"])
	var result_item: Dictionary = items_data[result_id]
	var qty := int(recipe.get("qty", 1))
	var duration := float(recipe.get("duration", 0.0))
	var msg := ""
	if duration > 0.0:
		var now := _now_epoch()
		craft_queue.append({"uid": _next_craft_uid, "recipe_id": recipe_id, "started_at": now, "ready_at": now + duration})
		_next_craft_uid += 1
		msg = "Đã xếp hàng: %s ×%d • %d giây" % [str(result_item["name"]), qty, int(duration)]
	else:
		_add_item(result_id, qty)
		if _is_equipment_id(result_id):
			_recalc_stats(true)
		msg = "Đã chế tạo: %s ×%d" % [str(result_item["name"]), qty]
	craft_feedback_label.text = msg
	craft_feedback_label.add_theme_color_override("font_color", Color("#8ff0a4"))
	if _audio != null:
		_audio.play_sfx("craft_done" if duration <= 0.0 else "craft_start")
	_toast(msg, "#8ff0a4")
	_refresh_craft_ui()
	_update_hud()
	save_state()


func use_original_consumable(item_id: String) -> bool:
	## v0.15: restore raw _hp to HP and raw _energy to the MP bridge, clamp,
	## and consume one only when at least one useful component applies.
	var row: Dictionary = consumables_data.get(item_id, {})
	if row.is_empty() or not bool(row.get("modeled_restore", false)):
		return false
	var item_name := str(row["name"])
	if _count_item(item_id) <= 0:
		_toast("Không còn %s." % item_name, "#ffb09c")
		return false
	var raw_hp := int(row["heal_hp_raw"])
	var raw_energy := int(row["energy_raw"])
	var gain_hp := mini(raw_hp, maxi(0, max_hp - hp))
	var gain_mp := mini(raw_energy, maxi(0, max_mp - mp))
	if gain_hp <= 0 and gain_mp <= 0:
		_toast("HP và MP đã đầy.", "#a7d8ff")
		return false
	inventory[item_id] = _count_item(item_id) - 1
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	var actual_hp := 0
	var actual_mp := 0
	if gain_hp > 0:
		hp += gain_hp
		actual_hp = gain_hp
		_update_hp_ui()
	if gain_mp > 0:
		actual_mp = restore_mp(raw_energy)
	if _audio != null:
		_audio.play_sfx("potion")
	var gains: Array = []
	if actual_hp > 0:
		gains.append("+%d HP" % actual_hp)
	if actual_mp > 0:
		gains.append("+%d MP" % actual_mp)
	_toast("%s • %s" % [" • ".join(gains), item_name], "#8ff0a4")
	_update_hud()
	save_state()
	return true


func _quickslot_heal() -> bool:
	if hp >= max_hp:
		_toast("HP đã đầy.", "#a7d8ff")
		return false
	var missing := max_hp - hp
	var chosen := ""
	# First preserve the established Apple/red-potion preference that covers
	# the missing amount, then select other original HP foods by fewest waste.
	for id in HEAL_USE_ORDER:
		if _count_item(id) > 0 and int(consumables_data[id]["heal_hp_raw"]) >= missing:
			chosen = id
			break
	if chosen == "":
		# Preserve v0.4 fallback among the three HUD items.
		for i in range(HEAL_ORDER.size() - 1, -1, -1):
			var core_id: String = HEAL_ORDER[i]
			if _count_item(core_id) > 0:
				chosen = core_id
				break
	if chosen == "":
		var best_gain := -1
		for id in HEAL_USE_ORDER:
			if _count_item(id) > 0 and int(consumables_data[id]["heal_hp_raw"]) > best_gain:
				best_gain = int(consumables_data[id]["heal_hp_raw"])
				chosen = id
	if chosen == "":
		_toast("Không còn vật phẩm hồi máu. Hãy chế tạo thuốc hoặc về thị trấn.", "#ffb09c")
		return false
	return use_original_consumable(chosen)


func _quickslot_mana() -> bool:
	## R remake QoL: only MP-bearing original restoratives; never remedy rows.
	if mp >= max_mp:
		_toast("MP đã đầy.", "#a7d8ff")
		return false
	var missing := max_mp - mp
	var chosen := ""
	for id in MANA_USE_ORDER:
		if _count_item(id) > 0 and int(consumables_data[id]["energy_raw"]) >= missing:
			chosen = id
			break
	if chosen == "":
		# Not enough in one bottle: spend the first available blue/dual item,
		# preserving pure blue potions before mixed foods when both are owned.
		for id in MANA_USE_ORDER:
			if _count_item(id) > 0:
				chosen = id
				break
	if chosen == "":
		_toast("Không còn vật phẩm hồi MP.", "#ffb09c")
		return false
	return use_original_consumable(chosen)


# ====================================================================
#  ZONES, SPAWNING, COMBAT
# ====================================================================

func _clear_actors() -> void:
	if companion != null and is_instance_valid(companion):
		companion.queue_free()
	companion = null
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for r in resources:
		if is_instance_valid(r):
			r.queue_free()
	resources.clear()
	for p in pickups:
		if is_instance_valid(p):
			p.queue_free()
	pickups.clear()
	for shot in player_projectiles:
		var shot_node: Variant = shot.get("node", null)
		if shot_node != null and is_instance_valid(shot_node):
			shot_node.queue_free()
	player_projectiles.clear()
	boss_enemy = null


func _owned_pet_ids() -> Array:
	var owned: Array = []
	for id in pets_data:
		if _count_item(str(id)) > 0:
			owned.append(str(id))
	return owned


func _cycle_pet() -> void:
	if not in_game or current_overlay != "":
		return
	var owned := _owned_pet_ids()
	if owned.is_empty():
		active_pet_id = ""
		_spawn_companion()
		_toast("Chưa có pet trong túi. Ấp trứng để nhận pet gốc.", "#ffcf8a")
		return
	var old := active_pet_id
	if not owned.has(old):
		active_pet_id = str(owned[0])
	elif active_pet_id == str(owned.back()):
		active_pet_id = ""
	else:
		active_pet_id = str(owned[owned.find(active_pet_id) + 1])
	var support := _spawn_companion()
	_update_hud()
	save_state()
	if active_pet_id == "":
		_toast("Đã cho pet nghỉ.", "#a9c8ed")
	elif active_pet_id != old:
		var summon_msg := "Đã gọi pet: " + str(pets_data[active_pet_id]["name"])
		if int(support.get("hp_restored", 0)) > 0:
			summon_msg += "  •  Hồi +%d HP" % int(support["hp_restored"])
		if int(support.get("mp_restored", 0)) > 0:
			summon_msg += "  •  Hồi +%d MP" % int(support["mp_restored"])
		if int(support.get("stamina_restored", 0)) > 0:
			summon_msg += "  •  Hồi +%d ST" % int(support["stamina_restored"])
		_toast(summon_msg, "#8ff0a4")


func _spawn_companion() -> Dictionary:
	var report := {"summoned": false, "pet_hp": 0, "hp_requested": 0, "hp_restored": 0, "mp_requested": 0, "mp_restored": 0, "stamina_requested": 0, "stamina_restored": 0}
	if companion != null and is_instance_valid(companion):
		companion.queue_free()
	companion = null
	if not pets_data.has(active_pet_id) or _count_item(active_pet_id) <= 0:
		return report
	var pet: Node2D = PetScript.new()
	pet.setup(pets_data[active_pet_id], self, player)
	actors.add_child(pet)
	companion = pet
	report["summoned"] = true
	# Native Pet startup coroutine calls each decoded helper once. The value
	# passed as the recovery amount is the pet's raw UnitAsset._maxHp (1..4).
	var cfg: Dictionary = pets_data[active_pet_id]
	if bool(cfg.get("component_known", false)):
		var pet_hp := maxi(0, int(round(float(cfg.get("max_hp", 0.0)))))
		report["pet_hp"] = pet_hp
		if bool(cfg.get("hp_pet", false)) and hp > 0:
			report["hp_requested"] = pet_hp
			var before_hp := hp
			hp = mini(max_hp, hp + pet_hp)
			report["hp_restored"] = hp - before_hp
			if hp != before_hp:
				_update_hp_ui()
		if bool(cfg.get("mana_pet", false)):
			report["mp_requested"] = pet_hp
			report["mp_restored"] = restore_mp(pet_hp)
		if bool(cfg.get("stamina_pet", false)):
			report["stamina_requested"] = pet_hp
			report["stamina_restored"] = restore_stamina(pet_hp)
	return report


func _pet_status_text() -> String:
	if not pets_data.has(active_pet_id):
		return "chưa gọi [T]"
	var pet: Dictionary = pets_data[active_pet_id]
	var role := "đồng hành"
	if bool(pet.get("attack_pet", false)):
		role = "chiến đấu"
	elif bool(pet.get("component_known", false)) and (bool(pet.get("hp_pet", false)) or bool(pet.get("mana_pet", false)) or bool(pet.get("stamina_pet", false))):
		role = "hỗ trợ"
	return "%s (%s)" % [str(pet["name"]), role]

func _zone_music_cue() -> String:
	var kind := str(zone.get("kind", "explore")) if not zone.is_empty() else "explore"
	if kind == "town":
		return "town"
	if kind in ["arena", "survival"]:
		return "arena"
	return "explore"

func _sync_zone_music() -> void:
	if _audio == null or not in_game:
		return
	_audio.play_music(_zone_music_cue())

func _toggle_audio_mute() -> void:
	audio_muted = not audio_muted
	if _audio != null:
		_audio.set_muted(audio_muted)
	_toast("Âm thanh: TẮT [N]" if audio_muted else "Âm thanh: BẬT [N]", "#a9d7ff")
	if in_game:
		save_state()


func _activate_original_map(map_name: String) -> void:
	var maps: Dictionary = terrain_data["maps"]
	if not maps.has(map_name):
		map_name = str(maps.keys()[0])
	terrain_grid = maps[map_name]
	current_map_name = map_name
	tile_size = float(terrain_data["tile_px"]) * ORIGINAL_SCALE
	var tex := load("res://assets/extracted/maps/%s.png" % map_name) as Texture2D
	terrain_sprite.texture = tex
	terrain_sprite.position = Vector2.ZERO
	world_width = float(int(terrain_grid["width"])) * tile_size
	world_height = float(int(terrain_grid["height"])) * tile_size
	_build_walkable_floors()
	var sp: Dictionary = terrain_grid["spawn"]
	var chosen := _spacious_spawn(Vector2i(int(sp["x"]), int(sp["y"])))
	var surface_y := float(chosen.y + 1) * tile_size
	spawn_point = Vector2((float(chosen.x) + 0.5) * tile_size, surface_y - float(player._half_h))
	ground_y = surface_y


func is_tile_solid(col: int, row: int) -> bool:
	if terrain_grid.is_empty():
		return row >= 10
	if col < 0 or col >= int(terrain_grid["width"]) or row < 0 or row >= int(terrain_grid["height"]):
		return true
	var rows: Array = terrain_grid["rows"]
	return str(rows[row])[col] == "#"


func floor_surface_below(world_x: float, from_y: float = 0.0) -> float:
	if terrain_grid.is_empty():
		return world_height
	var col := int(floor(world_x / tile_size))
	if col < 0 or col >= int(terrain_grid["width"]):
		return world_height
	var row := maxi(0, int(floor(from_y / tile_size)))
	for r in range(row, int(terrain_grid["height"])):
		if is_tile_solid(col, r):
			return float(r) * tile_size
	return world_height


func _build_walkable_floors() -> void:
	_walkable_floors.clear()
	_used_resource_floors.clear()
	var rows: Array = terrain_grid["rows"]
	var w := int(terrain_grid["width"])
	var h := int(terrain_grid["height"])
	var sp: Dictionary = terrain_grid["spawn"]
	if sp == null:
		return
	var start := Vector2i(int(sp["x"]), int(sp["y"]))
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = at.x + step.x
			var ny: int = at.y + step.y
			if nx < 0 or nx >= w or ny < 0 or ny >= h:
				continue
			var n := Vector2i(nx, ny)
			if seen.has(n) or str(rows[ny])[nx] != ".":
				continue
			seen[n] = true
			queue.append(n)
	for at in queue:
		if at.y > 0 and at.y + 1 < h and str(rows[at.y - 1])[at.x] == "." and str(rows[at.y + 1])[at.x] == "#":
			_walkable_floors.append(at)


func _spacious_spawn(hint: Vector2i) -> Vector2i:
	# The source maps have one-tile-wide corridors. The hero is 1.69 tiles tall
	# and a little over one tile wide with a comfortable hitbox margin, so pick
	# a real floor cell with open air on both sides instead of embedding him in
	# a wall when the first original spawn guess touches a pillar.
	var rows: Array = terrain_grid["rows"]
	var w := int(terrain_grid["width"])
	var h := int(terrain_grid["height"])
	var best := hint
	var best_score := INF
	for cell in _walkable_floors:
		var left := 0
		while cell.x - left - 1 >= 0 and str(rows[cell.y])[cell.x - left - 1] == "." and str(rows[cell.y - 1])[cell.x - left - 1] == ".":
			left += 1
		var right := 0
		while cell.x + right + 1 < w and str(rows[cell.y])[cell.x + right + 1] == "." and str(rows[cell.y - 1])[cell.x + right + 1] == ".":
			right += 1
		if left < 4 or right < 4:
			continue
		var score := absf(float(cell.x - hint.x)) + absf(float(cell.y - hint.y)) * 0.35
		if score < best_score:
			best_score = score
			best = cell
	return best


func nearest_walkable_floor(target_x: float, reference_surface_y: float, avoid_used: bool = false, salt: int = 0) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_score := INF
	for cell in _walkable_floors:
		if avoid_used and _used_resource_floors.has(cell):
			continue
		var wx := (float(cell.x) + 0.5) * tile_size
		var sy := float(cell.y + 1) * tile_size
		# Stay close to the requested horizontal position and prefer the same
		# platform level as the hero. Tiny deterministic tie-breaker spreads
		# trees and rocks over adjacent valid cells.
		var jitter := float((cell.x * 31 + cell.y * 17 + salt * 13) % 11) * 0.011
		var score := absf(wx - target_x) + absf(sy - reference_surface_y) * 0.42 + jitter
		if score < best_score:
			best_score = score
			best = cell
	if best.x < 0 and avoid_used:
		return nearest_walkable_floor(target_x, reference_surface_y, false, salt)
	return best


func enter_zone(index: int, announce: bool = true) -> void:
	if index < 0 or index >= zones_data.size():
		return
	_clear_actors()
	current_zone_index = index
	zone = zones_data[index]
	saved_zone_id = str(zone["id"])
	var original_map := str((terrain_data["by_zone"] as Dictionary).get(saved_zone_id, "GrassLands1"))
	_activate_original_map(original_map)
	backdrop.setup(world_width, str(zone["palette"]))
	player.set_world_bounds(world_width, world_height)
	player.reset_at(spawn_point.x, spawn_point.y)
	zone_time = 0.0
	session_kills = 0
	boss_spawned = false
	boss_enemy = null
	wave_index = 0
	day = 1
	day_timer = float(zone.get("day_duration", 10.0))
	survival_completed = false
	_survival_milestones = {}
	_spawn_timer = 0.85
	var kind := str(zone["kind"])
	if kind != "arena":
		_spawn_initial_resources()
	_spawn_companion()
	_update_hud()
	_sync_zone_music()
	if announce:
		var kind_vi := {"town": "Vùng an toàn", "explore": "Khám phá", "arena": "Đấu trường", "survival": "Sinh tồn"}
		_toast("Đã đến: %s • %s" % [_zone_display_name(index), str(kind_vi.get(kind, kind))], "#ffe08a")


func _resource_defs() -> Dictionary:
	return {
		"tree": {"name": "Cây Gỗ", "icon": "Resources-Tree.png", "item": "Wood", "tool": "axe", "hp": 34.0, "qty_min": 2, "qty_max": 4, "scale": 2.75, "respawn": 28.0},
		"rock": {"name": "Mỏ Đá", "icon": "Resources-Rock.png", "item": "Rock", "tool": "pick", "hp": 42.0, "qty_min": 2, "qty_max": 3, "scale": 2.6, "respawn": 26.0},
		"flower": {"name": "Hoa nguyệt lam", "icon": "Resources-Flower.png", "item": "19_BlueFlower", "tool": "", "hp": 16.0, "qty_min": 1, "qty_max": 2, "scale": 2.4, "respawn": 20.0},
		"copper": {"name": "Quặng Đồng", "icon": "Resources-CopperOre.png", "item": "Copper", "tool": "pick", "hp": 58.0, "qty_min": 2, "qty_max": 3, "scale": 2.5, "respawn": 30.0},
		"iron": {"name": "Quặng Sắt", "icon": "Resources-IronOre.png", "item": "Iron", "tool": "pick", "hp": 80.0, "qty_min": 2, "qty_max": 3, "scale": 2.5, "respawn": 34.0},
		"coal": {"name": "Mỏ Phân Carbon", "icon": "Resources-Coal.png", "item": "130_Coal", "tool": "pick", "hp": 64.0, "qty_min": 1, "qty_max": 3, "scale": 2.5, "respawn": 32.0},
		"gold": {"name": "Quặng Vàng", "icon": "Resources-GoldOre.png", "item": "Gold", "tool": "pick", "hp": 104.0, "qty_min": 1, "qty_max": 2, "scale": 2.5, "respawn": 38.0},
	}


func _spawn_initial_resources() -> void:
	var plan := {}
	var kind := str(zone["kind"])
	var tier := int(zone["tier"])
	if kind == "town":
		plan = {"tree": 4, "rock": 3, "flower": 3, "copper": 2}
	elif kind == "survival":
		plan = {"tree": 4, "rock": 2, "flower": 2, "copper": 2, "iron": 1}
	elif tier <= 1:
		plan = {"tree": 6, "rock": 4, "flower": 3, "copper": 3}
	elif tier == 2:
		plan = {"tree": 5, "rock": 3, "flower": 2, "copper": 3, "iron": 3, "coal": 2}
	elif tier == 3:
		plan = {"tree": 4, "rock": 3, "flower": 2, "copper": 2, "iron": 4, "coal": 2, "gold": 3}
	else:
		plan = {"tree": 4, "rock": 3, "flower": 2, "copper": 2, "iron": 3, "coal": 3, "gold": 4}
	var bag: Array = []
	for key in plan:
		for n in range(int(plan[key])):
			bag.append(key)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(zone["source_zone_id"]) * 7919 + 17
	# Fisher-Yates with our own RNG makes visits reproducible.
	for i in range(bag.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	var defs := _resource_defs()
	var count := bag.size()
	for i in range(count):
		var along := (float(i) + 0.45) / float(count)
		var x := lerpf(360.0, world_width - 160.0, along) + rng.randf_range(-38.0, 38.0)
		_spawn_resource(str(bag[i]), x, defs, i)


func _spawn_resource(key: String, x: float, defs: Dictionary, order: int = 0) -> void:
	var cfg: Dictionary = defs[key]
	var node: Node2D = ResourceScript.new()
	node.setup(cfg, self)
	var tex_h := float(node.sprite.texture.get_height()) * float(cfg["scale"])
	var cell := nearest_walkable_floor(x, ground_y, true, order)
	if cell.x < 0:
		return
	_used_resource_floors[cell] = true
	var surface_y := float(cell.y + 1) * tile_size
	node.position = Vector2((float(cell.x) + 0.5) * tile_size, surface_y - tex_h * 0.5)
	node.depleted.connect(_on_resource_depleted)
	actors.add_child(node)
	resources.append(node)


func _max_alive() -> int:
	match str(zone["kind"]):
		"explore":
			return mini(10, 4 + mini(int(zone["tier"]), 3) + int(level / 3))
		"arena":
			return mini(8, 3 + mini(int(zone["tier"]), 2))
		"survival":
			return mini(9, 3 + mini(4, int(day / 3)))
	return 0


func _spawn_enemy(key: String = "", boss_mode: bool = false, hp_mul: float = 1.0, dmg_mul: float = 1.0) -> Node2D:
	if key == "":
		var pool: Array = zone.get("pool", [])
		if pool.is_empty():
			return null
		key = str(pool[randi() % pool.size()])
	if not enemies_data.has(key):
		return null
	var cfg: Dictionary = enemies_data[key]
	var e: Node2D = EnemyScript.new()
	e.setup(key, cfg, int(zone["tier"]), _preset(), {"hp": hp_mul, "damage": dmg_mul}, player, self, boss_mode)
	var cam_x := player.position.x
	var side := 1.0 if randi() % 2 == 0 else -1.0
	if cam_x < 600.0:
		side = 1.0
	elif cam_x > world_width - 600.0:
		side = -1.0
	var spawn_distance := randf_range(440.0, 495.0) if boss_mode else randf_range(585.0, 730.0)
	var sx := clampf(cam_x + side * spawn_distance, 72.0, world_width - 72.0)
	if absf(sx - cam_x) < 230.0:
		sx = clampf(cam_x - side * 610.0, 72.0, world_width - 72.0)
	# Spawn on a genuine air cell with a solid floor in the original Tilemap.
	var cell := nearest_walkable_floor(sx, ground_y, false, int(zone_time * 7.0) + enemies.size())
	if cell.x >= 0:
		sx = (float(cell.x) + 0.5) * tile_size
		e.set_spawn_surface(float(cell.y + 1) * tile_size)
	e.position.x = sx
	if boss_mode:
		e.display_name = "Thủ Lĩnh • " + _zone_display_name(current_zone_index)
	e.defeated.connect(_on_enemy_defeated)
	actors.add_child(e)
	enemies.append(e)
	if boss_mode and _audio != null:
		_audio.play_music("boss")
	return e


func _spawn_boss() -> void:
	boss_spawned = true
	_spawn_timer = 999.0
	boss_enemy = _spawn_enemy("boss", true, 1.0, 1.0)
	if boss_enemy != null:
		_toast("THỦ LĨNH XUẤT HIỆN: " + str(boss_enemy.display_name), "#ff9a73")


func _process(delta: float) -> void:
	var craft_now := _now_epoch()
	var finished_jobs := _poll_craft_queue(craft_now)
	if current_overlay == "craft" and craft_queue_box != null:
		var second := int(craft_now)
		if second != _craft_queue_ui_second or finished_jobs > 0:
			_craft_queue_ui_second = second
			_refresh_craft_queue_ui(craft_now)
	if not in_game or current_overlay != "":
		return
	_tick_status_effects(delta)
	_tick_resource_regen(delta)
	_tick_player_projectiles(delta)
	physics_elapsed += delta
	zone_time += delta
	var kind := str(zone["kind"])
	if kind == "town":
		if hp < max_hp:
			hp = mini(max_hp, hp + int(ceil(float(max_hp) * 0.035 * delta)))
			_update_hp_ui()
		_update_header()
		return
	match kind:
		"explore":
			_process_explore(delta)
		"arena":
			_process_arena(delta)
		"survival":
			_process_survival(delta)
	_update_header()


func _boss_alive() -> bool:
	return boss_enemy != null and is_instance_valid(boss_enemy) and not bool(boss_enemy.dead)


func _process_explore(delta: float) -> void:
	_spawn_timer -= delta
	if not _boss_alive() and _spawn_timer <= 0.0 and enemies.size() < _max_alive():
		_spawn_enemy()
		_spawn_timer = randf_range(1.8, 2.8)
		if int(zone["tier"]) <= 1 and enemies.size() < 2:
			_spawn_enemy()
	if not boss_spawned and (session_kills >= int(zone.get("kills_for_boss", 8)) or zone_time >= float(zone.get("boss_time", 55.0))):
		_spawn_boss()


func _process_arena(delta: float) -> void:
	if not boss_spawned:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0 and enemies.size() < _max_alive():
			wave_index += 1
			var count := mini(3, 1 + int(wave_index / 5))
			var hp_mul := 1.0 + 0.045 * float(wave_index - 1)
			var dmg_mul := 1.0 + 0.022 * float(wave_index - 1)
			for i in range(count):
				if enemies.size() < _max_alive():
					_spawn_enemy("", false, hp_mul, dmg_mul)
			_spawn_timer = float(zone.get("wave_interval", 2.4))
		if zone_time >= float(zone.get("boss_time", 35.0)):
			_spawn_boss()


func _process_survival(delta: float) -> void:
	if survival_completed:
		return
	day_timer -= delta
	if day_timer <= 0.0:
		var days_to_win := int(zone.get("days_to_win", 39))
		if day >= days_to_win:
			_victory_survival()
			return
		day += 1
		day_timer = float(zone.get("day_duration", 10.0))
		_toast("Ngày %d • Quái mạnh hơn một chút!" % day, "#ffe08a")
		_survival_day_reward(day)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and enemies.size() < _max_alive():
		var hp_mul := 1.0 + 0.058 * float(day - 1)
		var dmg_mul := 1.0 + 0.032 * float(day - 1)
		var count := mini(3, 1 + int((day - 1) / 11))
		for i in range(count):
			if enemies.size() < _max_alive():
				_spawn_enemy("", false, hp_mul, dmg_mul)
		_spawn_timer = maxf(0.68, 1.62 - 0.023 * float(day))


func _survival_day_reward(day_number: int) -> void:
	var milestone_every := int(zone.get("milestone", 10))
	if day_number % milestone_every != 1 and day_number != milestone_every:
		# The first milestone is reaching day 10; later ones are 20 and 30.
		if day_number not in [10, 20, 30]:
			return
	if _survival_milestones.has(day_number):
		return
	_survival_milestones[day_number] = true
	var gems := 1 if day_number <= 10 else (2 if day_number <= 20 else 3)
	var bonus_coins := 100 * (day_number / 10)
	_add_item("122_Gem", gems)
	coins += bonus_coins
	_toast("Mốc ngày %d: +%d Đá quý, +%d xu!" % [day_number, gems, bonus_coins], "#ffe17d")
	_update_hud()


## Native PlayerController::FLBIOBNHJMA (RVA 0x1EB09D8):
## delay = weapon.get_WeaponSpeed() + Random.Range(low, 0.05).
## low is 0.0101 only when speed equals 0.5, otherwise 0.0001. With no valid
## weapon the native branch returns 0.5312299728393555. Constants were read from
## ELF .rodata at 0xA0B240/244, 0xA0E27C and 0xA0E648; player-equip code passes
## the result into the cooldown enumerator OLPKAOKDFCF(float).
func weapon_attack_delay(weapon: Dictionary, rng: RandomNumberGenerator = null) -> float:
	if weapon.is_empty():
		return 0.5312299728393555
	var speed := float(weapon.get("weapon_speed", 0.0))
	var low := 0.010099999606609344 if is_equal_approx(speed, 0.5) else 0.00009999999747378752
	var high := 0.05000000074505806
	var extra: float
	if rng == null:
		extra = randf_range(low, high)
	else:
		extra = rng.randf_range(low, high)
	return speed + extra


## Original ItemAsset stores both damage bounds. Almost all equipment uses equal
## bounds; 663_LavamoonBlade2 is the one weapon that differs (125..151).
## Preserve the solo mod multipliers around this original roll while removing
## the old blanket +-8% random spread for weapons whose bounds are identical.
func _is_offensive_magic_weapon(weapon: Dictionary) -> bool:
	var item_id := str(weapon.get("_id", ""))
	return (magic_weapons_data.get("offensive", {}) as Dictionary).has(item_id)


func _magic_weapon_damage(weapon: Dictionary) -> int:
	# v0.16 native operand bridge. get_WeaponDmgM (RVA 0x1EC9F30) adds the
	# weapon's raw ExtraMagicAtk to the player's magic stat. Only worn raw gear
	# magic bonuses are modeled so far; Easy's existing damage scalar applies.
	if not _is_offensive_magic_weapon(weapon):
		return 0
	var base_magic := float(weapon.get("extra_magic_atk", 0)) + float(worn_magic_attack_bonus)
	return maxi(1, int(round(base_magic * float(_preset()["player_damage"]))))


func _damage_hud_text() -> String:
	if damage_channel == "magic":
		return "Công phép %d" % player_magic_damage
	if _is_projectile_weapon(equipped.get("weapon", {})) and player_projectile_damage > 0:
		return "Công đạn %d" % player_projectile_damage
	return "Công %d" % player_damage


func _projectile_profile(weapon: Dictionary) -> Dictionary:
	var id := str(weapon.get("_id", ""))
	var profile: Dictionary = (projectiles_data.get("modeled", {}) as Dictionary).get(id, {})
	if profile.is_empty():
		profile = (staff_projectiles_data.get("modeled", {}) as Dictionary).get(id, {})
	return profile


func _is_projectile_weapon(weapon: Dictionary) -> bool:
	return not _projectile_profile(weapon).is_empty()


func _projectile_physical_damage(profile: Dictionary) -> int:
	## v0.17 bridge: physical shots use the linked ammo ItemAsset's raw damage
	## bounds + solo preset scalar. Level/worn physical ATK are not added here.
	if profile.is_empty() or str(profile.get("channel", "")) != "physical":
		return 0
	var minimum := float(profile.get("raw_ammo_damage_min", 0))
	var maximum := maxf(minimum, float(profile.get("raw_ammo_damage_max", minimum)))
	var rolled := randf_range(minimum, maximum)
	return maxi(1, int(round(rolled * float(_preset()["player_damage"]))))


func _projectile_knockback_multiplier(profile: Dictionary) -> float:
	## v0.19: ammo type19 carries raw knockbackMultiplier at ItemAsset+0x318.
	## The value belongs to the linked projectile asset, not the weapon assets
	## (all31 modeled launchers have weapon.knockbackMultiplier0).
	var ammo_id := str(profile.get("ammo_id", ""))
	var ammo_row: Dictionary = (projectiles_data.get("ammo_types", {}) as Dictionary).get(ammo_id, {})
	if ammo_row.is_empty():
		ammo_row = (staff_projectiles_data.get("ammo_types", {}) as Dictionary).get(ammo_id, {})
	return maxf(0.0, float(ammo_row.get("raw_knockback_multiplier", 0.0)))


func _weapon_knockback_multiplier(weapon: Dictionary) -> float:
	## v0.20: immediate Weapon assets use their own raw ItemAsset+0x318.
	## All31 projectile-linked weapons have raw0 here and use linked ammo instead.
	var wid := str(weapon.get("_id", ""))
	var row: Dictionary = (weapon_knockback_data.get("weapons", {}) as Dictionary).get(wid, {})
	return maxf(0.0, float(row.get("raw_knockback_multiplier", 0.0)))


func _healing_staff_profile(weapon: Dictionary) -> Dictionary:
	## v0.21: only the seven raw castMagic10008..10013 Healing Staff assets.
	return (healing_staffs_data.get("weapons", {}) as Dictionary).get(str(weapon.get("_id", "")), {})


func _raw_weapon_crit(weapon: Dictionary) -> float:
	var row: Dictionary = (weapon_crit_data.get("weapons", {}) as Dictionary).get(str(weapon.get("_id", "")), {})
	return maxf(0.0, float(row.get("raw_weapon_crit", 0.0)))


func _roll_immediate_critical(weapon: Dictionary) -> bool:
	var chance := maxf(0.0, _raw_weapon_crit(weapon) * maxf(0.0, crit_bridge_chance_percent_per_raw))
	last_attack_crit_chance_percent = chance
	if chance <= 0.0:
		return false
	return crit_bridge_rng.randf() * 100.0 < chance


func _try_healing_cast(weapon: Dictionary, profile: Dictionary) -> bool:
	## Solo bridge from original text "Consumes mp and heals everyone within radius".
	## Raw: castMagic enum, raw mpUse, negative extraMagicAtk-5. Potency is NOT native decoded.
	var ammo_id := str(weapon.get("_id", ""))
	var raw_cost := int(profile.get("raw_mp_use", 0))
	var potency := maxi(0, int(profile.get("bridge_heal_amount", 0)))
	last_healing_cast_id = ammo_id
	last_healing_cast_tier = int(profile.get("tier_from_cast_enum", 0))
	last_healing_cast_potency = potency
	last_healing_cast_restored = 0
	last_healing_cast_success = last_attack_mp_spent == raw_cost
	last_heal_feedback = ""
	if not last_healing_cast_success:
		last_heal_feedback = "THIẾU MP"
		_toast("THIẾU MP • %s cần %d MP" % [str(profile.get("name", ammo_id)), raw_cost], "#ffb09c")
		return false
	var before := hp
	hp = mini(max_hp, hp + potency)
	last_healing_cast_restored = hp - before
	if last_healing_cast_restored > 0:
		# v0.22: native PlayerController.HealText/DamageText.SetHeal exist;
		# this is a localized HUD approximation, not recovered native typography.
		last_heal_feedback = "+%d HP" % last_healing_cast_restored
		_toast("%s • %s" % [last_heal_feedback, str(profile.get("name", ammo_id))], "#8ff0a4")
	else:
		last_heal_feedback = "ĐẦY HP"
		_toast("ĐẦY HP • %s vẫn tiêu %d MP" % [str(profile.get("name", ammo_id)), raw_cost], "#a7d8ff")
	healing_cast_count += 1
	healing_restored_total += last_healing_cast_restored
	_update_hud()
	return true


func _consume_projectile_charge(charge_id: String) -> bool:
	if charge_id == "":
		return true
	var have := _count_item(charge_id)
	if have <= 0:
		return false
	if have <= 1:
		inventory.erase(charge_id)
	else:
		inventory[charge_id] = have - 1
	return true


func _spawn_player_projectile(weapon: Dictionary, profile: Dictionary, facing: int, payload: int) -> Dictionary:
	var texture := load(str(profile.get("icon", ""))) as Texture2D
	if texture == null:
		return {}
	var sprite := Sprite2D.new()
	var uid := _next_projectile_uid
	_next_projectile_uid += 1
	sprite.name = "OriginalProjectile_%d" % uid
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(3.0, 3.0)
	sprite.flip_h = facing < 0
	sprite.z_index = 6
	var origin: Vector2 = player.position + Vector2(float(facing) * 22.0, 0.0)
	sprite.position = origin
	actors.add_child(sprite)
	var speed := float(profile.get("raw_ammo_speed", 0.0)) * PROJECTILE_SPEED_SCALE
	var shot := {
		"uid": uid,
		"active": true,
		"node": sprite,
		"weapon_id": str(weapon.get("_id", "")),
		"ammo_id": str(profile.get("ammo_id", "")),
		"channel": str(profile.get("channel", "physical")),
		"damage": maxi(1, payload),
		"facing": facing,
		"origin": origin,
		"position": origin,
		"velocity": Vector2(float(facing) * speed, 0.0),
		"age": 0.0,
		"lifetime": maxf(0.0, float(profile.get("raw_lifetime", 0.0))),
		"raw_y_buffer": float(profile.get("raw_y_buffer", 0.0)),
		"raw_knockback_multiplier": _projectile_knockback_multiplier(profile),
	}
	player_projectiles.append(shot)
	projectiles_fired += 1
	last_projectile_resolution = "flying"
	last_projectile_hit_damage = 0
	last_projectile_hit_enemy_id = 0
	last_projectile_hit_knockback_multiplier = 0.0
	last_projectile_hit_knockback_impulse = 0.0
	last_projectile_weapon_id = str(shot["weapon_id"])
	last_projectile_ammo_id = str(shot["ammo_id"])
	last_projectile_channel = str(shot["channel"])
	return shot


func _tick_player_projectiles(delta: float) -> void:
	if player_projectiles.is_empty() or delta <= 0.0:
		return
	for shot in player_projectiles:
		if not bool(shot.get("active", false)):
			continue
		var previous: Vector2 = shot["position"]
		shot["age"] = float(shot["age"]) + delta
		var current: Vector2 = previous + (shot["velocity"] as Vector2) * delta
		shot["position"] = current
		var sprite: Variant = shot.get("node", null)
		if sprite != null and is_instance_valid(sprite):
			sprite.position = current
		# Swept horizontal overlap prevents a fast shot from tunnelling through
		# an enemy between two gameplay updates. Nearest target along the flight
		# is selected first; every projectile is consumed by its first hit.
		var chosen: Node2D = null
		var best_distance := INF
		var low_x := minf(previous.x, current.x) - 6.0
		var high_x := maxf(previous.x, current.x) + 6.0
		for enemy in enemies.duplicate():
			if not is_instance_valid(enemy) or bool(enemy.dead):
				continue
			if absf(float(enemy.position.y) - current.y) > 72.0:
				continue
			if high_x < float(enemy.position.x) - 24.0 or low_x > float(enemy.position.x) + 24.0:
				continue
			var distance := absf(float(enemy.position.x) - previous.x)
			if distance < best_distance:
				best_distance = distance
				chosen = enemy
		if chosen != null:
			var hit_id := chosen.get_instance_id()
			var damage := int(shot["damage"])
			var kb_scale := float(shot.get("raw_knockback_multiplier", 0.0))
			var applied_kb := float(chosen.take_damage(float(damage), int(shot["facing"]), kb_scale))
			shot["resolution"] = "hit"
			shot["raw_knockback_multiplier"] = kb_scale
			shot["applied_knockback_impulse"] = applied_kb
			last_projectile_resolution = "hit"
			last_projectile_hit_damage = damage
			last_projectile_hit_enemy_id = hit_id
			last_projectile_hit_knockback_multiplier = kb_scale
			last_projectile_hit_knockback_impulse = applied_kb
			projectiles_hit += 1
		elif float(shot["age"]) >= float(shot["lifetime"]) or current.x < -64.0 or current.x > world_width + 64.0:
			shot["resolution"] = "expired"
			last_projectile_resolution = "expired"
			projectiles_expired += 1
		else:
			continue
		shot["active"] = false
		if sprite != null and is_instance_valid(sprite):
			sprite.queue_free()
		shot["node"] = null
	var remaining: Array = []
	for shot in player_projectiles:
		if bool(shot.get("active", false)):
			remaining.append(shot)
	player_projectiles = remaining


func _roll_weapon_damage(weapon: Dictionary) -> int:
	if _is_offensive_magic_weapon(weapon):
		# Positive raw magic weapons return the deterministic native-shaped
		# ExtraMagicAtk + magic-stat sum, scaled by the remake preset.
		return _magic_weapon_damage(weapon)
	var minimum := float(weapon.get("damage", 6))
	var maximum := maxf(minimum, float(weapon.get("max_damage", minimum)))
	var rolled := randf_range(minimum, maximum)
	var base_damage := rolled + float(level - 1) * 2.0 + float(worn_attack_bonus)
	return maxi(1, int(round(base_damage * float(_preset()["player_damage"]))))


func try_player_attack() -> void:
	if not can_control() or player.attack_cd > 0.0:
		return
	var facing := int(player.facing)
	var weapon: Dictionary = equipped.get("weapon", {})
	last_attack_damage_channel = "magic" if _is_offensive_magic_weapon(weapon) else "physical"
	last_attack_ammo_spent = 0
	last_attack_spawned_projectile = false
	last_attack_dry_fire = false
	last_swing_knockback_multiplier = 0.0
	last_swing_knockback_impulse_total = 0.0
	last_swing_knockback_targets = 0
	last_healing_cast_id = ""
	last_healing_cast_tier = 0
	last_healing_cast_potency = 0
	last_healing_cast_restored = 0
	last_healing_cast_success = false
	last_heal_feedback = ""
	last_attack_raw_weapon_crit = _raw_weapon_crit(weapon)
	last_attack_critical = false
	last_attack_crit_chance_percent = 0.0
	last_critical_feedback = ""
	player.attack_cd = weapon_attack_delay(weapon)
	last_attack_mp_spent = _spend_attack_mana(weapon)
	player.show_attack_visual(str(weapon.get("icon", "Tools-Sword01.png")), facing)
	if _audio != null:
		_audio.play_weapon_swing(str(weapon.get("_id", "")))
	var healing_profile := _healing_staff_profile(weapon)
	if not healing_profile.is_empty():
		last_attack_damage_channel = "healing"
		_try_healing_cast(weapon, healing_profile)
		_hit_resources_in_attack(player.position, facing)
		return
	var shot_profile := _projectile_profile(weapon)
	if not shot_profile.is_empty():
		var charge_id := str(shot_profile.get("charge_item_id", ""))
		if not _consume_projectile_charge(charge_id):
			# Native Swing performs UseMp and ConsumeAmmo before its common tail;
			# no ammo means a dry swing without a spawned damage projectile.
			last_attack_dry_fire = true
			_hit_resources_in_attack(player.position, facing)
			return
		if charge_id != "":
			last_attack_ammo_spent = 1
		var shot_payload := 0
		if str(shot_profile.get("channel", "physical")) == "magic":
			shot_payload = _roll_weapon_damage(weapon)
		else:
			shot_payload = _projectile_physical_damage(shot_profile)
		last_attack_spawned_projectile = not _spawn_player_projectile(weapon, shot_profile, facing, shot_payload).is_empty()
		# Keep the existing solo gathering gesture for every weapon family;
		# ranged shots alone decide enemy hits by swept projectile collision.
		_hit_resources_in_attack(player.position, facing)
		return
	var origin: Vector2 = player.position
	var reach := 116.0 + (12.0 if str(weapon.get("kind", "")) == "weapon" and int(weapon.get("tier", 1)) >= 4 else 0.0)
	# v0.29: collect the live arc targets first, so the provisional critical
	# roll is spent only when there is something to hit. Damage/crit still roll
	# once and are shared by every target in this swing.
	var swing_targets: Array = []
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var dx: float = e.position.x - origin.x
		if dx * float(facing) >= -22.0 and absf(dx) <= reach and absf(e.position.y - origin.y) <= 168.0:
			swing_targets.append(e)
	var swing_damage := _roll_weapon_damage(weapon)
	if not swing_targets.is_empty():
		last_attack_critical = _roll_immediate_critical(weapon)
	if last_attack_critical:
		swing_damage *= maxf(1.0, crit_bridge_multiplier)
		critical_hits += 1
		last_critical_feedback = "CHÍ MẠNG! %d • ×%.1f" % [swing_damage, crit_bridge_multiplier]
		_toast("%s • %s" % [last_critical_feedback, str(weapon.get("name", weapon.get("_id", "")))], "#ffe17d")
	var swing_knockback := _weapon_knockback_multiplier(weapon)
	last_swing_knockback_multiplier = swing_knockback
	for e in swing_targets:
		var dir := 1 if e.position.x - origin.x >= 0.0 else -1
		var applied_impulse := float(e.take_damage(float(swing_damage), dir, swing_knockback))
		last_swing_knockback_impulse_total += applied_impulse
		last_swing_knockback_targets += 1
	_hit_resources_in_attack(origin, facing)


func _hit_resources_in_attack(origin: Vector2, facing: int) -> void:
	for node in resources.duplicate():
		if not is_instance_valid(node) or not node.active:
			continue
		var rdx: float = node.position.x - origin.x
		if rdx * float(facing) >= -10.0 and absf(rdx) <= 112.0 and absf(node.position.y - origin.y) <= 150.0:
			node.hit(_gather_damage(node))
			if _audio != null:
				var tool := str(node.required_tool)
				if tool == "axe":
					_audio.play_sfx("wood_hit")
				elif tool == "pick":
					_audio.play_sfx("stone_hit")


func _gather_damage(node: Node2D) -> float:
	var req := str(node.required_tool)
	if req == "axe":
		var axe: Dictionary = equipped.get("axe", {})
		return float(axe.get("gather", 4))
	if req == "pick":
		var pick: Dictionary = equipped.get("pick", {})
		return float(pick.get("gather", 4))
	return 12.0 + float(level) * 1.5


func on_player_dash() -> void:
	# v0.11 bridge: cost belongs to the solo QoL dash, not a decoded native dash.
	var before := stamina
	stamina = maxi(0, stamina - DASH_STAMINA_COST)
	last_dash_stamina_spent = before - stamina
	_update_resource_ui()
	if before > 0 and stamina == 0:
		## v0.14 solo exhaustion bridge, rejected by original FatigueImmue rings.
		var fatigue_seconds := float((statuses_data.get("bridge", {}) as Dictionary).get("dash_fatigue_duration", 8.0))
		if apply_status(STATUS_FATIGUE, fatigue_seconds):
			_toast("Kiệt sức! Mệt %.0f giây • B dùng thuốc hồi mệt" % fatigue_seconds, "#ffcf70")
		elif is_status_immune(STATUS_FATIGUE):
			_toast("Nhẫn miễn mệt: không kiệt sức", "#a7f3d0")

func can_player_dash() -> bool:
	return stamina >= DASH_STAMINA_COST


func _on_resource_depleted(node: Node2D) -> void:
	if not is_instance_valid(node):
		return
	if _audio != null and str(node.item_id) == "Rock":
		_audio.play_sfx("stone_break")
	var rate := float(_preset().get("drop_rate", 1.0))
	var qty := maxi(1, int(round(float(randi_range(node.qty_min, node.qty_max)) * rate)))
	_spawn_pickup(str(node.item_id), qty, node.position + Vector2(0.0, -12.0))
	if str(node.item_id) == "Wood" and randf() < minf(0.85, 0.25 * rate):
		_spawn_pickup("304_Apple", 1, node.position + Vector2(0.0, -20.0))
	elif str(node.item_id) == "Rock" and randf() < minf(0.65, 0.14 * rate):
		_spawn_pickup("130_Coal", 1, node.position + Vector2(0.0, -16.0))


func _spawn_pickup(id: String, qty: int, at: Vector2) -> Node2D:
	if qty <= 0 or not items_data.has(id):
		return null
	var p: Node2D = PickupScript.new()
	p.setup(id, qty, self, player, at)
	actors.add_child(p)
	pickups.append(p)
	return p


func collect_pickup(id: String, qty: int) -> void:
	if not items_data.has(id):
		return
	_add_item(id, qty)
	if _is_equipment_id(id):
		## v0.12: accessory drops auto-equip like crafted gear; full-heal follows
		## the existing remake gear-change convention.
		_recalc_stats(true)
	var item: Dictionary = items_data[id]
	if _audio != null:
		_audio.play_sfx("pickup")
	if id == "90_PoisonIvy":
		## v0.14 solo hazard bridge on the original Poison Ivy material pickup.
		var poison_seconds := float((statuses_data.get("bridge", {}) as Dictionary).get("poison_ivy_duration", 6.0))
		if apply_status(STATUS_POISON, poison_seconds):
			_toast("+%d %s • Nhiễm độc %.0f giây" % [qty, str(item["name"]), poison_seconds], "#ffb36b")
		elif is_status_immune(STATUS_POISON):
			_toast("+%d %s • Nhẫn miễn độc" % [qty, str(item["name"])], "#a7f3d0")
		else:
			_toast("+%d %s" % [qty, str(item["name"])], "#d7f7ff")
	else:
		_toast("+%d %s" % [qty, str(item["name"])], "#d7f7ff")
	_update_hud()
	save_state()


func _on_enemy_defeated(enemy: Node2D) -> void:
	if not is_instance_valid(enemy):
		return
	enemies.erase(enemy)
	kills += 1
	total_kills += 1
	session_kills += 1
	coins += int(enemy.reward_coins)
	_add_xp(int(enemy.reward_xp))
	if int(enemy.reward_gems) > 0:
		_add_item("122_Gem", int(enemy.reward_gems))
	if str(enemy.drop_id) != "":
		var chance := 1.0 if enemy.is_boss else float(enemy.drop_chance)
		if randf() <= chance:
			var q := 2 if enemy.is_boss else 1
			_spawn_pickup(str(enemy.drop_id), q, enemy.position)
	_toast("+%d xu • +%d XP" % [int(enemy.reward_coins), int(enemy.reward_xp)], "#ffe08a")
	if _audio != null:
		_audio.play_sfx("enemy_down")
		if enemy.is_boss:
			_audio.play_sfx("boss_victory")
	if enemy.is_boss:
		if boss_enemy == enemy:
			boss_enemy = null
		_on_boss_defeated(enemy)
		_sync_zone_music()
	_update_hud()
	save_state()


func _on_boss_defeated(enemy: Node2D) -> void:
	var kind := str(zone["kind"])
	if kind == "explore":
		var first := not cleared.has(str(zone["id"]))
		var reward_coins := 130 + int(zone["tier"]) * 35 if first else 55 + int(zone["tier"]) * 12
		var reward_gems := 2 + mini(2, int(zone["tier"]) - 1) if first else 0
		coins += reward_coins
		if reward_gems > 0:
			_add_item("122_Gem", reward_gems)
		cleared[str(zone["id"])] = true
		_show_result(
			"TRÙM VÙNG ĐÃ GỤC NGÃ",
			_zone_display_name(current_zone_index) + " • Đã mở dấu chinh phục",
			"+%d xu%s" % [reward_coins, ("  •  +%d Đá quý" % reward_gems) if reward_gems > 0 else ""]
		)
	elif kind == "arena":
		var wins_key := str(zone["id"]) + ":wins"
		var wins := int(cleared.get(wins_key, 0)) + 1
		cleared[wins_key] = wins
		cleared[str(zone["id"])] = true
		var reward_coins := 120 + int(zone["tier"]) * 45
		var reward_gems := 2 + int(zone["tier"])
		coins += reward_coins
		_add_item("122_Gem", reward_gems)
		_show_result(
			"CHIẾN THẮNG ĐẤU TRƯỜNG",
			"%s • Lần thắng thứ %d" % [_zone_display_name(current_zone_index), wins],
			"+%d xu  •  +%d Đá quý" % [reward_coins, reward_gems]
		)
	_update_hud()
	save_state()


func _victory_survival() -> void:
	if current_overlay != "" or survival_completed:
		return
	survival_completed = true
	cleared["survival39"] = true
	var reward_coins := 350
	var reward_gems := 6
	coins += reward_coins
	_add_item("122_Gem", reward_gems)
	_show_result(
		"SINH TỒN TRỌN VẸN 39 NGÀY",
		"Người sống sót trên đồng cỏ • Huyền thoại solo",
		"+%d xu  •  +%d Đá quý" % [reward_coins, reward_gems]
	)
	_update_hud()
	save_state()


func damage_player(amount: float, _source: Node = null) -> void:
	if not can_control() or player.is_invulnerable():
		return
	var reduced := float(amount) * 100.0 / (100.0 + float(player_defense) * 5.0)
	var final_damage := maxi(1, int(round(reduced)))
	hp -= final_damage
	player.flash_hurt()
	if _audio != null:
		_audio.play_sfx("hurt")
	_update_hp_ui()
	if hp <= 0:
		_on_player_death()


func _on_player_death() -> void:
	var loss_rate := float(_preset().get("coin_loss", 0.0))
	var lost := int(floor(float(coins) * loss_rate))
	coins = maxi(0, coins - lost)
	hp = max_hp
	mp = max_mp
	stamina = max_stamina
	_update_resource_ui()
	var town_idx := _find_zone("town")
	enter_zone(town_idx, false)
	if lost > 0:
		_toast("Bạn gục ngã và trở về Pixel Town. Mất %d xu (%.0f%%)." % [lost, loss_rate * 100.0], "#ffb09c")
	else:
		_toast("Bạn gục ngã và trở về Pixel Town. Không mất xu, đồ vẫn còn nguyên!", "#8ff0a4")
	_update_hud()
	save_state()


func _travel_to(index: int) -> void:
	if index < 0 or index >= zones_data.size():
		return
	if current_overlay != "":
		_set_overlay("")
	enter_zone(index, true)
	save_state()


# ====================================================================
#  INPUT
# ====================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not in_game:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if key == KEY_P:
			_cycle_preset()
			get_viewport().set_input_as_handled()
		elif key == KEY_C:
			_toggle_craft()
			get_viewport().set_input_as_handled()
		elif key == KEY_M:
			_toggle_map()
			get_viewport().set_input_as_handled()
		elif key == KEY_G:
			_toggle_archive()
			get_viewport().set_input_as_handled()
		elif key == KEY_Q and current_overlay == "":
			_quickslot_heal()
			get_viewport().set_input_as_handled()
		elif key == KEY_R and current_overlay == "":
			_quickslot_mana()
			get_viewport().set_input_as_handled()
		elif key == KEY_V and current_overlay == "":
			_use_antidote()
			get_viewport().set_input_as_handled()
		elif key == KEY_B and current_overlay == "":
			_use_fatigue_potion()
			get_viewport().set_input_as_handled()
		elif key == KEY_T and current_overlay == "":
			_cycle_pet()
			get_viewport().set_input_as_handled()
		elif key == KEY_N:
			_toggle_audio_mute()
			get_viewport().set_input_as_handled()
		elif key == KEY_ESCAPE:
			if current_overlay in ["craft", "map", "result", "archive"]:
				_on_close_overlay()
				get_viewport().set_input_as_handled()


# ====================================================================
#  UI HELPERS
# ====================================================================

func _panel_style(bg: Color, border: Color = Color(1, 1, 1, 0), radius: int = 10, margin: float = 12.0, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


func _mk_label(text: String, font_size: int = 18, col: Color = Color("#f4efe4")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


func _style_button(b: Button, accent: Color, font_size: int = 16) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color("#fffaf1"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color("#fff0c8"))
	b.add_theme_color_override("font_disabled_color", Color("#8f96a8"))
	b.add_theme_stylebox_override("normal", _panel_style(accent.darkened(0.44), accent.darkened(0.10), 7, 9.0, 2))
	b.add_theme_stylebox_override("hover", _panel_style(accent.darkened(0.23), accent.lightened(0.16), 7, 9.0, 2))
	b.add_theme_stylebox_override("pressed", _panel_style(accent.darkened(0.58), accent.lightened(0.08), 7, 9.0, 2))
	b.add_theme_stylebox_override("disabled", _panel_style(Color("#2a3142"), Color("#3d465b"), 7, 9.0, 1))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _mk_button(text: String, accent: Color, font_size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	_style_button(b, accent, font_size)
	return b


func _mk_icon(icon_name: String, pixels: float) -> TextureRect:
	var t := TextureRect.new()
	var path := icon_name if icon_name.begins_with("res://") else "res://assets/original/%s" % icon_name
	if ResourceLoader.exists(path):
		t.texture = load(path) as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(pixels, pixels)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _progress_style(fill: Color, back: Color, radius: int = 6) -> Dictionary:
	return {
		"background": _panel_style(back, Color(0, 0, 0, 0), radius, 0.0, 0),
		"fill": _panel_style(fill, Color(0, 0, 0, 0), radius, 0.0, 0),
	}


func _make_progressbar(minimum: Vector2, fill: Color, back: Color, radius: int = 6) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = minimum
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	var styles := _progress_style(fill, back, radius)
	bar.add_theme_stylebox_override("background", styles["background"])
	bar.add_theme_stylebox_override("fill", styles["fill"])
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


# ====================================================================
#  HUD
# ====================================================================

func _build_ui() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	hud_layer.layer = 10
	hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud_layer)
	hud_root = Control.new()
	hud_root.name = "HUD"
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_root)
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- Top-left: hero card, HP, equipment summary. ---
	var tl := PanelContainer.new()
	tl.position = Vector2(18, 16)
	tl.custom_minimum_size = Vector2(386, 0)
	tl.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.078, 0.145, 0.94), Color("#3d587c"), 11, 13.0, 1))
	hud_root.add_child(tl)
	var tl_v := VBoxContainer.new()
	tl_v.add_theme_constant_override("separation", 6)
	tl.add_child(tl_v)
	var title_row := HBoxContainer.new()
	tl_v.add_child(title_row)
	title_row.add_child(_mk_label("HIỆP SĨ ĐƠN ĐỘC", 15, Color("#ffd27a")))
	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(sp1)
	level_label = _mk_label("Cấp 1", 15, Color("#cde6ff"))
	title_row.add_child(level_label)
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 7)
	tl_v.add_child(hp_row)
	hp_row.add_child(_mk_label("HP", 14, Color("#ffdfdc")))
	hp_bar = _make_progressbar(Vector2(175, 20), Color("#4de388"), Color("#263048"), 7)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(hp_bar)
	hp_label = _mk_label("120 / 120", 14, Color("#eafff0"))
	hp_label.custom_minimum_size.x = 88
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_row.add_child(hp_label)
	var mp_row := HBoxContainer.new()
	mp_row.add_theme_constant_override("separation", 7)
	tl_v.add_child(mp_row)
	mp_row.add_child(_mk_label("MP", 13, Color("#9bdcff")))
	mp_bar = _make_progressbar(Vector2(175, 14), Color("#3fb8f5"), Color("#22364d"), 6)
	mp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_row.add_child(mp_bar)
	mp_label = _mk_label("20 / 20", 13, Color("#dff4ff"))
	mp_label.custom_minimum_size.x = 88
	mp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mp_row.add_child(mp_label)
	var stamina_row := HBoxContainer.new()
	stamina_row.add_theme_constant_override("separation", 7)
	tl_v.add_child(stamina_row)
	stamina_row.add_child(_mk_label("ST", 13, Color("#ffd892")))
	stamina_bar = _make_progressbar(Vector2(175, 14), Color("#f0ad4e"), Color("#3b3024"), 6)
	stamina_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stamina_row.add_child(stamina_bar)
	stamina_label = _mk_label("40 / 40", 13, Color("#fff0cf"))
	stamina_label.custom_minimum_size.x = 88
	stamina_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stamina_row.add_child(stamina_label)
	stats_label = _mk_label("", 14, Color("#bdcdea"))
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.custom_minimum_size.x = 350
	tl_v.add_child(stats_label)
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 7)
	tl_v.add_child(xp_row)
	xp_row.add_child(_mk_label("XP", 12, Color("#ffe17d")))
	var xp_bar := _make_progressbar(Vector2(200, 9), Color("#f2c14e"), Color("#263048"), 4)
	xp_bar.name = "XPBar"
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_row.add_child(xp_bar)
	var xp_hint := _mk_label("Lên cấp: +HP, +Công", 11, Color("#8296b8"))
	xp_row.add_child(xp_hint)

	# --- Top-centre: zone title, objective, boss bar. ---
	var tc := PanelContainer.new()
	tc.position = Vector2(414, 16)
	tc.custom_minimum_size = Vector2(382, 0)
	tc.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.078, 0.145, 0.88), Color("#395475"), 11, 10.0, 1))
	hud_root.add_child(tc)
	var tc_v := VBoxContainer.new()
	tc_v.add_theme_constant_override("separation", 3)
	tc.add_child(tc_v)
	region_label = _mk_label("Đồng Cỏ", 24, Color("#fff1c2"))
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tc_v.add_child(region_label)
	objective_label = _mk_label("", 14, Color("#cce5ff"))
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size.x = 356
	tc_v.add_child(objective_label)
	boss_title_label = _mk_label("THỦ LĨNH", 13, Color("#ffb073"))
	boss_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_title_label.visible = false
	tc_v.add_child(boss_title_label)
	boss_bar = _make_progressbar(Vector2(330, 15), Color("#ff6b4a"), Color("#402236"), 6)
	boss_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_bar.visible = false
	tc_v.add_child(boss_bar)

	# --- Top-right: wallet, gems, clickable difficulty. ---
	var tr := PanelContainer.new()
	tr.position = Vector2(810, 16)
	tr.custom_minimum_size = Vector2(324, 0)
	tr.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.078, 0.145, 0.94), Color("#755c3a"), 11, 12.0, 1))
	hud_root.add_child(tr)
	var tr_v := VBoxContainer.new()
	tr_v.add_theme_constant_override("separation", 6)
	tr.add_child(tr_v)
	var wallet_row := HBoxContainer.new()
	wallet_row.add_theme_constant_override("separation", 8)
	tr_v.add_child(wallet_row)
	wallet_row.add_child(_mk_icon("Resources-CoinGold3.png", 30))
	coin_label = _mk_label("0 xu", 17, Color("#ffe084"))
	coin_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wallet_row.add_child(coin_label)
	wallet_row.add_child(_mk_icon("Resources-Gem.png", 28))
	gem_label = _mk_label("0 đá quý", 16, Color("#a9f0ff"))
	wallet_row.add_child(gem_label)
	preset_button = _mk_button("Độ khó: Dễ [P]", Color("#55d58b"), 15)
	preset_button.custom_minimum_size = Vector2(292, 42)
	preset_button.pressed.connect(_cycle_preset)
	tr_v.add_child(preset_button)
	btn_archive = _mk_button("KHO DỮ LIỆU GỐC  [G]", Color("#7da7ff"), 13)
	btn_archive.custom_minimum_size = Vector2(292, 32)
	btn_archive.pressed.connect(_toggle_archive)
	tr_v.add_child(btn_archive)

	# --- Bottom-centre: quick healing pouch. ---
	var hot_panel := PanelContainer.new()
	hot_panel.position = Vector2(374, 548)
	hot_panel.custom_minimum_size = Vector2(404, 0)
	hot_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.078, 0.145, 0.94), Color("#4c6c8d"), 11, 9.0, 1))
	hud_root.add_child(hot_panel)
	var hot_v := VBoxContainer.new()
	hot_v.add_theme_constant_override("separation", 4)
	hot_panel.add_child(hot_v)
	var hot_title := _mk_label("TÚI NHANH  •  Q: HP • R: MP • V: giải độc • B: hồi mệt", 11, Color("#ffd27a"))
	hot_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hot_v.add_child(hot_title)
	var hot_row := HBoxContainer.new()
	hot_row.add_theme_constant_override("separation", 6)
	hot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hot_v.add_child(hot_row)
	var short_names := {"304_Apple": "Táo", "16_Potion": "Thuốc đỏ", "18_PotionBig": "Thuốc lớn"}
	for id in HEAL_ORDER:
		var item: Dictionary = items_data[id]
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(122, 46)
		slot.add_theme_stylebox_override("panel", _panel_style(Color("#1c2740"), Color("#465b7d"), 7, 5.0, 1))
		hot_row.add_child(slot)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		slot.add_child(row)
		row.add_child(_mk_icon(str(item["icon"]), 36))
		var txt := _mk_label(str(short_names.get(id, id)), 12, Color("#d7e5fa"))
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt)
		var count_l := _mk_label("×0", 15, Color("#fff2c6"))
		count_l.custom_minimum_size.x = 22
		row.add_child(count_l)
		hot_labels[id] = count_l

	# --- Bottom-right: menu buttons. ---
	var br := HBoxContainer.new()
	br.position = Vector2(792, 585)
	br.custom_minimum_size = Vector2(342, 46)
	br.add_theme_constant_override("separation", 8)
	hud_root.add_child(br)
	btn_craft = _mk_button("CHẾ TẠO  [C]", Color("#49b99a"), 15)
	btn_craft.custom_minimum_size = Vector2(160, 44)
	btn_craft.pressed.connect(_toggle_craft_from_button)
	br.add_child(btn_craft)
	btn_map = _mk_button("BẢN ĐỒ  [M]", Color("#d3994a"), 15)
	btn_map.custom_minimum_size = Vector2(160, 44)
	btn_map.pressed.connect(_toggle_map_from_button)
	br.add_child(btn_map)

	var hints := _mk_label("A/D/←/→: đi  •  Space/W: nhảy  •  Shift: lướt miễn thương (5 ST)\nJ / Chuột trái: đánh & thu hoạch  •  P: đổi độ khó  •  T: gọi/đổi pet  •  N: âm thanh", 12, Color("#d7e1f0"))
	hints.position = Vector2(18, 594)
	hints.custom_minimum_size = Vector2(345, 38)
	hints.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	hints.add_theme_constant_override("shadow_offset_x", 1)
	hints.add_theme_constant_override("shadow_offset_y", 2)
	hud_root.add_child(hints)

	toasts_box = VBoxContainer.new()
	toasts_box.position = Vector2(382, 168)
	toasts_box.custom_minimum_size = Vector2(390, 0)
	toasts_box.add_theme_constant_override("separation", 5)
	toasts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(toasts_box)

	overlay_layer = CanvasLayer.new()
	overlay_layer.name = "OverlayLayer"
	overlay_layer.layer = 20
	overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay_layer)
	_build_start_overlay()
	_build_craft_overlay()
	_build_map_overlay()
	_build_result_overlay()
	original_archive = OriginalArchiveScript.new()
	original_archive.name = "OriginalApkArchive"
	original_archive.process_mode = Node.PROCESS_MODE_ALWAYS
	original_archive.visible = false
	overlay_layer.add_child(original_archive)
	original_archive.setup(self)


func _toast(text: String, col_hex: String = "#ffffff") -> void:
	if toasts_box == null:
		return
	while toasts_box.get_child_count() >= 3:
		var old := toasts_box.get_child(0)
		toasts_box.remove_child(old)
		old.queue_free()
	var col := Color(col_hex)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.048, 0.095, 0.94), Color(col.r, col.g, col.b, 0.72), 8, 7.0, 1))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := _mk_label(text, 15, col.lightened(0.22))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 350
	panel.add_child(l)
	toasts_box.add_child(panel)
	var tw := panel.create_tween()
	tw.tween_interval(2.15)
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(panel.queue_free)


func _update_hp_ui() -> void:
	if hp_bar == null:
		return
	hp_bar.max_value = float(max_hp)
	hp_bar.value = float(clampi(hp, 0, max_hp))
	hp_label.text = "%d / %d" % [maxi(0, hp), max_hp]

func _update_resource_ui() -> void:
	if mp_bar == null or stamina_bar == null:
		return
	mp_bar.max_value = float(max_mp)
	mp_bar.value = float(clampi(mp, 0, max_mp))
	mp_label.text = "%d / %d" % [mp, max_mp]
	stamina_bar.max_value = float(max_stamina)
	stamina_bar.value = float(clampi(stamina, 0, max_stamina))
	stamina_label.text = "%d / %d" % [stamina, max_stamina]

## v0.11 AddMP/AddStamina contract for gameplay consumers: add the requested
## amount, clamp to the remake cap, report only the actual change.
func restore_mp(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := mp
	mp = clampi(mp + amount, 0, max_mp)
	var actual := mp - before
	if actual > 0:
		_update_resource_ui()
	return actual

func restore_stamina(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := stamina
	stamina = clampi(stamina + amount, 0, max_stamina)
	var actual := stamina - before
	if actual > 0:
		_update_resource_ui()
	return actual

func _status_row(code: int) -> Dictionary:
	return (statuses_data.get("statuses", {}) as Dictionary).get(str(code), {})


func _status_name(code: int) -> String:
	return str(_status_row(code).get("name", ""))


func is_status_immune(code: int) -> bool:
	## v0.13 decoded CLICBINMACM flags now actively reject matching JFKMPOPGILI status.
	if code == STATUS_POISON:
		return worn_ring_poison_immune
	if code == STATUS_FATIGUE:
		return worn_ring_fatigue_immune
	return false


func status_time(code: int) -> float:
	var status_name := _status_name(code)
	if status_name == "":
		return 0.0
	return maxf(0.0, float(status_timers.get(status_name, 0.0)))


func is_status_active(code: int) -> bool:
	return status_time(code) > 0.0


func apply_status(code: int, duration: float) -> bool:
	## Reject None/invalid, nonpositive/nonfinite durations and immune ring targets.
	var status_name := _status_name(code)
	if status_name == "" or duration <= 0.0 or not is_finite(duration) or is_status_immune(code):
		return false
	status_timers[status_name] = maxf(float(status_timers.get(status_name, 0.0)), duration)
	_update_hud()
	return true


func clear_status(status_name: String) -> bool:
	var had := float(status_timers.get(status_name, 0.0)) > 0.0
	status_timers.erase(status_name)
	_status_effect_elapsed.erase(status_name)
	if had and stats_label != null:
		_update_hud()
	return had


func use_status_remedy(item_id: String) -> bool:
	## Original Antidote/Fatigue Potion only: consume one when its matching timer is active.
	var remedy: Dictionary = (statuses_data.get("remedies", {}) as Dictionary).get(item_id, {})
	if remedy.is_empty():
		return false
	var remedy_name := str(remedy.get("name", item_id))
	if _count_item(item_id) <= 0:
		_toast("Không còn %s." % remedy_name, "#ffb09c")
		return false
	var removed: Array = []
	for raw_name in remedy.get("removes", []):
		var target := str(raw_name)
		if float(status_timers.get(target, 0.0)) > 0.0:
			status_timers.erase(target)
			_status_effect_elapsed.erase(target)
			removed.append(target)
	if removed.is_empty():
		_toast("Không có trạng thái phù hợp cho %s." % remedy_name, "#ffd27a")
		return false
	inventory[item_id] = _count_item(item_id) - 1
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	if _audio != null:
		_audio.play_sfx("potion")
	var message := "Đã giải độc • %s" % remedy_name if removed.has("Poison") else "Đã hết mệt • %s" % remedy_name
	_toast(message, "#8ff0a4")
	_update_hud()
	save_state()
	return true


func _use_antidote() -> bool:
	return use_status_remedy("50_Antidot")


func _use_fatigue_potion() -> bool:
	return use_status_remedy("51_FatiguePotion")


func _status_hud_line() -> String:
	var parts: Array = []
	for code in [STATUS_POISON, STATUS_FATIGUE, STATUS_MANA_BREAK]:
		var remaining := status_time(code)
		if remaining > 0.0:
			var short_label := {"Poison": "ĐỘC", "Fatigue": "MỆT", "ManaBreak": "KHÓA MP"}
			parts.append("%s %.1fs" % [str(short_label.get(_status_name(code), _status_name(code))), remaining])
	return "" if parts.is_empty() else "Trạng thái: " + "  •  ".join(parts)


func _tick_status_effects(delta: float) -> void:
	## Solo bridge rules, not recovered native periodic strengths. Timers only run
	## during active gameplay because _process calls this after overlay guards.
	var dt := maxf(0.0, delta)
	if dt <= 0.0 or status_timers.is_empty():
		return
	var hp_changed := false
	var mp_changed := false
	for raw_name in status_timers.keys():
		var status_name := str(raw_name)
		var before := maxf(0.0, float(status_timers.get(status_name, 0.0)))
		if before <= 0.0:
			status_timers.erase(status_name)
			_status_effect_elapsed.erase(status_name)
			continue
		var active_dt := minf(dt, before)
		var after := before - dt
		var code := -1
		var row: Dictionary = {}
		for candidate in [STATUS_POISON, STATUS_FATIGUE, STATUS_MANA_BREAK]:
			if _status_name(candidate) == status_name:
				code = candidate
				row = _status_row(candidate)
				break
		var tick_interval := float(row.get("tick_interval_seconds", 0.0))
		if tick_interval > 0.0:
			var elapsed := float(_status_effect_elapsed.get(status_name, 0.0)) + active_dt
			var ticks := int(floor(elapsed / tick_interval))
			elapsed = fmod(elapsed, tick_interval)
			if after > 0.0:
				_status_effect_elapsed[status_name] = elapsed
			var amount := maxi(0, int(row.get("tick_amount", 0))) * ticks
			if amount > 0 and code == STATUS_POISON and hp > 1:
				var old_hp := hp
				hp = maxi(1, hp - amount)
				hp_changed = hp != old_hp
			elif amount > 0 and code == STATUS_MANA_BREAK and mp > 0:
				var old_mp := mp
				mp = maxi(0, mp - amount)
				mp_changed = mp != old_mp
		if after <= 0.000001:
			status_timers.erase(status_name)
			_status_effect_elapsed.erase(status_name)
		else:
			status_timers[status_name] = after
	if hp_changed:
		_update_hp_ui()
	if mp_changed:
		_update_resource_ui()
	_update_hud()


func has_ring_property(code: int) -> bool:
	## Original CLICBINMACM numeric value on the currently worn ring.
	return worn_ring_properties.has(code)


func is_poison_immune() -> bool:
	## Recognized original PoisonImmune ring flag; status carriers are not in remake yet.
	return worn_ring_poison_immune


func is_fatigue_immune() -> bool:
	## Native metadata spells this FatigueImmue (separate from bridge Stamina).
	return worn_ring_fatigue_immune


func _ring_passive_hud_line() -> String:
	var parts: Array = []
	if worn_ring_hp_regen > 0:
		parts.append("Hồi HP +%d/nhịp" % worn_ring_hp_regen)
	if worn_ring_mp_regen > 0:
		parts.append("Hồi MP +%d/nhịp" % worn_ring_mp_regen)
	if worn_ring_poison_immune:
		parts.append("Miễn độc (cờ)")
	if worn_ring_fatigue_immune:
		parts.append("Miễn mệt (cờ)")
	return "" if parts.is_empty() else "Nhẫn: " + "  •  ".join(parts)


func _spend_attack_mana(weapon: Dictionary) -> int:
	var item_id := str(weapon.get("_id", ""))
	var row: Dictionary = (resources_data.get("weapon_mp_use", {}) as Dictionary).get(item_id, {})
	var cost := int(row.get("mp_use_raw", 0))
	if cost <= 0 or mp < cost:
		return 0
	mp -= cost
	_update_resource_ui()
	return cost

func _tick_resource_regen(delta: float) -> void:
	var interval := maxf(0.1, float((resources_data.get("bridge", {}) as Dictionary).get("regen_interval_seconds", 5.0)))
	_resource_regen_elapsed += maxf(0.0, delta)
	var changed := false
	while _resource_regen_elapsed >= interval:
		_resource_regen_elapsed -= interval
		# v0.13 solo bridge: HPRegen/MPRegen are decoded original properties,
		# while these pulse amounts are explicit remake choices. A defeated
		# actor at0 HP is not revived by a regeneration ring.
		if worn_ring_hp_regen > 0 and hp > 0 and hp < max_hp:
			hp = mini(max_hp, hp + worn_ring_hp_regen)
			changed = true
		if mp < max_mp:
			# Generic bridge +1; each decoded MPRegen property adds +1 more.
			mp = mini(max_mp, mp + 1 + worn_ring_mp_regen)
			changed = true
		if stamina < max_stamina and not is_status_active(STATUS_FATIGUE):
			stamina = mini(max_stamina, stamina + 1)
			changed = true
	if changed:
		_update_hp_ui()
		_update_resource_ui()


func _update_hud() -> void:
	if hp_bar == null:
		return
	_update_hp_ui()
	_update_resource_ui()
	if level_label != null:
		level_label.text = "Cấp %d  •  %d XP" % [level, xp]
		var xp_bar := hud_root.find_child("XPBar", true, false) as ProgressBar
		if xp_bar != null:
			xp_bar.max_value = float(xp_to_next())
			xp_bar.value = float(clampi(xp, 0, xp_to_next()))
	coin_label.text = "%d xu" % coins
	gem_label.text = "%d đá quý" % _count_item("122_Gem")
	hot_labels["304_Apple"].text = "×%d" % _count_item("304_Apple")
	hot_labels["16_Potion"].text = "×%d" % _count_item("16_Potion")
	hot_labels["18_PotionBig"].text = "×%d" % _count_item("18_PotionBig")
	var w_id := str(equipped.get("weapon", {}).get("_id", ""))
	var w_name := str(equipped.get("weapon", {}).get("name", "Tay không"))
	var a_id := str(equipped.get("armor", {}).get("_id", ""))
	var a_name := str(equipped.get("armor", {}).get("name", "Không giáp"))
	var r_name := str(equipped.get("ring", {}).get("name", "Không có"))
	var h_name := str(equipped.get("hat", {}).get("name", "Không có"))
	var s_name := str(equipped.get("shield", {}).get("name", "Không có"))
	var passive_line := _ring_passive_hud_line()
	if passive_line != "":
		passive_line = "\n" + passive_line
	var status_line := _status_hud_line()
	if status_line != "":
		status_line = "\n" + status_line
	stats_label.text = "%s  •  Giáp %d  •  Vũ khí: %s\nGiáp: %s  •  Nhẫn: %s\nMũ: %s  •  Khiên: %s\nPet: %s%s%s" % [_damage_hud_text(), player_defense, w_name, a_name, r_name, h_name, s_name, _pet_status_text(), passive_line, status_line]
	_refresh_preset_ui()
	_update_header()


func _refresh_preset_ui() -> void:
	if preset_button != null and presets_data.has(preset_id):
		var p: Dictionary = presets_data[preset_id]
		preset_button.text = "Độ khó: %s  [P]" % str(p["name"])
		preset_button.add_theme_color_override("font_color", Color(str(p["color"])))
	if start_preset_buttons != null:
		for id in start_preset_buttons:
			var b: Button = start_preset_buttons[id]
			var pp: Dictionary = presets_data[id]
			_style_button(b, Color(str(pp["color"])) if id == preset_id else Color("#61748f"), 16)
			b.text = "%s%s\n%s" % ["● " if id == preset_id else "", str(pp["name"]).to_upper(), str(pp["tag"])]
	if start_preset_desc != null and presets_data.has(preset_id):
		var sel: Dictionary = presets_data[preset_id]
		start_preset_desc.text = str(sel["desc"])


func _refresh_start_overlay() -> void:
	_refresh_preset_ui()
	if start_status_label == null:
		return
	var zi := _find_zone(saved_zone_id)
	var zname := "Đồng Cỏ"
	if zi >= 0:
		zname = str(zones_data[zi]["name_vi"])
	if _loaded_from_save:
		start_status_label.text = "Tiến độ đã lưu: Cấp %d  •  %d xu  •  %d đá quý  •  Vùng: %s" % [level, coins, _count_item("122_Gem"), zname]
	else:
		start_status_label.text = "Hành trình mới: Kiếm Gỗ + 2 Táo  •  Sẵn sàng phiêu lưu một mình"


func _update_header() -> void:
	if zone.is_empty() or region_label == null:
		return
	region_label.text = _zone_display_name(current_zone_index)
	var kind := str(zone["kind"])
	match kind:
		"town":
			objective_label.text = "Vùng an toàn  •  Tự hồi HP  •  Mở C để chế tạo, M để chọn vùng"
		"explore":
			var goal := int(zone.get("kills_for_boss", 8))
			var boss_time := float(zone.get("boss_time", 55.0))
			if _boss_alive():
				objective_label.text = "Hạ Thủ Lĩnh để hoàn thành vùng!  •  Còn %d quái phụ" % enemies.size()
			elif boss_spawned:
				objective_label.text = "Trùm đã bị đánh bại  •  Tiếp tục khám phá hoặc mở M để đi vùng khác"
			else:
				var remaining := maxi(0, int(ceil(boss_time - zone_time)))
				objective_label.text = "Khám phá  •  Quái %d/%d  •  Trùm xuất hiện sau tối đa %ds" % [mini(session_kills, goal), goal, remaining]
		"arena":
			if _boss_alive():
				objective_label.text = "Hạ Thủ Lĩnh để chiến thắng đấu trường!"
			elif boss_spawned:
				objective_label.text = "Đấu trường đã sạch quái."
			else:
				var left := maxi(0, int(ceil(float(zone.get("boss_time", 35.0)) - zone_time)))
				objective_label.text = "Sống sót qua %d đợt  •  Thủ lĩnh xuất hiện sau %ds" % [wave_index, left]
		"survival":
			var total_days := int(zone.get("days_to_win", 39))
			if survival_completed:
				objective_label.text = "Đã sống sót trọn vẹn %d ngày!  •  Tự do càn quét hoặc mở M để đi vùng khác" % total_days
			else:
				objective_label.text = "Ngày %d/%d  •  Còn %ds  •  Hạ trùm vùng không bắt buộc" % [day, total_days, int(ceil(day_timer))]
	var alive := _boss_alive()
	boss_bar.visible = alive
	boss_title_label.visible = alive
	if alive:
		boss_title_label.text = str(boss_enemy.display_name).to_upper() + "  •  %d / %d HP" % [int(ceil(boss_enemy.hp)), int(boss_enemy.max_hp)]
		boss_bar.max_value = float(boss_enemy.max_hp)
		boss_bar.value = float(max(0.0, boss_enemy.hp))


# ====================================================================
#  OVERLAYS: START, CRAFTING, WORLD MAP, VICTORY
# ====================================================================

func _make_overlay_root(dim_alpha: float) -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.018, 0.028, 0.063, dim_alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	return root


func _build_start_overlay() -> void:
	# Original key art: NewBG @591 and the PIXEL SURVIVAL 2 logo Title @731,
	# both exported untouched from the APK. The compact controls sit below the
	# characters so the source artwork stays visible.
	start_overlay = _make_overlay_root(0.0)
	var bg := TextureRect.new()
	bg.name = "OriginalNewBG"
	bg.texture = load("res://assets/extracted/ui/NewBG.png") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.position = Vector2.ZERO
	bg.size = Vector2(1152, 648)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_overlay.add_child(bg)
	start_overlay.move_child(bg, 0)
	var logo := TextureRect.new()
	logo.name = "OriginalTitleLogo"
	logo.texture = load("res://assets/extracted/ui/Title.png") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(338, 12)
	logo.size = Vector2(476, 222)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_overlay.add_child(logo)
	var panel := PanelContainer.new()
	panel.position = Vector2(148, 430)
	panel.size = Vector2(856, 202)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.040, 0.060, 0.112, 0.94), Color("#d6a84f"), 15, 9.0, 2))
	start_overlay.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	var choose := _mk_label("CHỌN ĐỘ KHÓ  •  đổi bất cứ lúc nào bằng [P]  •  bản solo dùng tilemap gốc từ APK", 13, Color("#ffd27a"))
	choose.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(choose)
	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 10)
	preset_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(preset_row)
	for id in PRESET_ORDER:
		var pp: Dictionary = presets_data[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(268, 52)
		b.pressed.connect(_on_preset_picked.bind(id))
		preset_row.add_child(b)
		start_preset_buttons[id] = b
	start_preset_desc = _mk_label("", 14, Color("#dfe9f7"))
	start_preset_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_preset_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	start_preset_desc.custom_minimum_size = Vector2(820, 20)
	v.add_child(start_preset_desc)
	start_status_label = _mk_label("", 13, Color("#9fe4c2"))
	start_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(start_status_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(actions)
	var start_btn := _mk_button("BẮT ĐẦU HÀNH TRÌNH  →", Color("#f29d4b"), 18)
	start_btn.custom_minimum_size = Vector2(470, 44)
	start_btn.pressed.connect(_on_start_pressed)
	actions.add_child(start_btn)
	var new_btn := _mk_button("CHƠI MỚI", Color("#7689a8"), 15)
	new_btn.custom_minimum_size = Vector2(190, 44)
	new_btn.pressed.connect(_on_new_game_pressed)
	actions.add_child(new_btn)


func _build_craft_overlay() -> void:
	craft_overlay = _make_overlay_root(0.76)
	var panel := PanelContainer.new()
	panel.position = Vector2(86, 24)
	panel.size = Vector2(980, 600)
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#111b2e"), Color("#52a999"), 16, 18.0, 2))
	craft_overlay.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(_mk_label("XƯỞNG CHẾ TẠO & TÚI ĐỒ", 26, Color("#9ff0d1")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close_btn := _mk_button("ĐÓNG  [C]", Color("#7186a6"), 14)
	close_btn.custom_minimum_size = Vector2(122, 38)
	close_btn.pressed.connect(_on_close_overlay)
	head.add_child(close_btn)
	equip_label = _mk_label("", 14, Color("#ffe2a3"))
	equip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(equip_label)
	craft_feedback_label = _mk_label("Chọn một công thức bên phải. Trang bị mới tự động được mặc.", 13, Color("#9db2cf"))
	v.add_child(craft_feedback_label)
	craft_queue_box = VBoxContainer.new()
	craft_queue_box.visible = false
	craft_queue_box.add_theme_constant_override("separation", 2)
	v.add_child(craft_queue_box)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	v.add_child(content)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 248
	left.add_theme_constant_override("separation", 5)
	content.add_child(left)
	left.add_child(_mk_label("TÚI ĐỒ", 16, Color("#8ed8ff")))
	var inv_scroll := ScrollContainer.new()
	inv_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(inv_scroll)
	inv_box = VBoxContainer.new()
	inv_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_box.add_theme_constant_override("separation", 5)
	inv_scroll.add_child(inv_box)
	var divider := ColorRect.new()
	divider.custom_minimum_size.x = 2
	divider.color = Color("#2e425f")
	content.add_child(divider)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	content.add_child(right)
	right.add_child(_mk_label("CÔNG THỨC  •  giá đã điều chỉnh theo độ khó", 16, Color("#8ed8ff")))
	var recipe_scroll := ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(recipe_scroll)
	recipe_box = VBoxContainer.new()
	recipe_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_box.add_theme_constant_override("separation", 5)
	recipe_scroll.add_child(recipe_box)


func _build_map_overlay() -> void:
	map_overlay = _make_overlay_root(0.82)
	var panel := PanelContainer.new()
	panel.position = Vector2(76, 22)
	panel.size = Vector2(1000, 604)
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#101a2e"), Color("#b58a50"), 16, 18.0, 2))
	map_overlay.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(_mk_label("BẢN ĐỒ HÀNH TRÌNH  •  24 VÙNG", 26, Color("#ffe08a")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close_btn := _mk_button("ĐÓNG  [M]", Color("#7186a6"), 14)
	close_btn.custom_minimum_size = Vector2(122, 38)
	close_btn.pressed.connect(_on_close_overlay)
	head.add_child(close_btn)
	var info := _mk_label("1 thị trấn  •  14 khám phá  •  8 đấu trường  •  1 sinh tồn.  Ảnh thu nhỏ: zoneImage gốc  •  Địa hình trong game: 24 Tilemap gốc trích từ level1.", 13, Color("#b9cae2"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	map_rows_box = VBoxContainer.new()
	map_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_rows_box.add_theme_constant_override("separation", 4)
	scroll.add_child(map_rows_box)


func _build_result_overlay() -> void:
	result_overlay = _make_overlay_root(0.78)
	var panel := PanelContainer.new()
	panel.position = Vector2(214, 136)
	panel.size = Vector2(724, 376)
	panel.add_theme_stylebox_override("panel", _panel_style(Color("#131d31"), Color("#ffc65c"), 16, 24.0, 2))
	result_overlay.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 13)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	var ribbon := _mk_label("★  CHIẾN CÔNG SOLO  ★", 15, Color("#ffc65c"))
	ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ribbon)
	result_title = _mk_label("", 31, Color("#fff0bd"))
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(result_title)
	result_subtitle = _mk_label("", 17, Color("#c8ddf5"))
	result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(result_subtitle)
	result_rewards = _mk_label("", 22, Color("#8ff0a4"))
	result_rewards.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_rewards.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(result_rewards)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	v.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var cont := _mk_button("TIẾP TỤC KHÁM PHÁ", Color("#3fc995"), 17)
	cont.custom_minimum_size = Vector2(250, 52)
	cont.pressed.connect(_on_result_continue)
	row.add_child(cont)
	var town := _mk_button("VỀ PIXEL TOWN", Color("#d3994a"), 17)
	town.custom_minimum_size = Vector2(220, 52)
	town.pressed.connect(_on_result_town)
	row.add_child(town)


# ====================================================================
#  OVERLAY / BUTTON HANDLERS
# ====================================================================

func _set_overlay(overlay_name: String) -> void:
	current_overlay = overlay_name
	start_overlay.visible = overlay_name == "start"
	craft_overlay.visible = overlay_name == "craft"
	map_overlay.visible = overlay_name == "map"
	result_overlay.visible = overlay_name == "result"
	if original_archive != null:
		original_archive.visible = overlay_name == "archive"
		if overlay_name != "archive":
			original_archive.stop_audio()
	if _audio != null:
		_audio.pause_music(overlay_name == "archive")
	hud_root.visible = overlay_name != "start"
	get_tree().paused = overlay_name != ""


func _on_preset_picked(id: String) -> void:
	_set_preset(id, false)
	_refresh_preset_ui()
	_refresh_start_overlay()


func _on_start_pressed() -> void:
	in_game = true
	_loaded_from_save = true
	_set_overlay("")
	_sync_zone_music()
	var p: Dictionary = presets_data[preset_id]
	_toast("Chào mừng, Hiệp sĩ đơn độc! Độ khó: %s • %s" % [str(p["name"]), str(p["tag"])], str(p["color"]))
	_update_hud()
	save_state()


func _on_new_game_pressed() -> void:
	inventory = _default_inventory()
	preset_id = "easy"
	coins = 0
	xp = 0
	level = 1
	kills = 0
	total_kills = 0
	cleared = {}
	saved_hp = -1
	saved_mp = -1
	saved_stamina = -1
	_resource_regen_elapsed = 0.0
	status_timers = {}
	_status_effect_elapsed = {}
	craft_queue = []
	_next_craft_uid = 1
	active_pet_id = ""
	_craft_queue_ui_second = -1
	_loaded_from_save = false
	_recalc_stats(true)
	enter_zone(_find_zone("grasslands"), false)
	_refresh_preset_ui()
	_refresh_start_overlay()


func _on_close_overlay() -> void:
	if current_overlay in ["craft", "map", "result", "archive"]:
		_set_overlay("")
		if in_game:
			save_state()


func _toggle_craft_from_button() -> void:
	_toggle_craft()


func _toggle_map_from_button() -> void:
	_toggle_map()


func _toggle_craft() -> void:
	if not in_game:
		return
	if current_overlay == "craft":
		_on_close_overlay()
		return
	if current_overlay in ["start", "result"]:
		return
	_refresh_craft_ui()
	craft_feedback_label.text = "Chọn một công thức bên phải. Trang bị mới tự động được mặc."
	craft_feedback_label.add_theme_color_override("font_color", Color("#9db2cf"))
	_set_overlay("craft")


func _toggle_map() -> void:
	if not in_game:
		return
	if current_overlay == "map":
		_on_close_overlay()
		return
	if current_overlay in ["start", "result"]:
		return
	_refresh_map_overlay()
	_set_overlay("map")


func _toggle_archive() -> void:
	if not in_game:
		return
	if current_overlay == "archive":
		_on_close_overlay()
		return
	if current_overlay in ["start", "result"]:
		return
	original_archive.on_open()
	_set_overlay("archive")


func _on_result_continue() -> void:
	_set_overlay("")
	if in_game:
		save_state()


func _on_result_town() -> void:
	_travel_to(_find_zone("town"))


func _show_result(title_text: String, subtitle_text: String, rewards_text: String) -> void:
	result_title.text = title_text
	result_subtitle.text = subtitle_text
	result_rewards.text = rewards_text
	_set_overlay("result")


func _refresh_craft_queue_ui(now: float = NAN) -> void:
	if craft_queue_box == null:
		return
	if is_nan(now):
		now = _now_epoch()
	_clear_children(craft_queue_box)
	craft_queue_box.visible = not craft_queue.is_empty()
	if craft_queue.is_empty():
		return
	craft_queue_box.add_child(_mk_label("HÀNG ĐỢI • %d công thức có thời gian gốc" % craft_queue.size(), 13, Color("#8ed8ff")))
	var shown := 0
	for job in craft_queue:
		if shown >= 4:
			craft_queue_box.add_child(_mk_label("… và %d mục đang chờ khác." % (craft_queue.size() - shown), 12, Color("#a9c0dd")))
			break
		var recipe := _recipe_by_id(str(job.get("recipe_id", "")))
		if recipe.is_empty():
			continue
		var result_id := str(recipe["result"])
		var remain := maxi(0, int(ceil(float(job.get("ready_at", now)) - now)))
		var line := _mk_label("ĐANG LÀM  %s ×%d  •  còn %02d:%02d:%02d" % [str(items_data[result_id]["name"]), int(recipe.get("qty", 1)), remain / 3600, (remain % 3600) / 60, remain % 60], 12, Color("#ffe2a3"))
		craft_queue_box.add_child(line)
		shown += 1
	_craft_queue_ui_second = int(now)


func _refresh_craft_ui() -> void:
	if craft_overlay == null:
		return
	var w_name := str(equipped.get("weapon", {}).get("name", "Tay không"))
	var a_name := str(equipped.get("armor", {}).get("name", "Không giáp"))
	var axe_name := str(equipped.get("axe", {}).get("name", "Tay không"))
	var pick_name := str(equipped.get("pick", {}).get("name", "Tay không"))
	var p: Dictionary = _preset()
	equip_label.text = "%s  •  Giáp %d  •  %s  •  Rìu: %s  •  Cuốc: %s\nHệ số chi phí chế tạo: ×%.2f  •  Tỷ lệ rơi: ×%.2f  •  Máu quái: ×%.2f  •  Sát thương quái: ×%.2f" % [_damage_hud_text(), player_defense, w_name, axe_name, pick_name, float(p["craft_cost"]), float(p["drop_rate"]), float(p["enemy_hp"]), float(p["enemy_damage"])]
	_clear_children(inv_box)
	_clear_children(recipe_box)

	var any_item := false
	for id in items_data:
		var count := _count_item(str(id))
		if count <= 0:
			continue
		any_item = true
		var it: Dictionary = items_data[id]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _panel_style(Color("#19263d"), Color("#304764"), 6, 5.0, 1))
		inv_box.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		row.add_child(h)
		h.add_child(_mk_icon(str(it["icon"]), 34))
		var name_l := _mk_label("%s  ×%d" % [str(it["name"]), count], 14, Color("#eaf1ff"))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(name_l)
	if not any_item:
		inv_box.add_child(_mk_label("Túi đang trống.", 14, Color("#8da2bf")))

	for recipe in recipes_data:
		recipe_box.add_child(_make_recipe_row(recipe))
	_refresh_craft_queue_ui()


func _make_recipe_row(recipe: Dictionary) -> PanelContainer:
	var rid := str(recipe["id"])
	var result_id := str(recipe["result"])
	var result_item: Dictionary = items_data[result_id]
	var can := _can_craft(recipe)
	var owned := _equipment_owned(result_id)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _panel_style(Color("#18253b"), Color("#36516f") if not can else Color("#4a9c87"), 7, 6.0, 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	h.add_child(_mk_icon(str(result_item["icon"]), 42))
	var text_v := VBoxContainer.new()
	text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_v.add_theme_constant_override("separation", 1)
	h.add_child(text_v)
	var title := _mk_label(str(result_item["name"]), 15, Color("#fff0c9") if can else Color("#d5deee"))
	text_v.add_child(title)
	var cost := _adjusted_cost(recipe)
	var parts: Array = []
	for id in cost:
		var have := _count_item(str(id))
		var mark := "✓" if have >= int(cost[id]) else "✗"
		parts.append("%s %d (có %d)%s" % [str(items_data[id]["name"]), int(cost[id]), have, "" if mark == "✓" else " ✗"])
	# A missing-item cross is appended only once per insufficient ingredient line.
	var cost_text := " • ".join(parts)
	var desc := _mk_label("%s\n%s" % [str(recipe.get("note", "")), cost_text], 12, Color("#a9c0dd"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 350
	text_v.add_child(desc)
	var btn_text := "CHẾ TẠO"
	var accent := Color("#42c894")
	if owned:
		btn_text = "ĐÃ CÓ"
		accent = Color("#7186a6")
	elif not can:
		btn_text = "THIẾU ĐỒ"
		accent = Color("#7186a6")
	var b := _mk_button(btn_text, accent, 13)
	b.custom_minimum_size = Vector2(112, 40)
	b.disabled = not can
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_craft.bind(rid))
	h.add_child(b)
	return row


func _refresh_map_overlay() -> void:
	if map_rows_box == null:
		return
	_clear_children(map_rows_box)
	var kind_order := ["town", "explore", "arena", "survival"]
	var section_names := {"town": "THỊ TRẤN & NGHỈ NGƠI", "explore": "KHÁM PHÁ PHIÊU LƯU", "arena": "ĐẤU TRƯỜNG", "survival": "SINH TỒN"}
	var kind_colors := {"town": Color("#ffd27a"), "explore": Color("#78e0aa"), "arena": Color("#ff9c7d"), "survival": Color("#8ed8ff")}
	var kind_short := {"town": "THỊ TRẤN", "explore": "KHÁM PHÁ", "arena": "ARENA", "survival": "SINH TỒN"}
	for kind in kind_order:
		var in_kind: Array = []
		for i in range(zones_data.size()):
			if str(zones_data[i]["kind"]) == kind:
				in_kind.append(i)
		if in_kind.is_empty():
			continue
		var header := _mk_label("%s  •  %d vùng" % [str(section_names[kind]), in_kind.size()], 15, kind_colors[kind])
		map_rows_box.add_child(header)
		for idx in in_kind:
			var z: Dictionary = zones_data[idx]
			var is_current: bool = idx == current_zone_index
			var done: bool = cleared.has(str(z["id"])) or (kind == "survival" and cleared.has("survival39"))
			var row_panel := PanelContainer.new()
			row_panel.add_theme_stylebox_override("panel", _panel_style(Color("#17243a") if not is_current else Color("#1e3148"), Color("#3a5677") if not is_current else kind_colors[kind], 7, 6.0, 1))
			map_rows_box.add_child(row_panel)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			row_panel.add_child(h)
			var thumb := TextureRect.new()
			var preview_path := "res://assets/extracted/previews/%s.png" % str(z["id"])
			if ResourceLoader.exists(preview_path):
				thumb.texture = load(preview_path) as Texture2D
			thumb.custom_minimum_size = Vector2(78, 52)
			thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			h.add_child(thumb)
			var tag := _mk_label(str(kind_short[kind]), 12, kind_colors[kind])
			tag.custom_minimum_size.x = 92
			h.add_child(tag)
			var ni := _zone_index_by_source(int(z["source_zone_id"]))
			var name_l := _mk_label(("★ " if done else "") + _zone_display_name(int(idx)), 16, Color("#fff0c9"))
			name_l.custom_minimum_size.x = 240
			h.add_child(name_l)
			var en_l := _mk_label(str(z["name_en"]), 12, Color("#8da8c9"))
			en_l.custom_minimum_size.x = 190
			en_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			en_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			h.add_child(en_l)
			var detail := "An toàn"
			if kind == "explore":
				detail = "Bậc %d  •  Boss sau tối đa %ds" % [int(z["tier"]), int(z.get("boss_time", 55))]
			elif kind == "arena":
				detail = "Bậc %d  •  Hạ trùm" % int(z["tier"])
			elif kind == "survival":
				detail = "39 ngày  •  Mốc thưởng 10/20/30"
			var meta := _mk_label(detail, 13, Color("#a9c0dd"))
			meta.custom_minimum_size.x = 225
			h.add_child(meta)
			var go := _mk_button("ĐANG Ở" if is_current else "ĐI  →", kind_colors[kind], 13)
			go.custom_minimum_size = Vector2(94, 34)
			go.disabled = is_current
			go.pressed.connect(_travel_to.bind(idx))
			h.add_child(go)
