class_name PlayerManager
extends Node3D

const PLAYER: PackedScene = preload(P.PLAYER)

@export var spawner: MultiplayerSpawner

#############################
# Initialization
#############################

func _enter_tree() -> void:
	Game.players = self

func _exit_tree() -> void:
	Game.players = null

func _ready() -> void:
	spawner.spawn_function = _create_player
	NW.server_started.connect(_on_server_started)

func _on_server_started() -> void:
	multiplayer.peer_connected.connect(add_player)
	multiplayer.peer_disconnected.connect(remove_player)
	add_player(1) # The host is always peer 1

func _create_player(data: Array) -> Player:
	var player: Player = PLAYER.instantiate()
	player.name = str(data[0])
	player.position = data[1]
	return player

####################################
# API
####################################

func add_player(id: int) -> void:
	var spawn_position: Vector3 = Vector3(randf_range(-3, 3), 5, randf_range(-3, 3))
	spawner.spawn([id, spawn_position])

func remove_player(id: int) -> void:
	var player: Player = get_player(id)
	for item_id: int in player.inventory.slots:
		var item: Item = Game.items.get_item(item_id)
		if item != null:
			item.queue_free() # Items disappear with the player, and the spawner removes them everywhere
	player.queue_free()

func get_player(id: int) -> Player:
	return get_node(str(id)) as Player

func get_players() -> Array[Player]:
	var players: Array[Player] = []
	players.assign(get_children())
	return players
