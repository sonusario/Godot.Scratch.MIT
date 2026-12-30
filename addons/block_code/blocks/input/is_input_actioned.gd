@tool
extends BlockExtension

const OptionData = preload("res://addons/block_code/code_generation/option_data.gd")


func get_defaults() -> Dictionary:
	var inputmap_actions = _get_inputmap_actions()
	return {"action_name": OptionData.new(inputmap_actions)}


static func _get_inputmap_actions() -> Array[StringName]:
	var inputmap_actions: Array[StringName]

	# Read project bindings without resetting the editor's active shortcuts.
	for setting in ProjectSettings.get_property_list():
		if setting.name.begins_with("input/"):
			inputmap_actions.append(setting.name.trim_prefix("input/"))
	return inputmap_actions
