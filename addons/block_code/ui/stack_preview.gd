@tool
extends RefCounted

# Only interpret literal commands here. Project code must run in the game process.
const COMMANDS := ["steps", "turn", "go_xy", "edge_bounce", "glide", "wait_seconds", "say", "for", "forever"]
var pose: Transform2D
var bounds: Vector2
var speech := ""
var stack := []
var remaining := 0.0
var duration := 0.0
var from: Vector2
var to: Vector2


func begin(commands: Array, initial: Transform2D, size: Vector2) -> String:
	var unsupported := validate(commands)
	if unsupported:
		return unsupported
	pose = initial
	bounds = size
	stack = [{"body": commands, "index": 0, "count": 1}]
	return ""


func validate(commands: Array) -> String:
	for command in commands:
		if not command.data.name in COMMANDS:
			return str(command.data.name)
		for value in command.arguments.values():
			if typeof(value) not in [TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
				return "calculated inputs"
		var unsupported := validate(command.children)
		if unsupported:
			return unsupported
	return ""


func advance(delta: float) -> bool:
	if remaining > 0:
		remaining = maxf(0, remaining - delta)
		pose.origin = from.lerp(to, 1.0 - remaining / duration)
		if remaining > 0:
			return true
		speech = ""
	# Yield between loop iterations and bound work even for deeply nested scripts.
	for budget in 64:
		if stack.is_empty():
			return false
		var frame: Dictionary = stack.back()
		if frame.index >= frame.body.size():
			if frame.count == 1:
				stack.pop_back()
				continue
			if frame.count > 1:
				frame.count -= 1
			frame.index = 0
			return true
		var block = frame.body[frame.index]
		frame.index += 1
		var args: Dictionary = block.arguments
		match block.data.name:
			&"steps":
				pose.origin += Vector2.RIGHT.rotated(pose.get_rotation()) * args.steps
			&"turn":
				pose = pose.rotated_local(deg_to_rad(args.angle))
			&"go_xy":
				pose.origin = Vector2(args.x, args.y)
			&"edge_bounce":
				var direction := Vector2.RIGHT.rotated(pose.get_rotation())
				for axis in 2:
					if (pose.origin[axis] < 0 and direction[axis] < 0) or (pose.origin[axis] > bounds[axis] and direction[axis] > 0):
						direction[axis] *= -1
				pose = Transform2D(direction.angle(), pose.get_scale(), pose.get_skew(), pose.origin)
			&"for", &"forever":
				var forever: bool = block.data.name == &"forever"
				var count := -1 if forever else int(args.number)
				if forever or count > 0:
					stack.append({"body": block.children, "index": 0, "count": count})
			&"wait_seconds", &"glide", &"say":
				from = pose.origin
				to = Vector2(args.x, args.y) if block.data.name == &"glide" else from
				speech = str(args.get("words", ""))
				duration = maxf(0.001, args.get("time", args.get("seconds", 0.0)))
				remaining = duration
				return true
	return true
