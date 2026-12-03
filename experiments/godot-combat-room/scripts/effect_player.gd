class_name EffectPlayer
extends AnimatedSprite2D
## Plays one PixelFX sprite sheet: spawns it, and loops it or frees it when done.
## Sheets are drawn side-on facing right; they are rotated to `facing` and flipped when it points left.

const ROOT := "res://assets/effects/"

static var _cache: Dictionary = {}


static func has_effect(id: String) -> bool:
	return FileAccess.file_exists(ROOT + id + ".json") and ResourceLoader.exists(ROOT + id + ".png")


## `lift` moves the sheet down by that many pixels, for sheets whose pivot is on the ground.
static func spawn(parent: Node, id: String, at: Vector2, facing: Vector2, lift: float = 0.0) -> EffectPlayer:
	var data := _load(id)
	var fx := EffectPlayer.new()
	fx.sprite_frames = data.frames
	fx.offset = data.offset + Vector2(0.0, lift)
	fx.position = at
	fx.rotation = facing.angle()
	if facing.x < 0.0:
		fx.scale.y = -1.0
	parent.add_child(fx)
	fx.play("default")
	if not data.loop:
		fx.animation_finished.connect(fx.queue_free)
	return fx


static func _load(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT + id + ".json"))
	var texture: Texture2D = load(ROOT + id + ".png")
	var info: Dictionary = sheet.meta.pixelfx
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", info.fps)
	frames.set_animation_loop("default", info.loop)
	for entry: Dictionary in sheet.frames:
		var rect: Dictionary = entry.frame
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(rect.x, rect.y, rect.w, rect.h)
		frames.add_frame("default", atlas)
	var size: Array = info.frameSize
	var pivot: Array = info.pivot
	var data := {
		"frames": frames,
		"offset": Vector2(size[0] / 2.0 - pivot[0], size[1] / 2.0 - pivot[1]),
		"loop": info.loop,
	}
	_cache[id] = data
	return data
