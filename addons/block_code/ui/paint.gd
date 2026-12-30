@tool
extends ConfirmationDialog

signal painted(texture: Texture2D)

var pixels: Image
var canvas := TextureRect.new()
var ink := ColorPickerButton.new()
var eraser := CheckButton.new()
var radius := SpinBox.new()
var snapshots: Array[Image] = []
var previous := Vector2.INF


func setup(source: Texture2D):
	title = "Paint costume"
	ok_button_text = "Add costume"
	if source:
		pixels = source.get_image()
	if pixels == null or pixels.is_empty():
		pixels = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	if pixels.is_compressed():
		pixels.decompress()
	pixels.clear_mipmaps()
	pixels.convert(Image.FORMAT_RGBA8)
	var longest := pixels.get_size()[pixels.get_size().max_axis_index()]
	if longest > 512:
		var scale_factor := 512.0 / longest
		pixels.resize(maxi(1, roundi(pixels.get_width() * scale_factor)), maxi(1, roundi(pixels.get_height() * scale_factor)))
	var column := VBoxContainer.new()
	add_child(column)
	var tools := HBoxContainer.new()
	column.add_child(tools)
	ink.color = Color("2fa3ff")
	ink.custom_minimum_size.x = 72
	tools.add_child(ink)
	radius.min_value = 1
	radius.max_value = 64
	radius.value = 4
	radius.prefix = "Radius"
	tools.add_child(radius)
	eraser.text = "Eraser"
	tools.add_child(eraser)
	var undo := Button.new()
	undo.text = "Undo"
	tools.add_child(undo)
	undo.pressed.connect(undo_stroke)
	var clear := Button.new()
	clear.text = "Clear"
	tools.add_child(clear)
	clear.pressed.connect(
		func():
			remember()
			pixels.fill(Color.TRANSPARENT)
			canvas.texture.update(pixels)
	)
	var ratio := AspectRatioContainer.new()
	ratio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ratio.ratio = float(pixels.get_width()) / pixels.get_height()
	column.add_child(ratio)
	var background := ColorRect.new()
	background.color = Color("525967")
	ratio.add_child(background)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.texture = ImageTexture.create_from_image(pixels)
	canvas.mouse_default_cursor_shape = Control.CURSOR_CROSS
	ratio.add_child(canvas)
	canvas.gui_input.connect(stroke)
	confirmed.connect(
		func():
			painted.emit(finish())
			queue_free()
	)
	canceled.connect(queue_free)


func finish() -> Texture2D:
	var costume := PortableCompressedTexture2D.new()
	costume.create_from_image(pixels, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	costume.resource_name = "Painted costume"
	return costume


func remember():
	if snapshots.size() >= 24:
		snapshots.pop_front()
	snapshots.append(pixels.duplicate())


func stroke(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		previous = Vector2.INF
		if not event.pressed:
			return
		remember()
	elif not event is InputEventMouseMotion or not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		return
	var point: Vector2 = event.position * Vector2(pixels.get_size()) / canvas.size
	if previous == Vector2.INF:
		previous = point
	var steps := maxi(1, ceili(previous.distance_to(point)))
	var r := int(radius.value)
	for i in range(1, steps + 1):
		var center := Vector2i(previous.lerp(point, float(i) / steps))
		for y in range(maxi(0, center.y - r), mini(pixels.get_height(), center.y + r + 1)):
			for x in range(maxi(0, center.x - r), mini(pixels.get_width(), center.x + r + 1)):
				if center.distance_squared_to(Vector2i(x, y)) <= r * r:
					pixels.set_pixel(x, y, Color.TRANSPARENT if eraser.button_pressed else ink.color)
	canvas.texture.update(pixels)
	previous = point


func undo_stroke():
	if snapshots:
		pixels = snapshots.pop_back()
		canvas.texture.update(pixels)
