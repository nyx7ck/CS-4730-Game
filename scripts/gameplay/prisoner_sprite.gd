extends Sprite2D
## Reuse the exact people inside Level 2's open cage frames, without the cage.
const ATLAS := preload("res://assets/lab/objects.png")
static var _textures: Dictionary[int, Texture2D] = {}
var cage_index := 0

func _ready() -> void:
	texture = texture_for(cage_index)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(3,3)

static func texture_for(index: int) -> Texture2D:
	if _textures.has(index): return _textures[index]
	var frame := 14 if index==0 else 16
	var image := ATLAS.get_image().get_region(Rect2i((frame%10)*16+5,16+2,6,12))
	# These are the cell's two background colors, not part of the prisoner.
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x,y)
			if pixel==Color("113b46") or pixel==Color("174c53"):
				image.set_pixel(x,y,Color.TRANSPARENT)
	var result := ImageTexture.create_from_image(image)
	_textures[index] = result
	return result
