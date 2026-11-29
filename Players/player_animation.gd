class_name PlayerAnimation
extends Node

const IDLE_BELOW: float = 0.3 # m/s; slower than this counts as standing still
const RUN_ABOVE: float = 2.5 # m/s; faster than this uses the running animation
const BLEND_TIME: float = 0.2 # Seconds to fade between animations
const SMOOTHING: float = 10.0 # Higher reacts faster; lower hides network jitter

@export var animation_player: AnimationPlayer

@onready var player: Player = owner as Player

var _last_position: Vector3
var _speed: float = 0.0


func _ready() -> void:
	_last_position = player.global_position

# Runs on every machine for every player, using positions they already sync
func _physics_process(delta: float) -> void:
	var moved: Vector3 = player.global_position - _last_position
	_last_position = player.global_position
	moved.y = 0.0 # Falling and jumping aren't walking

	var current_speed: float = moved.length() / delta
	_speed = lerpf(_speed, current_speed, minf(SMOOTHING * delta, 1.0))

	if player.is_dead():
		return # Death pose is handled by the player for now
	_play(_choose_animation())

func _choose_animation() -> StringName:
	if _speed < IDLE_BELOW:
		return &"idle"
	if _speed > RUN_ABOVE:
		return &"running"
	return &"walking"

func _play(animation: StringName) -> void:
	if animation_player.current_animation != animation:
		animation_player.play(animation, BLEND_TIME)
