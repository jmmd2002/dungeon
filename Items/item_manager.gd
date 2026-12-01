class_name ItemManager
extends Node3D

const ITEM: PackedScene = preload(P.ITEM)
const SWORD: PackedScene = preload(P.SWORD)
const SCENES: Array[PackedScene] = [ITEM, SWORD]

@export var spawner: MultiplayerSpawner
var _next_id: int = 1 # items id

func _enter_tree() -> void:
	Game.items = self

func _exit_tree() -> void:
	Game.items = null

func _ready() -> void:
	for scene: PackedScene in SCENES:
		spawner.add_spawnable_scene(scene.resource_path)
	NW.server_started.connect(_on_server_started)

func _on_server_started() -> void:
	# Test items until the facility spawns them
	spawn_item(ITEM, Vector3(0, 0.15, 0))
	spawn_item(SWORD, Vector3(1, 0.04, 0))

# Host only
func spawn_item(scene: PackedScene, spawn_position: Vector3) -> Item:
	var item: Item = scene.instantiate()
	item.name = str(_next_id)
	_next_id += 1
	item.position = spawn_position
	add_child(item, true)
	return item

# Returns null if there's no item with this ID, so it's safe to use with IDs from clients
func get_item(id: int) -> Item:
	return get_node_or_null(str(id)) as Item
