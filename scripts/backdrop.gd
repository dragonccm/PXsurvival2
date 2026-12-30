class_name Backdrop
extends CanvasLayer
## Original PS2 parallax art, not procedural drawing.
## Three Sprite assets were extracted from the game's bundle:
##   bglayer2bb -> sky gradient, bglayer1b -> far mountains, bglayer3 -> near hills.
## They sit on a background CanvasLayer while the original Tilemap render is the
## foreground. The only runtime change is a mild biome modulation.

const VIEW := Vector2(1152, 648)

const PALETTES := {
	"grass": {"sky":"#d6f7ff","far":"#e8fff5","near":"#e5ffd9"},
	"town": {"sky":"#e4f9ff","far":"#f4fff8","near":"#efffe0"},
	"swamp": {"sky":"#b6cfb0","far":"#a9c69a","near":"#c4d68f"},
	"hell": {"sky":"#f2b0a0","far":"#d69a9b","near":"#e6a07d"},
	"ice": {"sky":"#e8f7ff","far":"#c9ecff","near":"#d9f7ff"},
	"ruins": {"sky":"#c5f0df","far":"#b0e3d2","near":"#c5e3a0"},
	"nightmare": {"sky":"#c8b5ed","far":"#bcaee5","near":"#d4b2e8"},
	"forbidden": {"sky":"#f0c3bd","far":"#d9b0aa","near":"#e8b28f"},
	"snow": {"sky":"#effaff","far":"#e0f2ff","near":"#f2fcff"},
	"tomb": {"sky":"#d2e6e8","far":"#e1d4b7","near":"#e8d59f"},
	"ghost": {"sky":"#9ed6da","far":"#8fcfd0","near":"#9bdbb3"},
	"dream": {"sky":"#e9c9ee","far":"#ddc2e8","near":"#e8c1d2"},
	"mushroom": {"sky":"#c3e9e2","far":"#b6dfd1","near":"#c4e4b0"},
	"fruit": {"sky":"#ffe8c4","far":"#d8efcf","near":"#d2edaa"},
	"candy": {"sky":"#f0def7","far":"#e5d0f2","near":"#f3d7e9"},
}

var world_width := 3400.0
var palette_key := "grass"
var _p: Dictionary = {}
var _sky: TextureRect
var _far: TextureRect
var _near: TextureRect


func _ready() -> void:
	layer = -10
	_sky = _make_layer("res://assets/extracted/ui/sky_gradient.png")
	_far = _make_layer("res://assets/extracted/ui/far_mountains.png")
	_near = _make_layer("res://assets/extracted/ui/near_hills.png")
	_apply_tint()


func _make_layer(path: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(path) as Texture2D
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = Vector2.ZERO
	rect.size = VIEW
	rect.custom_minimum_size = VIEW
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rect)
	return rect


func setup(width: float, biome: String) -> void:
	world_width = width
	palette_key = biome if PALETTES.has(biome) else "grass"
	_p = PALETTES[palette_key]
	_apply_tint()


func _apply_tint() -> void:
	if _sky == null or _p.is_empty():
		return
	# Modulate multiplies the actual extracted image; shapes and pixels are
	# untouched. Each biome uses its own original colour mood from PS2.
	_sky.modulate = Color(str(_p["sky"]))
	_far.modulate = Color(str(_p["far"]))
	_near.modulate = Color(str(_p["near"]))
