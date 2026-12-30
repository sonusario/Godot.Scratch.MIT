@tool
extends ConfirmationDialog

signal applied(stream: AudioStreamWAV)

var sound: AudioStreamWAV
var samples: PackedByteArray
var stride: int
var frames: int
var first := 0
var last := 0
var anchor := -1
var history: Array = []
var plot := Control.new()
var info := Label.new()
var player := AudioStreamPlayer.new()
var play_button := Button.new()
var undo_button := Button.new()
var peaks := PackedVector2Array()


static func supported(stream: AudioStream) -> bool:
	return stream is AudioStreamWAV and stream.format in [AudioStreamWAV.FORMAT_8_BITS, AudioStreamWAV.FORMAT_16_BITS] and stream.get_length() > 0


func setup(source: AudioStreamWAV):
	title = "Edit sound"
	ok_button_text = "Apply to scene"
	sound = source
	samples = source.data
	stride = (2 if source.stereo else 1) * (2 if source.format == AudioStreamWAV.FORMAT_16_BITS else 1)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var controls := HBoxContainer.new()
	column.add_child(controls)
	controls.add_child(play_button)
	play_button.text = "Play selection"
	play_button.pressed.connect(preview)
	controls.add_spacer(false)
	controls.add_child(info)
	controls.add_spacer(false)
	controls.add_child(undo_button)
	undo_button.text = "Undo"
	undo_button.pressed.connect(undo_edit)
	plot.custom_minimum_size = Vector2(550, 160)
	plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plot.mouse_default_cursor_shape = Control.CURSOR_CROSS
	column.add_child(plot)
	plot.draw.connect(draw_wave)
	plot.gui_input.connect(select_range)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	for label in ["Select all", "Trim", "Delete", "Reverse", "Fade in", "Fade out", "Silence"]:
		var action := Button.new()
		action.text = label
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action.pressed.connect(edit.bind(label))
		actions.add_child(action)
	var hint := Label.new()
	hint.text = "Drag across the waveform to select. Trim keeps only the selection."
	column.add_child(hint)
	add_child(player)
	player.finished.connect(stop_preview)
	confirmed.connect(apply_edit)
	canceled.connect(queue_free)
	refresh(0, samples.size() / stride)


func refresh(start: int, end: int):
	frames = samples.size() / stride
	first = start
	last = end
	undo_button.disabled = history.is_empty()
	get_ok_button().disabled = history.is_empty()
	# Cache a peak envelope to keep pointer motion independent of clip length.
	var bins := mini(1024, frames)
	peaks.resize(bins)
	var width := 2 if sound.format == AudioStreamWAV.FORMAT_16_BITS else 1
	for i in bins:
		var peak := 0.0
		var begin := int(float(i) * frames / bins)
		var finish := int(float(i + 1) * frames / bins)
		for j in range(begin, finish, maxi(1, (finish - begin) / 64)):
			for offset in range(j * stride, (j + 1) * stride, width):
				var level := samples.decode_s16(offset) / 32768.0 if width == 2 else samples.decode_s8(offset) / 128.0
				peak = maxf(peak, absf(level))
		peaks[i] = Vector2((i + 0.5) / bins, peak)
	update_selection()


func update_selection():
	stop_preview()
	info.text = "%.3f – %.3f s   /   %.3f s" % [float(first) / sound.mix_rate, float(last) / sound.mix_rate, float(frames) / sound.mix_rate]
	plot.queue_redraw()


func select_range(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			anchor = -1
			return
		anchor = clampi(int(event.position.x * frames / plot.size.x), 0, frames - 1)
	elif not event is InputEventMouseMotion or anchor < 0:
		return
	var current := clampi(int(event.position.x * frames / plot.size.x), 0, frames - 1)
	first = mini(anchor, current)
	last = maxi(anchor, current) + 1
	update_selection()


func draw_wave():
	var size_px := plot.size
	plot.draw_rect(Rect2(Vector2.ZERO, size_px), Color("151d2c"))
	var unit := size_px.x / frames
	plot.draw_rect(Rect2(first * unit, 0, (last - first) * unit, size_px.y), Color("384784"))
	var mid := size_px.y / 2
	for point in peaks:
		var height := maxf(0.75, mid * point.y)
		var x := point.x * size_px.x
		plot.draw_line(Vector2(x, mid - height), Vector2(x, mid + height), Color("e69bea"), maxf(1, size_px.x / peaks.size()))


func edit(action: String):
	if action == "Select all":
		first = 0
		last = frames
		update_selection()
		return
	if action == "Delete" and last - first == frames:
		return
	var start := first * stride
	var end := last * stride
	history.append([samples, first, last])
	if history.size() > 8:
		history.pop_front()
	# Packed arrays are reference types. Keep previous edits and the source immutable.
	samples = samples.duplicate()
	match action:
		"Trim":
			samples = samples.slice(start, end)
			refresh(0, last - first)
			return
		"Delete":
			samples = samples.slice(0, start) + samples.slice(end)
			refresh(0, samples.size() / stride)
			return
		"Reverse":
			for frame in (last - first) / 2:
				for channel_byte in stride:
					var left := start + frame * stride + channel_byte
					var right := end - (frame + 1) * stride + channel_byte
					var temp := samples[left]
					samples[left] = samples[right]
					samples[right] = temp
		"Fade in", "Fade out", "Silence":
			var width := 2 if sound.format == AudioStreamWAV.FORMAT_16_BITS else 1
			for frame in range(first, last):
				var gain := float(frame - first) / maxi(1, last - first - 1)
				if action == "Fade out":
					gain = 1.0 - gain
				elif action == "Silence":
					gain = 0.0
				for offset in range(frame * stride, (frame + 1) * stride, width):
					if width == 2:
						samples.encode_s16(offset, roundi(samples.decode_s16(offset) * gain))
					else:
						samples.encode_s8(offset, roundi(samples.decode_s8(offset) * gain))
	refresh(first, last)


func undo_edit():
	if history:
		var snapshot = history.pop_back()
		samples = snapshot[0]
		refresh(snapshot[1], snapshot[2])


func output(selection_only := false) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = sound.format
	stream.mix_rate = sound.mix_rate
	stream.stereo = sound.stereo
	stream.data = samples.slice(first * stride, last * stride) if selection_only else samples
	return stream


func stop_preview():
	player.stop()
	play_button.text = "Play selection"


func preview():
	if player.playing:
		stop_preview()
	else:
		player.stream = output(true)
		player.play()
		play_button.text = "Stop"


func apply_edit():
	applied.emit(output())
	queue_free()
