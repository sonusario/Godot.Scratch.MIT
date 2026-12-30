@tool
extends VBoxContainer

const StackPreview = preload("res://addons/block_code/ui/stack_preview.gd")
var preview: StackPreview
var preview_sprite: Sprite2D
var preview_block: Block
var preview_status := Label.new()
var preview_linger := 0.0

var history: EditorUndoRedoManager
var world := SubViewport.new()
var screen := TextureRect.new()
var cards := ItemList.new()
var title := LineEdit.new()
var fields := []
var eye: Button
var costume: Button
var paint_button: Button
var wardrobe := OptionButton.new()
var audio := AudioStreamPlayer.new()
const Waveform = preload("res://addons/block_code/ui/waveform.gd")
var listen: Button
var edit_sound: Button
var duplicate_button: Button
var new_button: Button
var last_costumes := []
var root: Node
var actor: Node
var signature := []
var drag: Sprite2D
var origin: Vector2
var start: Vector2
var elapsed := 0.0


func row() -> HBoxContainer:
	var bar := HBoxContainer.new()
	add_child(bar)
	return bar


func button(bar, caption, icon, action) -> Button:
	var b := Button.new()
	b.text = caption
	b.icon = EditorInterface.get_editor_theme().get_icon(icon, "EditorIcons")
	b.pressed.connect(action)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	bar.add_child(b)
	return b


func _ready():
	custom_minimum_size.x = 318 * EditorInterface.get_editor_scale()
	add_theme_constant_override("separation", 8)
	visibility_changed.connect(stop_stack)
	var bar := row()
	var run := button(bar, "Run", "Play", run_scene)
	run.self_modulate = Color("74edb1")
	run.tooltip_text = "Run current scene (F6)"
	run.draw.connect(func(): run.draw_line(Vector2(8, 7), Vector2(8, run.size.y - 6), Color.WHITE, 2))
	button(bar, "", "Stop", stop_all).self_modulate = Color("ff858d")
	bar.add_spacer(false)
	button(bar, "Stage", "Node2D", func(): select_node(root))
	button(bar, "", "DistractionFree", toggle_focus).tooltip_text = "Toggle distraction free mode"
	new_button = button(self, "Create a 2D stage", "Add", new_stage)
	preview_status.hide()
	preview_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_status.add_theme_color_override("font_color", Color("8fdbff"))
	add_child(preview_status)
	var ratio := AspectRatioContainer.new()
	add_child(ratio)
	ratio.size_flags_vertical = SIZE_SHRINK_BEGIN
	world.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
	world.disable_3d = true
	world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	world.gui_disable_input = true
	add_child(world)
	ratio.ratio = float(world.size.x) / world.size.y
	ratio.custom_minimum_size.y = custom_minimum_size.x / clampf(ratio.ratio, 1.25, 2.5)
	ratio.add_child(screen)
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.texture = world.get_texture()
	screen.gui_input.connect(stage_input)
	screen.draw.connect(outline)
	bar = row()
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.placeholder_text = "Select a node"
	title.text_submitted.connect(rename_actor)
	bar.add_child(title)
	eye = button(bar, "", "GuiVisibilityVisible", toggle_visible)
	costume = button(bar, "Costume", "Image", choose.bind("costume"))
	paint_button = button(bar, "", "Edit", paint)
	paint_button.tooltip_text = "Paint a new costume from the current one"
	wardrobe.fit_to_longest_item = false
	wardrobe.clip_text = true
	wardrobe.item_selected.connect(func(i): change(actor, "texture", wardrobe.get_item_metadata(i)))
	add_child(wardrobe)
	add_child(audio)
	listen = button(self, "Preview sound", "Play", preview_sound)
	edit_sound = button(self, "Edit waveform", "Edit", open_waveform)
	audio.finished.connect(func(): listen.text = "Preview sound")
	for pair in [["X", "Y"], ["Size %", "Angle"]]:
		bar = row()
		for caption in pair:
			var field := SpinBox.new()
			field.prefix = caption
			field.allow_greater = true
			field.allow_lesser = true
			field.step = 0.1
			field.size_flags_horizontal = SIZE_EXPAND_FILL
			field.value_changed.connect(transform_actor.bind(fields.size()))
			fields.append(field)
			bar.add_child(field)
	cards.size_flags_vertical = SIZE_EXPAND_FILL
	cards.max_columns = 0
	cards.fixed_column_width = 86 * EditorInterface.get_editor_scale()
	cards.fixed_icon_size = Vector2i(44, 44)
	cards.icon_mode = ItemList.ICON_MODE_TOP
	cards.item_selected.connect(func(i): select_node(cards.get_item_metadata(i)))
	add_child(cards)
	bar = row()
	button(bar, "Sprite", "Sprite2D", add_sprite)
	button(bar, "Sound", "AudioStreamPlayer", choose.bind("sound"))
	button(bar, "Backdrop", "TextureRect", choose.bind("backdrop"))
	bar = row()
	button(bar, "Add node", "Add", node_dialog)
	button(bar, "Instance", "Instance", choose.bind("scene"))
	duplicate_button = button(bar, "", "Duplicate", copy_sprite)
	duplicate_button.tooltip_text = "Duplicate sprite and blocks"
	button(bar, "", "New", new_stage).tooltip_text = "New 2D scene"


