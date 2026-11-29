class_name Interactable
extends Area3D

signal interacted(player: Player)

@export var prompts: Dictionary[StringName, String] = {}

@onready var shape: CollisionShape3D = $CollisionShape3D

func get_prompt() -> String:
	var lines: PackedStringArray = []
	for action: StringName in prompts:
		lines.append("[%s] %s" % [Helpers.key(action), prompts[action]])
	return "\n".join(lines)

func interact(player: Player) -> void:
	interacted.emit(player)

func set_enabled(enabled: bool) -> void:
	shape.disabled = not enabled
