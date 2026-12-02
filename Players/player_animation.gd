class_name PlayerAnimation
extends Node

const BLEND_SPEED: float = 25.0
const AIR_SPEED: float = 1.5
const LAND_SPEED: float = 0.05
const LAND_TIME: float = 0.05
const MOVE_STATE: StringName = &"move"
const AIR_STATE: StringName = &"air"
const DEAD_STATE: StringName = &"dead"

@export var animation_tree: AnimationTree
@export var head_look: LookAtModifier3D

@onready var player: Player = owner as Player
@onready var _playback: AnimationNodeStateMachinePlayback = animation_tree.get(&"parameters/playback")

var _blend: Vector2 = Vector2.ZERO
var _in_air: bool = false
var _still_time: float = 0.0


# Runs on every machine for every player, using the velocity each player syncs
func _physics_process(delta: float) -> void:
	if player.is_dead():
		head_look.active = false
		_travel(DEAD_STATE)
		return

	_update_in_air(delta)
	_travel(AIR_STATE if _in_air else MOVE_STATE)

	var local_velocity: Vector3 = player.global_basis.inverse() * player.velocity
	var target: Vector2 = Vector2(local_velocity.x, -local_velocity.z)
	_blend = _blend.move_toward(target, BLEND_SPEED * delta)
	animation_tree.set(&"parameters/move/blend_position", _blend)

func _update_in_air(delta: float) -> void:
	var vertical: float = absf(player.velocity.y)
	if vertical > AIR_SPEED:
		_in_air = true
		_still_time = 0.0
	elif vertical < LAND_SPEED:
		_still_time += delta
		if _still_time >= LAND_TIME:
			_in_air = false
	else:
		_still_time = 0.0

func _travel(state: StringName) -> void:
	if _playback.get_current_node() != state:
		_playback.travel(state)