func toggle_focus():
	EditorInterface.distraction_free_mode = not EditorInterface.distraction_free_mode


func select_node(node):
	if not is_instance_valid(node):
		return
	var selection := EditorInterface.get_selection()
	selection.clear()
	selection.add_node(node)
	EditorInterface.edit_node(node)
	EditorInterface.set_main_screen_editor("Blocks")
	refresh()


func _process(delta):
	if not is_visible_in_tree():
		return
	if preview:
		update_stack(delta)
	elapsed += delta
	if elapsed > 0.15:
		elapsed = 0
		refresh()


func refresh():
	var ui_scale := EditorInterface.get_editor_scale()
	custom_minimum_size.x = clampf(get_parent().size.x * 0.31, 318 * ui_scale, 490 * ui_scale)
	screen.get_parent().custom_minimum_size.y = minf(size.y * 0.42, custom_minimum_size.x / clampf(screen.get_parent().ratio, 1.25, 2.5))
	root = EditorInterface.get_edited_scene_root()
	actor = EditorInterface.get_inspector().get_edited_object() as Node
	if actor is BlockCode:
		actor = actor.get_parent()
	if not root or (actor != root and (not actor or actor.owner != root)):
		actor = null
	if root and world.world_2d != root.get_viewport().world_2d:
		world.world_2d = root.get_viewport().world_2d
	new_button.visible = root == null
	screen.get_parent().visible = root != null
	for bar in get_children():
		if bar is HBoxContainer:
			bar.visible = root != null
	duplicate_button.disabled = not actor is Sprite2D
	listen.visible = actor is AudioStreamPlayer and actor.stream != null
	edit_sound.visible = listen.visible
	edit_sound.disabled = not listen.visible or not Waveform.supported(actor.stream)
	edit_sound.tooltip_text = "Editing requires uncompressed 8-bit or 16-bit WAV audio" if edit_sound.disabled else "Select, trim, reverse or fade a WAV clip"
	if audio.playing and (not listen.visible or audio.stream != actor.stream):
		audio.stop()
		listen.text = "Preview sound"
	update_costumes()
	var next := []
	if root:
		for n in root.find_children("*", "", true, true):
			if n.owner == root and not n is BlockCode:
				next.append([n, n.name, n.texture if n is Sprite2D else null])
	if signature != next:
		signature = next
		cards.clear()
		for item in next:
			var icon = item[2] if item[2] else EditorInterface.get_editor_theme().get_icon(item[0].get_class(), "EditorIcons")
			var i := cards.add_item(item[1], icon)
			cards.set_item_metadata(i, item[0])
			cards.set_item_tooltip(i, str(root.get_path_to(item[0])))
	cards.deselect_all()
	for i in cards.item_count:
		if cards.get_item_metadata(i) == actor:
			cards.select(i)
	title.editable = actor != null
	if not title.has_focus():
		title.text = str(actor.name) if actor else ""
	eye.disabled = not actor is CanvasItem
	eye.icon = EditorInterface.get_editor_theme().get_icon("GuiVisibilityHidden" if actor is CanvasItem and not actor.visible else "GuiVisibilityVisible", "EditorIcons")
	costume.disabled = not actor is Sprite2D
	paint_button.disabled = costume.disabled
	for i in fields.size():
		var field: SpinBox = fields[i]
		field.editable = actor is Node2D
		if field.editable and not field.get_line_edit().has_focus():
			field.set_value_no_signal([actor.position.x, actor.position.y, actor.scale.x * 100, actor.rotation_degrees][i])
	screen.queue_redraw()


