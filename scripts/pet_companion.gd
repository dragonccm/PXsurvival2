class_name PetCompanion
extends Node2D
## v0.8.0 original pet item portrait becomes a following companion.
## UnitAsset _damage/_attackSpeed drive only pets with decoded _AttackPet=true.
## Movement offsets, bob and lunge are Godot remake layers, not native animation.

var main: Node
var target: Node2D
var cfg: Dictionary = {}
var _sprite: Sprite2D
var _age := 0.0
var _attack_cd := 0.0
var _lunge := 0.0
var _lunge_dir := Vector2.ZERO
var attack_count := 0
var total_damage_dealt := 0.0

func setup(pet_cfg: Dictionary, owner_main: Node, player_node: Node2D) -> void:
	cfg = pet_cfg
	main = owner_main
	target = player_node
	_sprite = Sprite2D.new()
	_sprite.name = "OriginalPetIconFrame"
	_sprite.texture = load(str(cfg.get("icon", ""))) as Texture2D
	_sprite.scale = Vector2(3.2, 3.2)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 3
	name = "Pet_" + str(cfg.get("pet_asset", ""))
	position = target.position + Vector2(-float(target.get("facing")) * 62.0, -4.0)

func _nearest_enemy(max_distance: float) -> Node2D:
	var best: Node2D = null
	var best_d := max_distance
	for enemy in main.enemies:
		if not is_instance_valid(enemy) or bool(enemy.get("dead")):
			continue
		var d := position.distance_to(enemy.position)
		if d <= best_d:
			best_d = d
			best = enemy
	return best

func _process(delta: float) -> void:
	if main == null or target == null or not is_instance_valid(target):
		return
	_age += delta
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_lunge = maxf(0.0, _lunge - delta)
	var facing := int(target.get("facing")) if target.get("facing") != null else 1
	if facing == 0:
		facing = 1
	var desired := target.position + Vector2(-float(facing) * 62.0, -4.0)
	var distance := position.distance_to(desired)
	# Native _moveSpeed=55 raw units; x3.2 is the same pixel scale used for
	# original sprites. Doubling on catch-up keeps the follower from lagging.
	var max_speed := maxf(1.0, float(cfg.get("move_speed", 55.0)) * 3.2)
	if distance > 170.0:
		max_speed *= 2.0
	if distance > 620.0:
		position = desired
	else:
		position = position.move_toward(desired, max_speed * delta)
	_sprite.flip_h = facing < 0
	var lunge_offset := Vector2.ZERO
	if _lunge > 0.0:
		lunge_offset = _lunge_dir * sin((_lunge / 0.16) * PI) * 9.0
	_sprite.position = Vector2(0.0, sin(_age * 6.0) * 2.0) + lunge_offset
	# Only explicitly flagged attack pets fight. Unknown components stay passive.
	if bool(cfg.get("attack_pet", false)) and _attack_cd <= 0.0:
		var reach := maxf(86.0, float(cfg.get("sight_range", 2.0)) * float(main.tile_size))
		var enemy := _nearest_enemy(reach)
		if enemy != null:
			_melee(enemy)

func _melee(enemy: Node2D) -> void:
	var amount := maxf(1.0, float(cfg.get("damage", 0.0)))
	var rate := maxf(0.05, float(cfg.get("attack_speed", 1.0)))
	_attack_cd = 1.0 / rate
	_lunge = 0.16
	_lunge_dir = position.direction_to(enemy.position)
	if _lunge_dir == Vector2.ZERO:
		_lunge_dir = Vector2.RIGHT
	attack_count += 1
	total_damage_dealt += amount
	enemy.take_damage(amount, 1 if enemy.position.x >= position.x else -1)
