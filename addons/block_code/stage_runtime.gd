class_name BlockStageRuntime
extends RefCounted


static func bounce(actor: Node2D):
	var rect := actor.get_viewport_rect()
	var p := actor.get_global_transform_with_canvas().origin
	var direction := Vector2.RIGHT.rotated(actor.global_rotation)
	if (p.x < 0 and direction.x < 0) or (p.x > rect.end.x and direction.x > 0):
		direction.x *= -1
	if (p.y < 0 and direction.y < 0) or (p.y > rect.end.y and direction.y > 0):
		direction.y *= -1
	actor.global_rotation = direction.angle()


static func say(actor: Node2D, words, seconds: float):
	var bubble := Label.new()
	bubble.text = str(words)
	bubble.add_theme_color_override("font_color", Color("192845"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_corner_radius_all(10)
	box.set_content_margin_all(10)
	bubble.add_theme_stylebox_override("normal", box)
	bubble.position = Vector2(30, -88)
	bubble.z_index = 50
	actor.add_child(bubble, false, Node.INTERNAL_MODE_BACK)
	await actor.get_tree().create_timer(seconds).timeout
	if is_instance_valid(bubble):
		bubble.queue_free()


static func clone_actor(actor: Node2D):
	var copy := actor.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS)
	copy.set_meta("_studio_clone", true)
	actor.get_parent().call_deferred("add_child", copy)


static func touching(actor: Sprite2D, other: Node) -> bool:
	if not other is Sprite2D:
		return false
	var a := actor.global_transform * actor.get_rect()
	var b: Rect2 = other.global_transform * other.get_rect()
	return a.intersects(b)


static func next_costume(actor: Sprite2D):
	var textures: Array = actor.get_meta("costumes", [])
	if not textures.is_empty():
		actor.texture = textures[(textures.find(actor.texture) + 1) % textures.size()]
