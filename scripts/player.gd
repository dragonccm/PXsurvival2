class_name PlayerCharacter
extends Node2D
## Solo knight using the original pixel character and a tile-accurate controller.
## Movement resolves against the real Unity Tilemap occupancy exported to
## data/terrain.json, while main.gd still owns RPG stats, drops and UI.

const SPRITE_SCALE := 3.2
const WEAPON_SCALE := 3.0
const MOVE_SPEED := 225.0
const JUMP_SPEED := -720.0
const GRAVITY := 1700.0
const COLLISION_HALF_W := 18.0
const COLLISION_HALF_H := 43.2

var main: Node
var facing := 1
var velocity := Vector2.ZERO
var on_ground := true
var attack_cd := 0.0
var attack_anim := 0.0
var dash_time := 0.0
var dash_cd := 0.0
var hurt_time := 0.0
var _anim_time := 0.0
var _half_h := COLLISION_HALF_H
var floor_y := 0.0
var sprite: Sprite2D
var weapon_sprite: Sprite2D
var _frames: Array[Texture2D] = []
var _weapon_texture: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 8
	for i in range(4):
		_frames.append(load("res://assets/original/Character-idle_down_%d.png" % i) as Texture2D)
	sprite = Sprite2D.new()
	sprite.name = "KnightSprite"
	sprite.texture = _frames[0]
	sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	_half_h = float(sprite.texture.get_height()) * SPRITE_SCALE * 0.5

	weapon_sprite = Sprite2D.new()
	weapon_sprite.name = "SwingSprite"
	weapon_sprite.scale = Vector2(WEAPON_SCALE, WEAPON_SCALE)
	weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_sprite.position = Vector2(38.0, -15.0)
	weapon_sprite.z_index = 1
	weapon_sprite.visible = false
	add_child(weapon_sprite)

	var camera := Camera2D.new()
	camera.name = "FollowCamera"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_smoothed = true
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 3072
	camera.limit_bottom = 3072
	# With the terrain rendered at 3.2x, this shows ~14.5 x 8.2 original tiles:
	# the same framing as a 195x130 pixel-art viewport over 16px tiles.
	camera.zoom = Vector2(1.55, 1.55)
	add_child(camera)
	camera.make_current()


func reset_at(x: float, y: float = NAN) -> void:
	if not is_nan(y):
		floor_y = y
	position = Vector2(x, floor_y)
	velocity = Vector2.ZERO
	on_ground = true
	facing = 1
	dash_time = 0.0
	attack_cd = 0.0
	attack_anim = 0.0
	weapon_sprite.visible = false
	sprite.flip_h = false
	if has_node("FollowCamera"):
		var cam := get_node("FollowCamera") as Camera2D
		cam.reset_smoothing()
		cam.force_update_scroll()


func set_world_bounds(width: float, height: float) -> void:
	var cam := get_node_or_null("FollowCamera") as Camera2D
	if cam != null:
		cam.limit_left = 0
		cam.limit_right = int(width)
		cam.limit_top = 0
		cam.limit_bottom = int(height)


func update_weapon_icon(icon_name: String) -> void:
	var path := icon_name if icon_name.begins_with("res://") else "res://assets/original/%s" % icon_name
	if ResourceLoader.exists(path):
		_weapon_texture = load(path) as Texture2D
	else:
		_weapon_texture = load("res://assets/original/Tools-Sword01.png") as Texture2D
	weapon_sprite.texture = _weapon_texture


func show_attack_visual(icon_name: String, dir: int) -> void:
	facing = dir
	sprite.flip_h = facing < 0
	update_weapon_icon(icon_name)
	attack_anim = 0.20
	weapon_sprite.visible = true
	weapon_sprite.modulate = Color(1, 1, 1, 1)


func flash_hurt() -> void:
	hurt_time = 0.16
	sprite.self_modulate = Color(1.0, 0.45, 0.42, 1.0)


func is_invulnerable() -> bool:
	return dash_time > 0.0


func stop_horizontal() -> void:
	velocity.x = 0.0


