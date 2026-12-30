class_name GameData
extends RefCounted
## Loads the data-driven remake tables. JSON is kept outside scripts so balance
## can be edited without touching gameplay code.

static var _cache: Dictionary = {}


static func read(name: String) -> Variant:
	if _cache.has(name):
		return _cache[name]
	var path := "res://data/%s" % name
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Không mở được dữ liệu: %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("JSON không hợp lệ: %s" % path)
	return parsed


static func items() -> Dictionary:
	## v0.4: 1.003 original ItemAsset definitions, classified by native getters.
	return read("runtime_items_original.json")


static func recipes() -> Array:
	## 218 original ReceipesAsset entries; solo discounts/timing remain mod layers.
	return read("runtime_recipes_original.json")

static func egg_hatches() -> Dictionary:
	## v0.7: fifteen original ItemAsset.hatchList drop lists, resolved to ItemAsset IDs.
	return read("runtime_egg_hatches_original.json").get("hatches", {})

static func pets() -> Dictionary:
	## v0.8: original pet item -> petAsset -> UnitAsset stats and decoded behavior flags.
	return read("runtime_pets_original.json").get("pets", {})

static func resources() -> Dictionary:
	## v0.11: raw race/armor resource inputs plus explicit remake bridge rules.
	return read("runtime_player_resources_original.json")

static func accessories() -> Dictionary:
	## v0.12: original Ring/Hat/Shield raw bonuses for the three worn slots.
	return read("runtime_accessories_original.json").get("items", {})


static func ring_passives() -> Dictionary:
	## v0.13: decoded CLICBINMACM properties for all original67 rings plus bridge rules.
	return read("runtime_ring_passives_original.json")


static func statuses() -> Dictionary:
	## v0.14: JFKMPOPGILI identities, original two remedies, and explicit bridge rules.
	return read("runtime_statuses_original.json")


static func consumables() -> Dictionary:
	## v0.15: all21 original Food type6 assets, raw HP/energy components and bridge.
	return read("runtime_consumables_original.json")


static func magic_weapons() -> Dictionary:
	## v0.16: native get_WeaponDmgM operands, raw offensive magic weapons and worn bonus rows.
	return read("runtime_magic_weapons_original.json")


static func projectiles() -> Dictionary:
	## v0.17: raw ItemAsset.ammo/ammoLookup links and projectile sprite/tuning fields.
	return read("runtime_projectiles_original.json")


static func staff_projectiles() -> Dictionary:
	## v0.18: nine offensive staff/wand raw ammo links; Healing/IronFist stay legacy.
	return read("runtime_staff_projectiles_original.json")


static func weapon_knockback() -> Dictionary:
	## v0.20: raw ItemAsset.knockbackMultiplier for all202 native Weapon assets.
	return read("runtime_weapon_knockback_original.json")


static func healing_staffs() -> Dictionary:
	## v0.21: seven raw castMagic Healing Staffs plus an explicit provisional potency bridge.
	return read("runtime_healing_staffs_original.json")


static func weapon_crit() -> Dictionary:
	## v0.24: raw ItemAsset._weaponCrit catalog, eligibility telemetry only.
	return read("runtime_weapon_crit_original.json")


static func enemies() -> Dictionary:
	return read("enemies.json")


static func zones() -> Array:
	return read("zones.json")


static func presets() -> Dictionary:
	return read("presets.json")


static func terrain() -> Dictionary:
	return read("terrain.json")

static func originals() -> Dictionary:
	## Canonical APK 1.99969 catalogs. These are kept separate from the older
	## solo-remake balance tables until each gameplay system is ported to them.
	return {
		"items_full": read("ps2/items_full.json"),
		"units_full": read("ps2/units_full.json"),
		"crafting_original": read("ps2/crafting_original.json"),
		"plant_recipes": read("ps2/plant_recipes.json"),
		"combine_recipes": read("ps2/combine_recipes.json"),
		"quests_original": read("ps2/quests_original.json"),
		"races_original": read("ps2/races_original.json"),
		"spawn_lists": read("ps2/spawn_lists.json"),
		"drop_lists": read("ps2/drop_lists.json"),
		"zones_original": read("ps2/zones_original.json"),
		"iap_original": read("ps2/iap_original.json"),
		"pet_components": read("ps2/pet_components.json"),
		"teleporters": read("ps2/teleporters.json"),
		"audio_manifest": read("ps2/audio_manifest.json"),
	}

static func original_localization(lang: String = "en") -> Dictionary:
	return read("ps2/localization/%s.json" % lang)
