class_name Interactor
extends RayCast3D

const REACH: float = 2.0
const REACH_TOLERANCE: float = 1.0 # Positions lag on the host, so allow some slack

@onready var player: Player = owner as Player


func _ready() -> void:
	# Interact range
	target_position = Vector3(0, 0, -REACH)

func _process(_delta: float) -> void:
	if not is_multiplayer_authority():
		return # end early if not controlling

	var target: Object = get_collider()
	if not target is Interactable or not player.can_act():
		Game.hud.reset_prompt()
		return # nothing to interact with

	Game.hud.show_prompt(target.get_prompt())


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return # end early if not controlling
	if not player.can_act():
		return

	var target: Object = get_collider()
	if not target is Interactable:
		return # nothing to interact with

	# Items
	if event.is_action_pressed("pick_up") and target.get_parent() is Item:
		player.inventory.try_pickup(target.get_parent())

	# Others
	elif event.is_action_pressed("interact") and target.prompts.has(&"interact"):
		target.interact(player)

#############################3
# Getters
#############################3

func can_reach(point: Vector3) -> bool:
	return global_position.distance_to(point) <= REACH + REACH_TOLERANCE
