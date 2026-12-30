extends GutTest

const Data = preload("res://addons/block_code/serialization/block_serialization.gd")
const Stack = preload("res://addons/block_code/serialization/block_serialization_tree.gd")
const Generator = preload("res://addons/block_code/code_generation/script_generator.gd")
const Catalog = preload("res://addons/block_code/code_generation/blocks_catalog.gd")


func compile_stacks(stacks) -> GDScript:
	var data := BlockScriptSerialization.new("Sprite2D")
	for entry in stacks:
		data.block_serialization_trees.append(Stack.new(entry))
	data.initialize()
	var source := Generator.generate_script(data.generate_ast_list(), data)
	var script := GDScript.new()
	script.source_code = source
	assert_eq(script.reload(), OK, source)
	return script


func test_studio_definitions_compile():
	var count := 0
	for item in Catalog.get_inherited_blocks("Sprite2D"):
		if "/studio/" not in item.resource_path:
			continue
		count += 1
		var block := Data.new(item.name, [], item.defaults)
		match item.type:
			1:
				compile_stacks([block])
			3:
				var expression := preload("res://addons/block_code/serialization/value_block_serialization.gd").new(item.name, item.defaults)
				compile_stacks([Data.new("ready", [Data.new("print", [], {"text": expression})])])
			_:
				compile_stacks([Data.new("ready", [block])])
	assert_eq(count, 22)


func test_waiting_stacks_are_independent():
	var script := compile_stacks([Data.new("ready", [Data.new("forever", [Data.new("steps", [], {"steps": 2.0})])]), Data.new("ready", [Data.new("turn", [], {"angle": 90.0})])])
	var sprite = script.new()
	add_child_autofree(sprite)
	assert_almost_eq(sprite.rotation_degrees, 90.0, 0.01)
	await get_tree().process_frame
	assert_gt(sprite.position.y, 0.0)


func test_demo_runtime_and_space_event():
	var demo = load("res://orbit.tscn").instantiate()
	add_child_autofree(demo)
	var scout = demo.get_node("Scout")
	var code = scout.get_node("BlockCode")
	code.block_script.initialize()
	assert_eq(code.block_script.generated_script, Generator.generate_script(code.block_script.generate_ast_list(), code.block_script))
	await get_tree().process_frame
	assert_gt(scout.position.x, 430.0)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	code._input(key)
	assert_almost_eq(scout.rotation_degrees, 30.0, 0.01)


func test_messages_and_clone_events():
	var script := compile_stacks(
		[
			Data.new("receive", [Data.new("steps", [], {"steps": 7.0})], {"message": "go"}),
			Data.new("when_cloned", [Data.new("steps", [], {"steps": 5.0})]),
			Data.new("ready", [Data.new("steps", [], {"steps": 99.0})])
		]
	)
	var sprite = script.new()
	sprite.set_meta("_studio_clone", true)
	add_child_autofree(sprite)
	assert_eq(sprite.position.x, 5.0)
	sprite._studio_receive("ignore")
	assert_eq(sprite.position.x, 5.0)
	sprite._studio_receive("go")
	assert_eq(sprite.position.x, 12.0)


func test_costumes_and_collision():
	var actor := Sprite2D.new()
	var other := Sprite2D.new()
	add_child_autofree(actor)
	add_child_autofree(other)
	var first = load("res://icon.svg")
	var second = load("res://addons/block_code/ui/robot.svg")
	actor.texture = first
	other.texture = second
	actor.set_meta("costumes", [first, second])
	BlockStageRuntime.next_costume(actor)
	assert_eq(actor.texture, second)
	BlockStageRuntime.next_costume(actor)
	assert_eq(actor.texture, first)
	assert_true(BlockStageRuntime.touching(actor, other))
	other.position.x = 500
	assert_false(BlockStageRuntime.touching(actor, other))


func test_ready_clone_does_not_retrigger_start():
	var script := compile_stacks([Data.new("ready", [Data.new("clone_self")])])
	var container := Node2D.new()
	add_child_autofree(container)
	container.add_child(script.new())
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(container.get_child_count(), 2)
	assert_true(container.get_child(1).has_meta("_studio_clone"))


func preview_for(commands: Array):
	var data := BlockScriptSerialization.new("Sprite2D")
	data.block_serialization_trees.append(Stack.new(Data.new("ready", commands)))
	data.initialize()
	var preview = preload("res://addons/block_code/ui/stack_preview.gd").new()
	var reason = preview.begin(data.generate_ast_list().array[0].ast.root.children, Transform2D.IDENTITY, Vector2(200, 100))
	return [preview, reason]


func test_stack_preview_glide_repeat_and_say():
	var result = preview_for(
		[Data.new("glide", [], {"time": 2.0, "x": 100.0, "y": 50.0}), Data.new("for", [Data.new("steps", [], {"steps": 10.0})], {"number": 2}), Data.new("say", [], {"words": "Hi", "time": 1.0})]
	)
	var preview = result[0]
	assert_eq(result[1], "")
	assert_true(preview.advance(0))
	assert_true(preview.advance(1))
	assert_eq(preview.pose.origin, Vector2(50, 25))
	assert_true(preview.advance(1))
	assert_eq(preview.pose.origin, Vector2(110, 50))
	assert_true(preview.advance(0.1))
	assert_eq(preview.pose.origin, Vector2(120, 50))
	assert_eq(preview.speech, "Hi")
	assert_false(preview.advance(1))
	assert_eq(preview.speech, "")


func test_preview_refuses_script_before_moving():
	var result = preview_for([Data.new("steps", [], {"steps": 5.0}), Data.new("forever", [Data.new("gd_statement", [], {"line": "print(name)"})])])
	assert_eq(result[1], "gd_statement")
	assert_true(result[0].stack.is_empty())
