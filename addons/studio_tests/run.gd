@tool
extends EditorPlugin


func _ready():
	if "--studio-test" in OS.get_cmdline_user_args():
		run.call_deferred()


func run():
	while not EditorInterface.get_edited_scene_root() or not EditorInterface.get_edited_scene_root().has_node("Scout"):
		await get_tree().process_frame
	var panel = EditorInterface.get_editor_main_screen().get_node("BlocksStudio")
	var stage = panel.get_child(1)
	var root = EditorInterface.get_edited_scene_root()
	for i in 35:
		await get_tree().process_frame
	stage.select_node(root.get_node("Scout"))
	for i in 15:
		await get_tree().process_frame
	assert(panel.visible)
	print("PANEL ", panel.size, " STAGE ", stage.size, " VISIBLE ", panel.visible)
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png("/tmp/editor.png")
	var workspace = panel.get_child(0)
	var scout = root.get_node("Scout")
	var start_pose = scout.transform
	var start_stack = workspace._block_canvas.get_blocks()[0]
	var click_point = start_stack.global_position + Vector2(30, 28)
	var mouse := InputEventMouseMotion.new()
	mouse.position = click_point
	get_viewport().push_input(mouse, true)
	await get_tree().process_frame
	var click := InputEventMouseButton.new()
	click.position = click_point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	get_viewport().push_input(click, true)
	click.pressed = false
	get_viewport().push_input(click, true)
	await get_tree().process_frame
	assert(stage.preview != null)
	assert(stage.preview.pose.origin.x > 430)
	assert(scout.transform == start_pose)
	workspace.request_preview(start_stack)
	assert(stage.preview == null)
	assert(scout.transform == start_pose)
	stage.add_sprite()
	await get_tree().process_frame
	var sprite = root.get_node("Sprite")
	assert(sprite.owner == root and sprite.get_node("BlockCode").owner == root)
	for i in 5:
		await get_tree().process_frame
	var main = panel.get_child(0)
	var canvas = main._block_canvas
	var manager = main._drag_manager
	var hat = canvas.get_blocks()[0]
	var data = sprite.get_node("BlockCode").block_script
	var motion = data.instantiate_block_by_name("steps")
	manager.drag_block(motion, null, manager.get_global_mouse_position() - hat.child_snap.global_position)
	manager.drag_ended()
	assert(hat.child_snap.get_snapped_block() == motion)
	assert("position +=" in data.generated_script)
	var history = get_undo_redo()
	var undo = history.get_history_undo_redo(history.get_object_history_id(root))
	undo.undo()
	assert("position +=" not in data.generated_script)
	undo.redo()
	assert("position +=" in data.generated_script)
	stage.transform_actor(42, 0)
	assert(sprite.position.x == 42)
	undo.undo()
	assert(sprite.position.x != 42)
	undo.redo()
	assert(sprite.position.x == 42)
	var painter = preload("res://addons/block_code/ui/paint.gd").new()
	painter.setup(null)
	painter.canvas.size = Vector2(128, 128)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(60, 60)
	painter.stroke(press)
	assert(painter.pixels.get_pixel(60, 60).a == 1.0)
	stage.add_costume(sprite, painter.finish())
	painter.free()
	assert(sprite.get_meta("costumes").size() == 2)
	undo.undo()
	assert(not sprite.has_meta("costumes"))
	undo.redo()
	stage.copy_sprite()
	assert(root.get_node("Sprite2").get_node("BlockCode").block_script != sprite.get_node("BlockCode").block_script)
	EditorInterface.set_main_screen_editor("2D")
	assert(not panel.visible)
	EditorInterface.set_main_screen_editor("Blocks")
	assert(panel.visible)
	var sound_node := AudioStreamPlayer.new()
	sound_node.name = "TestSound"
	var original := AudioStreamWAV.new()
	original.format = AudioStreamWAV.FORMAT_8_BITS
	original.data = PackedByteArray([1, 2, 3, 4])
	sound_node.stream = original
	stage.attach(sound_node, root)
	stage.refresh()
	assert(not stage.edit_sound.disabled)
	var wave = stage.open_waveform()
	await get_tree().process_frame
	wave.edit("Reverse")
	wave.apply_edit()
	await get_tree().process_frame
	assert(sound_node.stream.data == PackedByteArray([4, 3, 2, 1]))
	undo.undo()
	assert(sound_node.stream == original)
	undo.redo()
	assert(original.data == PackedByteArray([1, 2, 3, 4]))
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed, "user://roundtrip.tscn") == OK)
	var restored = load("user://roundtrip.tscn").instantiate()
	assert(restored.get_node("Sprite").position.x == 42)
	assert(restored.get_node("Sprite").get_meta("costumes").size() == 2)
	assert("position +=" in restored.get_node("Sprite2/BlockCode").block_script.generated_script)
	assert(restored.get_node("Sprite").texture.get_image().get_pixel(60, 60).a == 1.0)
	assert(restored.get_node("TestSound").stream.data == PackedByteArray([4, 3, 2, 1]))
	restored.free()
	stage.select_node(root)
	for i in 8:
		await get_tree().process_frame
	print("STUDIO TESTS PASSED")
	get_tree().quit()