func change(node, property, value):
	if not is_instance_valid(node) or node.get(property) == value:
		return
	history.create_action("Change %s of %s" % [property, node.name], UndoRedo.MERGE_DISABLE, node)
	history.add_do_property(node, property, value)
	history.add_undo_property(node, property, node.get(property))
	history.commit_action()


func rename_actor(value):
	value = value.strip_edges().validate_node_name()
	if actor and value and not actor.get_parent().has_node(NodePath(value)):
		change(actor, "name", value)
	title.release_focus()


func toggle_visible():
	if actor is CanvasItem:
		change(actor, "visible", not actor.visible)


func transform_actor(value, i):
	if not actor is Node2D:
		return
	if i < 2:
		var p: Vector2 = actor.position
		p[i] = value
		change(actor, "position", p)
	elif i == 2:
		change(actor, "scale", Vector2.ONE * value / 100)
	else:
		change(actor, "rotation_degrees", value)


func stage_transform(n: Sprite2D) -> Transform2D:
	return Transform2D.IDENTITY.scaled(screen.size / Vector2(world.size)) * n.global_transform


func outline():
	if not preview and actor is Sprite2D and actor.is_visible_in_tree():
		screen.draw_set_transform_matrix(stage_transform(actor))
		screen.draw_rect(actor.get_rect(), Color("69dcff"), false, -1)


func stage_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			stop_stack()
			for i in range(cards.item_count - 1, -1, -1):
				var n = cards.get_item_metadata(i)
				if not is_instance_valid(n) or not n is Sprite2D or not n.is_visible_in_tree():
					continue
				var t := stage_transform(n)
				if t.determinant() and n.get_rect().has_point(t.affine_inverse() * event.position):
					select_node(n)
					drag = n
					origin = n.global_position
					start = event.position
					break
		elif is_instance_valid(drag):
			var end := drag.global_position
			drag.global_position = origin
			change(drag, "global_position", end)
			drag = null
	elif event is InputEventMouseMotion and is_instance_valid(drag):
		drag.global_position = origin + (event.position - start) * Vector2(world.size) / screen.size


func attach(node, parent, blocks = false, script_data = null):
	if not is_instance_valid(parent) or not root:
		node.free()
		return
	history.create_action("Add " + node.name, UndoRedo.MERGE_DISABLE, root)
	history.add_do_method(parent, "add_child", node, true)
	history.add_do_property(node, "owner", root)
	if blocks:
		var code := BlockCode.new()
		code.name = "BlockCode"
		if script_data:
			code.block_script = script_data
		history.add_do_method(node, "add_child", code)
		history.add_do_property(code, "owner", root)
		history.add_do_reference(code)
		history.add_undo_method(node, "remove_child", code)
	history.add_do_reference(node)
	history.add_undo_method(parent, "remove_child", node)
	history.commit_action()
	select_node(node)


func add_sprite():
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://addons/block_code/ui/robot.svg")
	sprite.position = Vector2(world.size) / 2
	attach(sprite, root, true)


