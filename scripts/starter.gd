extends SceneTree

const BlockData = preload("res://addons/block_code/serialization/block_serialization.gd")
const Stack = preload("res://addons/block_code/serialization/block_serialization_tree.gd")
const Generator = preload("res://addons/block_code/code_generation/script_generator.gd")


func _initialize():
	var stage := Node2D.new()
	stage.name = "Orbit"
	var sky := Sprite2D.new()
	sky.name = "Twilight"
	var texture := GradientTexture2D.new()
	texture.width = 1152
	texture.height = 648
	texture.fill_to = Vector2.DOWN
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0, 0.62, 1])
	texture.gradient.colors = PackedColorArray([Color("151341"), Color("684da1"), Color("f8a7ae")])
	sky.texture = texture
	sky.centered = false
	sky.z_index = -110
	stage.add_child(sky)
	sky.owner = stage
	var rng := RandomNumberGenerator.new()
	rng.seed = 276
	for i in 80:
		var star := Polygon2D.new()
		star.polygon = PackedVector2Array([Vector2(0, -6), Vector2(1, -1), Vector2(5, 0), Vector2(1, 1), Vector2(0, 6), Vector2(-1, 1), Vector2(-5, 0), Vector2(-1, -1)])
		star.position = Vector2(rng.randf_range(0, 1152), rng.randf_range(0, 510))
		star.scale = Vector2.ONE * rng.randf_range(0.3, 1.6)
		star.color.a = rng.randf_range(0.4, 1)
		sky.add_child(star)
		star.owner = sky
	var moon := Polygon2D.new()
	moon.color = Color("ffe3b2")
	moon.position = Vector2(920, 195)
	var circle := PackedVector2Array()
	for i in 80:
		circle.append(Vector2.RIGHT.rotated(TAU * i / 80) * 94)
	moon.polygon = circle
	sky.add_child(moon)
	moon.owner = sky
	for layer in 3:
		var mountains := Polygon2D.new()
		var points := PackedVector2Array([Vector2(0, 648)])
		for x in range(0, 1153, 64):
			points.append(Vector2(x, 360 + layer * 64 + rng.randf_range(0, 125)))
		points.append(Vector2(1152, 648))
		mountains.polygon = points
		mountains.color = Color(["70529c", "443378", "241f53"][layer])
		sky.add_child(mountains)
		mountains.owner = sky
	var background := PackedScene.new()
	background.pack(sky)
	ResourceSaver.save(background, "res://twilight.tscn")
	sky.free()
	sky = load("res://twilight.tscn").instantiate()
	stage.add_child(sky)
	sky.owner = stage
	var hero := Sprite2D.new()
	hero.name = "Scout"
	hero.texture = load("res://addons/block_code/ui/robot.svg")
	hero.position = Vector2(430, 310)
	stage.add_child(hero)
	hero.owner = stage
	var code := BlockCode.new()
	code.name = "BlockCode"
	hero.add_child(code)
	code.owner = stage
	var start := BlockData.new("ready", [BlockData.new("go_xy", [], {"x": 430.0, "y": 310.0}), BlockData.new("forever", [BlockData.new("steps", [], {"steps": 3.0}), BlockData.new("edge_bounce")])])
	var click := BlockData.new("when_clicked", [BlockData.new("say", [], {"words": "Hello!", "time": 1.5})])
	var key := BlockData.new("when_key", [BlockData.new("turn", [], {"angle": 30.0})], {"key": "Space"})
	var data := BlockScriptSerialization.new("Sprite2D", [Stack.new(start, Vector2(28, 28)), Stack.new(key, Vector2(28, 308)), Stack.new(click, Vector2(28, 450))])
	data.initialize()
	data.generated_script = Generator.generate_script(data.generate_ast_list(), data)
	code.block_script = data
	var scene := PackedScene.new()
	scene.pack(stage)
	ResourceSaver.save(scene, "res://orbit.tscn")
	stage.free()
	quit()
