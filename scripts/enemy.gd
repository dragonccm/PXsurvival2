class_name EnemyUnit
extends Node2D
## Lightweight deterministic enemy actor. Ground units walk toward the player;
## flyers hover at head height. Every number comes from data + difficulty preset.

signal defeated(enemy: EnemyUnit)

var main: Node
var target: Node2D
var enemy_key := ""
var display_name := ""
var is_boss := false
var hp := 20.0
var max_hp := 20.0
var damage := 5.0
var speed := 80.0
var flying := false
var dead := false
var reward_xp := 10
var reward_coins := 3
var reward_gems := 0
var drop_id := ""
var drop_chance := 0.0
var attack_cd := 0.0
var hit_flash := 0.0
var knockback := 0.0
var phase := 0.0
var age := 0.0
var base_y := 470.0
var _hover_y := 345.0
var _half_h := 32.0
var _spawn_surface_y := -1.0
var _scale_factor := 2.4
var _attack_reach := 44.0
var _top_offset := 32.0
var _frames: Array[Texture2D] = []
var _sprite: Sprite2D
var _bar_width := 48.0


func setup(key: String, cfg: Dictionary, tier: int, preset: Dictionary, power: Dictionary, player_node: Node2D, owner_main: Node, boss_mode: bool = false) -> void:
	main = owner_main
	target = player_node
	enemy_key = key
	is_boss = boss_mode
	display_name = "Thủ Lĩnh " + str(cfg.get("name", "Cổ Đại")) if is_boss else str(cfg.get("name", key))
	flying = bool(cfg.get("flying", false))
	for f in cfg.get("frames", []):
		var tex := load("res://assets/original/%s" % str(f)) as Texture2D
		if tex != null:
			_frames.append(tex)
	_scale_factor = float(cfg.get("scale", 2.4))
	_sprite = Sprite2D.new()
	_sprite.texture = _frames[0]
	_sprite.scale = Vector2(_scale_factor, _scale_factor)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tint := str(cfg.get("tint", "ffffff"))
	if tint != "" and tint != "ffffff":
		_sprite.modulate = Color("#" + tint.trim_prefix("#"))
	if is_boss:
		_sprite.modulate = _sprite.modulate.lerp(Color("#ffd6c9"), 0.24)
	add_child(_sprite)
	_top_offset = float(_sprite.texture.get_height()) * _scale_factor * 0.5 + 12.0
	_bar_width = 104.0 if is_boss else 48.0

	var hp_power := float(power.get("hp", 1.0))
	var dmg_power := float(power.get("damage", 1.0))
	var tier_hp := 1.0 + 0.32 * float(maxi(0, tier - 1))
	var tier_dmg := 1.0 + 0.20 * float(maxi(0, tier - 1))
	max_hp = round(float(cfg.get("hp", 30)) * tier_hp * float(preset.get("enemy_hp", 1.0)) * hp_power)
	hp = max_hp
	damage = maxf(1.0, round(float(cfg.get("damage", 6)) * tier_dmg * float(preset.get("enemy_damage", 1.0)) * dmg_power))
	speed = float(cfg.get("speed", 80)) * (1.0 + 0.035 * float(maxi(0, tier - 1)))
	reward_xp = int(round(float(cfg.get("xp", 10)) * (1.0 + 0.22 * float(maxi(0, tier - 1))) * float(preset.get("xp_rate", 1.0))))
	var coin_range: Array = cfg.get("coins", [1, 3])
	reward_coins = int(round(float(randi_range(int(coin_range[0]), int(coin_range[1]))) * float(preset.get("coin_rate", 1.0))))
	drop_id = str(cfg.get("drop", ""))
	if drop_id != "":
		drop_chance = (0.26 if drop_id == "122_Gem" else 0.38) * float(preset.get("drop_rate", 1.0))
	if is_boss:
		reward_gems = 2
		reward_coins += 30 + tier * 8
		drop_id = "122_Gem"
	_attack_reach = 76.0 if is_boss else 43.0
	phase = randf() * TAU
	set_process(true)


