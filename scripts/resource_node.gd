class_name ResourceNode
extends Node2D
## A gatherable tree/rock/ore/flower. It can be struck with the normal attack;
## better tools deal much more gather damage. Depleted nodes naturally regrow.

signal depleted(node: ResourceNode)

var main: Node
var config: Dictionary
var display_name := ""
var item_id := ""
var required_tool := ""
var qty_min := 1
var qty_max := 2
var hp := 20.0
var max_hp := 20.0
var active := true
var respawn_seconds := 24.0
var respawn_left := 0.0
var flash := 0.0
var sprite: Sprite2D
var _top_offset := 48.0


func setup(cfg: Dictionary, game_main: Node) -> void:
	main = game_main
	config = cfg
	display_name = str(cfg["name"])
	item_id = str(cfg["item"])
	required_tool = str(cfg.get("tool", ""))
	qty_min = int(cfg.get("qty_min", 1))
	qty_max = int(cfg.get("qty_max", 2))
	max_hp = float(cfg.get("hp", 30))
	hp = max_hp
	respawn_seconds = float(cfg.get("respawn", 24))
	var tex := load("res://assets/original/%s" % str(cfg["icon"])) as Texture2D
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s := float(cfg.get("scale", 2.4))
	sprite.scale = Vector2(s, s)
	add_child(sprite)
	_top_offset = float(tex.get_height()) * s * 0.5 + 12.0
	z_index = 2
	set_process(true)
	queue_redraw()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func hit(amount: float) -> void:
	if not active:
		return
	hp -= maxf(1.0, amount)
	flash = 0.16
	queue_redraw()
	if hp <= 0.0:
		active = false
		hp = 0.0
		respawn_left = respawn_seconds
		visible = false
		depleted.emit(self)


func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		if sprite != null:
			sprite.self_modulate = Color.WHITE.lerp(Color(1.7, 1.55, 1.2, 1.0), flash / 0.16)
		if flash <= 0.0:
			queue_redraw()
	if not active:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()


func _respawn() -> void:
	active = true
	hp = max_hp
	flash = 0.0
	visible = true
	sprite.self_modulate = Color.WHITE
	queue_redraw()


func _draw() -> void:
	if not active or hp >= max_hp:
		return
	var width := 46.0
	var rect := Rect2(-width * 0.5, -_top_offset, width, 7.0)
	draw_rect(rect.grow(1.5), Color("#1a1426"))
	draw_rect(rect, Color("#513c4e"))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(rect.position, Vector2(width * ratio, rect.size.y)), Color("#8fe36b"))
	draw_rect(Rect2(rect.position, Vector2(width * ratio * 0.55, 2.0)), Color("#d8ffb1"))
