class_name Spectator
extends SpringArm3D

const KEYS: int = 4 # spectate_1 to spectate_4 actions

@onready var player: Player = owner as Player
@onready var camera: Camera3D = $Camera3D

var _watched: Player = null

func _ready() -> void:
	add_excluded_object(player.get_rid()) # Don't let our own body push the camera in

func start() -> void:
	_watch(player) # fan out to third person

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or not player.is_dead():
		return

	var players: Array[Player] = Game.players.get_players()
	for i: int in mini(players.size(), KEYS): # spectate other players
		if event.is_action_pressed("spectate_%d" % (i + 1)):
			_watch(players[i])

func _watch(target: Player) -> void:
	if _watched != null and _watched != player:
		_watched.tree_exiting.disconnect(_watch_self)
	_watched = target

	if target == player:
		camera.current = true
	else:
		target.view.current = true
		target.tree_exiting.connect(_watch_self) # They left the game

func _watch_self() -> void:
	_watch(player)
