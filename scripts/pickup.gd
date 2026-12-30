class_name LootPickup
extends Node2D
## A magnetised drop. It pops out, then seeks the player and adds itself to the
## shared inventory on contact.

var main: Node
var target: Node2D
var item_id := ""
var qty := 1
var age := 0.0
var velocity := Vector2.ZERO
var collected := false
var _sprite: Sprite2D
var _icon_name := ""


func setup(id: String, amount: int, game_main: Node, seek_target: Node2D, spawn_pos: Vector2) -> void:
	main = game_main
	target = seek_target
	item_id = id
	qty = amount
	position = spawn_pos
	var item: Dictionary = main.items_data.get(id, {})
	_icon_name = str(item.get("icon", "Resources-Wood.png"))
	var icon_path := _icon_name if _icon_name.begins_with("res://") else "res://assets/original/%s" % _icon_name
	var tex := load(icon_path) as Texture2D
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fit := 2.6
	if item_id == "122_Gem" or _icon_name == "Resources-Gem.png":
		fit = 2.4
	_sprite.scale = Vector2(fit, fit)
	add_child(_sprite)
	z_index = 6
	velocity = Vector2(randf_range(-70.0, 70.0), randf_range(-240.0, -170.0))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if collected or target == null or not is_instance_valid(target):
		return
	age += delta
	if age < 0.40:
		velocity.y += 640.0 * delta
		position += velocity * delta
		_sprite.rotation += delta * 3.0
	else:
		var to_target := target.global_position - global_position
		var dist := to_target.length()
		if dist < 180.0:
			var speed := lerpf(900.0, 240.0, dist / 180.0)
			position += to_target.normalized() * speed * delta
		else:
			# Gently drift toward the hero even while out of magnet range.
			position += to_target.normalized() * 65.0 * delta
		_sprite.rotation = lerp_angle(_sprite.rotation, 0.0, minf(1.0, delta * 10.0))
		if dist < 31.0:
			collected = true
			main.collect_pickup(item_id, qty)
			queue_free()