func copy_sprite():
	if not actor is Sprite2D:
		return
	var sprite := Sprite2D.new()
	sprite.name = actor.name
	for key in ["texture", "position", "rotation", "scale", "modulate", "flip_h", "flip_v", "offset", "centered", "hframes", "vframes", "frame"]:
		sprite.set(key, actor.get(key))
	sprite.position += Vector2(32, 32)
	var scripts = actor.find_children("*", "BlockCode", false)
	if actor.has_meta("costumes"):
		sprite.set_meta("costumes", actor.get_meta("costumes").duplicate())
	var data = scripts[0].block_script.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) if scripts else null
	attach(sprite, actor.get_parent(), not scripts.is_empty(), data)


func node_dialog():
	var dialog := ConfirmationDialog.new()
	dialog.title = "Add child to " + str(actor.name if actor else "stage")
	var types := OptionButton.new()
	var names := ClassDB.get_inheriters_from_class("Node")
	names.sort()
	types.add_item("Node")
	for type in names:
		if ClassDB.can_instantiate(type) and not type.begins_with("Editor"):
			types.add_item(type)
	dialog.add_child(types)
	dialog.confirmed.connect(
		func():
			var type := types.get_item_text(types.selected)
			var child = ClassDB.instantiate(type)
			child.name = type
			attach(child, actor if actor else root)
	)
	dialog.visibility_changed.connect(
		func():
			if not dialog.visible:
				dialog.queue_free()
	)
	EditorInterface.popup_dialog_centered(dialog, Vector2i(370, 120))


func choose(kind):
	var dialog := EditorFileDialog.new()
	dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.add_filter({"sound": "*.wav,*.ogg,*.mp3", "scene": "*.tscn,*.scn"}.get(kind, "*.png,*.svg,*.webp,*.jpg,*.jpeg"))
	dialog.file_selected.connect(asset.bind(kind, actor))
	dialog.file_selected.connect(func(_path): dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	EditorInterface.popup_dialog_centered_ratio(dialog, 0.65)


func asset(path, kind, target):
	var resource = load(path)
	if not resource or not root:
		return
	match kind:
		"costume":
			if is_instance_valid(target) and target is Sprite2D and resource is Texture2D:
				add_costume(target, resource)
		"sound":
			var player := AudioStreamPlayer.new()
			player.name = "Sound"
			player.stream = resource
			attach(player, target if target else root, true)
		"backdrop":
			var backdrop := Sprite2D.new()
			backdrop.name = "Backdrop"
			backdrop.texture = resource
			backdrop.centered = false
			backdrop.scale = Vector2(world.size) / resource.get_size()
			backdrop.z_index = -100
			attach(backdrop, root)
		"scene":
			if path != root.scene_file_path and resource is PackedScene:
				attach(resource.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), root)


func preview_sound():
	if audio.playing:
		audio.stop()
		listen.text = "Preview sound"
	elif actor is AudioStreamPlayer:
		audio.stream = actor.stream
		audio.play()
		listen.text = "Stop preview"


func update_costumes():
	var textures: Array = actor.get_meta("costumes", []) if actor is Sprite2D else []
	wardrobe.visible = textures.size() > 1
	if last_costumes != textures:
		last_costumes = textures
		wardrobe.clear()
		for item in textures:
			wardrobe.add_item("Costume %d   %s" % [wardrobe.item_count + 1, item.resource_name if item.resource_name else item.resource_path.get_file()])
			wardrobe.set_item_metadata(wardrobe.item_count - 1, item)
	if wardrobe.visible:
		wardrobe.select(textures.find(actor.texture))


func add_costume(target: Sprite2D, texture: Texture2D):
	var textures: Array = target.get_meta("costumes", []).duplicate()
	for item in [target.texture, texture]:
		if item and not item in textures:
			textures.append(item)
	history.create_action("Add costume", UndoRedo.MERGE_DISABLE, target)
	history.add_do_method(target, "set_meta", "costumes", textures)
	if target.has_meta("costumes"):
		history.add_undo_method(target, "set_meta", "costumes", target.get_meta("costumes"))
	else:
		history.add_undo_method(target, "remove_meta", "costumes")
	history.add_do_property(target, "texture", texture)
	history.add_undo_property(target, "texture", target.texture)
	history.commit_action()