func _physics_process(delta: float) -> void:
	if main == null:
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	hurt_time = maxf(0.0, hurt_time - delta)
	if hurt_time <= 0.0:
		sprite.self_modulate = Color.WHITE
	if not main.can_control():
		_animate(delta, false)
		return

	var dir := 0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1
	if dir != 0 and dash_time <= 0.0:
		facing = dir
		sprite.flip_h = facing < 0

	# Small QoL addition for solo play: a short invulnerable dash. v0.11 spends
	# the remake Stamina resource through main.can_player_dash().
	if Input.is_key_pressed(KEY_SHIFT) and dash_cd <= 0.0 and dash_time <= 0.0 and main.can_player_dash():
		dash_time = 0.16
		dash_cd = 1.15
		main.on_player_dash()

	var dx := 0.0
	if dash_time > 0.0:
		dash_time -= delta
		dx = float(facing) * MOVE_SPEED * 2.7 * delta
	else:
		dx = float(dir) * MOVE_SPEED * delta
	_move_horizontal(dx)

	if (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) and on_ground:
		velocity.y = JUMP_SPEED
		on_ground = false

	# Gravity is always active: stepping off a tile platform starts a fall.
	velocity.y = minf(velocity.y + GRAVITY * delta, 980.0)
	_move_vertical(velocity.y * delta)
	_animate(delta, absf(float(dir)) > 0.01 or dash_time > 0.0)


func _touches_solid_at(x: float, y: float) -> bool:
	var ts: float = main.tile_size
	var left := x - COLLISION_HALF_W + 0.1
	var right := x + COLLISION_HALF_W - 0.1
	var top := y - COLLISION_HALF_H + 0.1
	var bottom := y + COLLISION_HALF_H - 0.1
	var c0 := int(floor(left / ts))
	var c1 := int(floor(right / ts))
	var r0 := int(floor(top / ts))
	var r1 := int(floor(bottom / ts))
	for row in range(r0, r1 + 1):
		for col in range(c0, c1 + 1):
			if main.is_tile_solid(col, row):
				return true
	return false


func _move_horizontal(dx: float) -> void:
	if absf(dx) < 0.00001:
		return
	var ts: float = main.tile_size
	var nx := position.x + dx
	if dx > 0.0:
		var col := int(floor((nx + COLLISION_HALF_W - 0.01) / ts))
		var r0 := int(floor((position.y - COLLISION_HALF_H + 0.2) / ts))
		var r1 := int(floor((position.y + COLLISION_HALF_H - 0.2) / ts))
		for row in range(r0, r1 + 1):
			if main.is_tile_solid(col, row):
				nx = float(col) * ts - COLLISION_HALF_W - 0.02
				break
	else:
		var col := int(floor((nx - COLLISION_HALF_W + 0.01) / ts))
		var r0 := int(floor((position.y - COLLISION_HALF_H + 0.2) / ts))
		var r1 := int(floor((position.y + COLLISION_HALF_H - 0.2) / ts))
		for row in range(r0, r1 + 1):
			if main.is_tile_solid(col, row):
				nx = float(col + 1) * ts + COLLISION_HALF_W + 0.02
				break
	position.x = nx


func _move_vertical(dy: float) -> void:
	var ts: float = main.tile_size
	var ny := position.y + dy
	var c0 := int(floor((position.x - COLLISION_HALF_W + 0.2) / ts))
	var c1 := int(floor((position.x + COLLISION_HALF_W - 0.2) / ts))
	if dy >= 0.0:
		var row := int(floor((ny + COLLISION_HALF_H - 0.01) / ts))
		var landed := false
		for col in range(c0, c1 + 1):
			if main.is_tile_solid(col, row):
				ny = float(row) * ts - COLLISION_HALF_H - 0.01
				velocity.y = 0.0
				on_ground = true
				landed = true
				break
		if not landed:
			on_ground = false
	else:
		var row := int(floor((ny - COLLISION_HALF_H + 0.01) / ts))
		for col in range(c0, c1 + 1):
			if main.is_tile_solid(col, row):
				ny = float(row + 1) * ts + COLLISION_HALF_H + 0.01
				velocity.y = 0.0
				break
	position.y = ny


func _animate(delta: float, moving: bool) -> void:
	# Frames are the original 20x27 idle strip used as a small ready bob.
	_anim_time += delta * (1.6 if moving else 1.0)
	var frame := int(_anim_time * 5.0) % _frames.size()
	sprite.texture = _frames[frame]
	if moving and on_ground:
		sprite.position.y = -1.8 if int(_anim_time * 10.0) % 2 == 0 else 0.6
	else:
		sprite.position.y = 0.0

	if attack_anim > 0.0:
		attack_anim = maxf(0.0, attack_anim - delta)
		var t := 1.0 - attack_anim / 0.20
		weapon_sprite.position = Vector2(38.0 * float(facing), -15.0)
		weapon_sprite.rotation = float(facing) * lerp(-1.25, 1.05, t)
		weapon_sprite.scale = Vector2(WEAPON_SCALE, WEAPON_SCALE * (1.0 if facing > 0 else -1.0))
		if attack_anim <= 0.0:
			weapon_sprite.visible = false

	# Requests are sent while the key/mouse is held; cooldown lives on the player.
	if main.can_control() and attack_cd <= 0.0:
		if Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			main.try_player_attack()