func set_spawn_surface(surface_y: float) -> void:
	_spawn_surface_y = surface_y


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 4
	var half_h := float(_sprite.texture.get_height()) * _scale_factor * 0.5
	_half_h = half_h
	if flying:
		_hover_y = target.position.y - 142.0 + randf_range(-28.0, 28.0)
		position.y = _hover_y
	else:
		var surface_y := _spawn_surface_y
		if surface_y < 0.0:
			surface_y = main.floor_surface_below(position.x, target.position.y)
		base_y = surface_y - half_h
		position.y = base_y
	queue_redraw()


func take_damage(amount: float, from_dir: int, knockback_scale: float = 1.0) -> float:
	if dead:
		return 0.0
	hp -= maxf(1.0, amount)
	hit_flash = 0.14
	# v0.19 bridge: melee callers keep the prior impulse (default scale1).
	# Ammo-linked shots pass their raw ItemAsset.knockbackMultiplier here;0
	# means no impulse, rather than the old unconditional melee knockback.
	var impulse := float(from_dir if from_dir != 0 else 1) * (145.0 if not is_boss else 55.0) * maxf(0.0, knockback_scale)
	knockback += impulse
	queue_redraw()
	if hp <= 0.0:
		_die()
	return impulse


func _die() -> void:
	if dead:
		return
	dead = true
	defeated.emit(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if dead or target == null or not is_instance_valid(target) or main == null:
		return
	age += delta
	attack_cd = maxf(0.0, attack_cd - delta)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		if _sprite != null:
			_sprite.self_modulate = Color(2.1, 2.0, 1.85, 1.0) if hit_flash > 0.0 else Color.WHITE
	if not main.can_control():
		return

	var dx := target.position.x - position.x
	var dy := target.position.y - position.y
	var dir := 1.0 if dx >= 0.0 else -1.0
	if absf(dx) > _attack_reach:
		position.x += dir * speed * delta
	else:
		position.x += dir * speed * delta if absf(dx) > _attack_reach * 0.72 else 0.0

	# Player sword knockback is a small impulse, not a physics collision.
	if absf(knockback) > 0.5:
		position.x += knockback * delta
		knockback = move_toward(knockback, 0.0, 680.0 * delta)

	position.x = clampf(position.x, 34.0, main.world_width - 34.0)
	if flying:
		position.y = _hover_y + sin(age * 3.2 + phase) * 16.0
	else:
		# Follow the original Tilemap surface under our feet. This lightweight
		# terrain following keeps ground enemies visually planted on the real
		# pixel-art platforms in the solo remake.
		var feet_y := base_y + _half_h
		var surface_y: float = main.floor_surface_below(position.x, feet_y - 2.0)
		base_y = surface_y - _half_h
		position.y = base_y

	# Face travel/target direction. Root frame _0/1 alternate as a cheap 2-frame
	# pixel animation, which is enough for these small sprites and deterministic.
	if _sprite != null:
		_sprite.flip_h = dir < 0.0
		if _frames.size() > 1 and int(age * 5.0 + phase) % 2 == 1:
			_sprite.texture = _frames[1]
		else:
			_sprite.texture = _frames[0]

	if absf(dx) <= _attack_reach + 5.0 and absf(dy) <= 150.0 and attack_cd <= 0.0:
		attack_cd = 1.05 if not is_boss else 1.22
		main.damage_player(damage, self)


func _draw() -> void:
	if hp >= max_hp and not is_boss:
		return
	var rect := Rect2(-_bar_width * 0.5, -_top_offset, _bar_width, 8.0 if is_boss else 6.0)
	draw_rect(rect.grow(2.0), Color("#160f23"))
	draw_rect(rect, Color("#4f354b"))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	var col := Color("#ff5f62") if not is_boss else Color("#ff8b42")
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)), col)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, 2.0)), col.lightened(0.35))
