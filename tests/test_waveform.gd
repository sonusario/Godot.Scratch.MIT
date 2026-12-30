extends GutTest

const Waveform = preload("res://addons/block_code/ui/waveform.gd")


func make_editor(data: PackedByteArray, stereo := false, wide := false):
	var source := AudioStreamWAV.new()
	source.format = AudioStreamWAV.FORMAT_16_BITS if wide else AudioStreamWAV.FORMAT_8_BITS
	source.stereo = stereo
	source.mix_rate = 22050
	source.data = data
	var editor = Waveform.new()
	add_child_autofree(editor)
	editor.setup(source)
	return editor


func test_select_trim_and_delete():
	var original := PackedByteArray([0, 55, 100, 200, 255])
	var editor = make_editor(original)
	editor.plot.size = Vector2(600, 160)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position.x = 390
	editor.select_range(event)
	var motion := InputEventMouseMotion.new()
	motion.position.x = 130
	editor.select_range(motion)
	assert_eq(editor.output(true).data, PackedByteArray([55, 100, 200]))
	editor.edit("Trim")
	assert_eq(editor.output().data, PackedByteArray([55, 100, 200]))
	editor.undo_edit()
	editor.edit("Delete")
	assert_eq(editor.output().data, PackedByteArray([0, 255]))
	editor.edit("Delete")
	assert_eq(editor.frames, 2)
	assert_eq(editor.sound.data, original)
	editor.undo_edit()
	assert_eq(editor.output().data, original)


func test_stereo_reverse_fade_and_undo():
	var original := PackedByteArray()
	original.resize(12)
	for i in 3:
		original.encode_s16(i * 4, 1000 * (i + 1))
		original.encode_s16(i * 4 + 2, -2000 * (i + 1))
	var editor = make_editor(original, true, true)
	editor.edit("Reverse")
	assert_eq(editor.samples.decode_s16(0), 3000)
	assert_eq(editor.samples.decode_s16(2), -6000)
	editor.edit("Fade out")
	assert_eq(editor.samples.decode_s16(6), -2000)
	assert_eq(editor.samples.decode_s16(8), 0)
	editor.undo_edit()
	editor.edit("Fade in")
	assert_eq(editor.samples.decode_s16(0), 0)
	assert_eq(editor.samples.decode_s16(10), -2000)
	assert_eq(editor.output().mix_rate, 22050)
	assert_true(editor.output().stereo)
	assert_eq(editor.sound.data, original)


func test_signed_8_bit_and_format_guard():
	var editor = make_editor(PackedByteArray([128, 156, 255]))
	editor.edit("Fade in")
	assert_eq(editor.output().data, PackedByteArray([0, 206, 255]))
	editor.edit("Silence")
	assert_eq(editor.output().data, PackedByteArray([0, 0, 0]))
	assert_false(Waveform.supported(AudioStreamMP3.new()))
	assert_false(Waveform.supported(AudioStreamWAV.new()))
	assert_true(Waveform.supported(editor.sound))
