class_name PlayerAnimation
extends Node

const BLEND_SPEED: float = 25.0
const DEAD_STATE: StringName = &"dead"

@export var animation_tree: AnimationTree
@export var head_look: LookAtModifier3D

@onready var player: Player = owner as Player
@onready var _playback: AnimationNodeStateMachinePlayback = animation_tree.get(&"parameters/playback")

var _blend: Vector2 = Vector2.ZERO


# Runs on every machine for every player, using the velocity each player syncs
func _physics_process(delta: float) -> void:
	if player.is_dead():
		head_look.active = false
		if _playback.get_current_node() != DEAD_STATE:
			_playback.travel(DEAD_STATE)
		return

	var local_velocity: Vector3 = player.global_basis.inverse() * player.velocity
	var target: Vector2 = Vector2(local_velocity.x, -local_velocity.z)
	_blend = _blend.move_toward(target, BLEND_SPEED * delta)
	animation_tree.set(&"parameters/move/blend_position", _blend)
