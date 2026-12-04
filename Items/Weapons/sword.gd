class_name Sword
extends Item

signal swung(holder_id: int) # play the swing visuals

const REACH: float = 2.0
const COOLDOWN: float = 0.6
const WINDUP_TIME: float = 0.15
const STRIKE_TIME: float = 0.08
const RECOVER_TIME: float = 0.3
const WINDUP_ROTATION: Vector3 = Vector3(1.3, -0.4, 0.3)
const WINDUP_POSITION: Vector3 = Vector3(0.1, 0.15, 0.1)
const STRIKE_ROTATION: Vector3 = Vector3(-1.0, 0.6, -0.3)
const STRIKE_POSITION: Vector3 = Vector3(-0.2, -0.15, -0.15)

@export var damage: DamageEffect

var _next_swing_time: float = 0.0
var _swing_tween: Tween

func _ready() -> void:
	super()
	swung.connect(_play_swing)

func use(user: Player) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _next_swing_time:
		return # Still recovering from the last swing
	_next_swing_time = now + COOLDOWN
	_announce_swing.rpc(user.name.to_int())

	await get_tree().create_timer(WINDUP_TIME).timeout
	if not is_instance_valid(user) or user.is_dead() or not is_held:
		return
	var target: Player = _find_target(user)
	if target != null:
		target.apply_effect(damage)

func _find_target(user: Player) -> Player:
	var from: Vector3 = user.view.global_position
	var to: Vector3 = from - user.view.global_basis.z * REACH
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 1, [user.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as Player # null for a miss, a wall or anything else

@rpc("authority", "call_local", "reliable")
func _announce_swing(holder_id: int) -> void:
	swung.emit(holder_id)

func _play_swing(holder_id: int) -> void:
	if holder_id != multiplayer.get_unique_id():
		return
	if _swing_tween != null:
		_swing_tween.kill()
	_swing_tween = create_tween()
	_swing_tween.tween_property(self, ^"hold_offset", _pose(WINDUP_ROTATION, WINDUP_POSITION), WINDUP_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(self, ^"hold_offset", _pose(STRIKE_ROTATION, STRIKE_POSITION), STRIKE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(self, ^"hold_offset", Transform3D.IDENTITY, RECOVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _pose(rotation_euler: Vector3, offset: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rotation_euler), offset)
