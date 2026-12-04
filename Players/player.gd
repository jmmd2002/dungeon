class_name Player
extends CharacterBody3D

const DEBUG_EFFECT: Effect = preload(P.DEBUG_EFFECT)

const WALK_SPEED: float = 4.0
const JUMP_VELOCITY: float = 4.5
const MAX_LOOK_ANGLE: float = 1.4

const DEAD_HEIGHT: float = -0.5 # Lying down

@onready var head: Node3D = $Head
@onready var view: Camera3D = $Head/View
@onready var interactor: Interactor = $Head/View/InteractRay
@onready var hold_point: Marker3D = $Head/View/HoldPoint
@onready var left_hold_point: Marker3D = $Head/View/LeftHoldPoint
@onready var right_hand_point: Marker3D = $Model/Armature/GeneralSkeleton/RightHand/HandPoint
@onready var left_hand_point: Marker3D = $Model/Armature/GeneralSkeleton/LeftHand/HandPoint
@onready var inventory: Inventory = $Inventory
@onready var spectator: Spectator = $ThirdPerson

@onready var model: Node3D = $Model

@onready var body: WoundTrack = $Body
@onready var mind: WoundTrack = $Mind

#############################
# Setup and logic loop
#############################

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int()) # Player controller by the player
	$HostSync.set_multiplayer_authority(1) # Host controls

func _ready() -> void:
	view.current = is_multiplayer_authority() # set correct view
	if is_multiplayer_authority() and get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED #hide mouse
	
	# Check death
	body.died.connect(_die)
	mind.died.connect(_die)
	if is_dead():
		_die() # A player who joins late may spawn already dead
	
	# Draw HUD
	if is_multiplayer_authority():
		Game.hud.watch(self)
		_set_model_visible(false)


#############################
# Player control
#############################

func _physics_process(delta: float) -> void:

	if not is_multiplayer_authority():
		return # end early if not controlling

	# Move the player in the direction its facing
	var input: Vector2 = Vector2.ZERO
	if can_move():
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = transform.basis * Vector3(input.x, 0, input.y) # rotate to player
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	move_and_slide()

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor() and can_move():
		velocity.y = JUMP_VELOCITY

	# Gravity
	if not is_on_floor():
		velocity.y -= G.G * delta


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return # end early if not controlling

	if event is InputEventMouseMotion:
		_look(event)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Esc frees the mouse
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # Clicking captures it again
	elif OS.is_debug_build() and event.is_action_pressed("debug_effect"):
		_debug_effect.rpc_id(1)


# Turn the body left/right and tilt the head up/down
func _look(event: InputEventMouseMotion) -> void:
	if not can_look():
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	rotate_y(-event.relative.x * G.mouse_sensitivity)
	head.rotate_x(-event.relative.y * G.mouse_sensitivity)
	head.rotation.x = clampf(head.rotation.x, -MAX_LOOK_ANGLE, MAX_LOOK_ANGLE)

#############################
# Effects
#############################

func is_dead() -> bool:
	return body.is_dead() or mind.is_dead()

func _die() -> void:
	head.position.y = DEAD_HEIGHT

	if is_multiplayer_authority():
		_set_model_visible(true)
		spectator.start() # start spectator view

func apply_effect(effect: Effect) -> void:
	assert(multiplayer.is_server(), "Only the host applies effects")
	if is_dead():
		return # Dead players ignore effects
	effect.apply(self)

@rpc("any_peer", "call_local", "reliable")
func _debug_effect() -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return # Players can only hit themselves
	apply_effect(DEBUG_EFFECT)

##############################
# Player checks
##############################

func can_move() -> bool:
	return not is_dead()

func can_look() -> bool:
	return not is_dead()

func can_act() -> bool: # Use items and interact
	return not is_dead()

func get_hand_transform(left: bool) -> Transform3D:
	if is_multiplayer_authority():
		return (left_hold_point if left else hold_point).global_transform
	return (left_hand_point if left else right_hand_point).global_transform


############################
# Internal helpers
############################

# Our own body only casts a shadow, so the first-person camera isn't inside our head
func _set_model_visible(visible_to_self: bool) -> void:
	var mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not visible_to_self:
		mode = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for node: Node in model.find_children("*", "MeshInstance3D"):
		(node as MeshInstance3D).cast_shadow = mode