func new_stage():
	var dialog := EditorFileDialog.new()
	dialog.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.add_filter("*.tscn")
	dialog.current_file = "stage.tscn"
	dialog.file_selected.connect(create_stage.bind(dialog))
	dialog.canceled.connect(dialog.queue_free)
	EditorInterface.popup_dialog_centered_ratio(dialog, 0.65)


func paint():
	if not actor is Sprite2D:
		return
	var dialog := preload("res://addons/block_code/ui/paint.gd").new()
	dialog.setup(actor.texture)
	var target := actor
	dialog.painted.connect(
		func(texture):
			if is_instance_valid(target):
				add_costume(target, texture)
	)
	EditorInterface.popup_dialog_centered(dialog, Vector2i(580, 540))


func create_stage(path: String, dialog: EditorFileDialog):
	dialog.queue_free()
	if FileAccess.file_exists(path):
		push_warning("Choose a new scene name. Existing scenes are left intact.")
		return
	var scene := PackedScene.new()
	var node := Node2D.new()
	node.name = "Stage"
	scene.pack(node)
	node.free()
	if ResourceSaver.save(scene, path) == OK:
		EditorInterface.get_resource_filesystem().update_file(path)
		EditorInterface.open_scene_from_path(path)
		EditorInterface.set_main_screen_editor("Blocks")


func open_waveform():
	audio.stop()
	listen.text = "Preview sound"
	var target := actor
	var dialog := Waveform.new()
	dialog.setup(target.stream)
	dialog.applied.connect(func(result): change(target, "stream", result))
	EditorInterface.popup_dialog_centered(dialog, Vector2i(740, 360))
	return dialog


func run_scene():
	stop_stack()
	EditorInterface.play_current_scene()


func stop_all():
	stop_stack()
	if EditorInterface.is_playing_scene():
		EditorInterface.stop_playing_scene()


func preview_stack(block: Block, commands: Array):
	var toggle_off := preview != null and preview_block == block
	stop_stack()
	if toggle_off or commands.is_empty():
		return
	refresh()
	preview_status.show()
	if not actor is Sprite2D or actor.get_parent() != root or actor.get_parent().get("transform") != Transform2D.IDENTITY:
		preview_status.text = "Use Run to test this node. Stack previews support stage sprites."
		return
	var trial := StackPreview.new()
	var unsupported := trial.begin(commands, actor.transform, Vector2(world.size))
	if unsupported:
		preview_status.text = "Use Run to test this stack with %s." % unsupported
		return
	preview = trial
	preview_block = block
	preview_sprite = actor
	preview_linger = 0.8
	preview_status.text = "Previewing stack   ·   Click again to stop"
	update_stack(0)


func update_stack(delta: float):
	if not is_instance_valid(preview_sprite) or not is_instance_valid(preview_block) or not preview_block.is_visible_in_tree() or actor != preview_sprite:
		stop_stack()
		return
	if not preview.advance(delta):
		preview_linger -= delta
		if preview_linger <= 0:
			stop_stack()
			return
	# Render only. Inspector properties, the saved scene and undo history stay untouched.
	RenderingServer.canvas_item_set_transform(preview_sprite.get_canvas_item(), preview.pose)
	preview_status.text = preview.speech if preview.speech else "Previewing stack   ·   Click again to stop"
	screen.queue_redraw()


func stop_stack():
	if is_instance_valid(preview_sprite):
		RenderingServer.canvas_item_set_transform(preview_sprite.get_canvas_item(), preview_sprite.transform)
	preview_sprite = null
	preview_block = null
	preview = null
	preview_status.hide()
	screen.queue_redraw()


func _exit_tree():
	stop_stack()
