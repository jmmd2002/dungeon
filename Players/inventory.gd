class_name Inventory
extends Node

signal changed

const SIZE: int = 4
const LEFT_HAND: int = SIZE # left hand item slot

# Item IDs stored in inv; 0 means empty
# Host sets each players inventory
var slots: PackedInt32Array = PackedInt32Array():
	set(value):
		slots = value
		changed.emit()
var selected_slot: int = 0:
	set(value):
		selected_slot = value
		changed.emit()

# Inventory owner
@onready var player: Player = get_parent() as Player


#############################
# Setup and logic loop
#############################

func _init() -> void:
	slots.resize(SIZE + 1) # +1 for left hand

func _process(_delta: float) -> void:

	# Show selected item
	for slot: int in SIZE:
		var item: Item = Game.items.get_item(slots[slot]) # null for empty slots
		if item != null:
			item.follow_hand(player.hold_point.global_transform, slot == selected_slot)
	var left_item: Item = Game.items.get_item(slots[LEFT_HAND])
	if left_item != null:
		left_item.follow_hand(player.left_hold_point.global_transform, not is_left_hand_blocked())

##############################
# Getters
##############################

# null if the selected slot is empty or not spawned
func get_held_item() -> Item:
	return Game.items.get_item(slots[selected_slot])

func is_left_hand_blocked() -> bool:
	var held: Item = get_held_item()
	return held != null and held.two_handed

#############################
# Setters
#############################

func try_pickup(item: Item) -> void:
	_pickup.rpc_id(1, item.name.to_int(), selected_slot)


#############################
# Item control
#############################

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or not player.can_act():
		return # end early if not controlling

	if event.is_action_pressed("drop"):
		_drop_item()
	elif event.is_action_pressed("slot_next"):
		_select_slot(selected_slot + 1)
	elif event.is_action_pressed("slot_previous"):
		_select_slot(selected_slot - 1)
	elif event.is_action_pressed("swap_left_hand"):
		_swap_left_hand.rpc_id(1, selected_slot)
	elif event.is_action_pressed("use_right"):
		_try_use(selected_slot)
	elif event.is_action_pressed("use_left"):
		_try_use(LEFT_HAND)
	else:
		var slot: int = _number_key_slot(event)
		if slot != -1:
			_select_slot(slot)
			
func _select_slot(slot: int) -> void:
	selected_slot = posmod(slot, SIZE) # wrap around

func _drop_item() -> void:
	if get_held_item() != null:
		_drop.rpc_id(1, selected_slot)

func _try_use(slot: int) -> void:
	if slots[slot] != 0:
		_use.rpc_id(1, slot)

# Host controlls pickups
@rpc("any_peer", "call_local", "reliable")
func _pickup(item_id: int, slot: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return # Players can only ask for themselves
	if slot < 0 or slot >= SIZE:
		return # Bad request
	var item: Item = Game.items.get_item(item_id)
	if item == null:
		return # Bad request
	if not player.interactor.can_reach(item.global_position):
		return # Item is too far away
	if not item.request_pickup():
		return # Someone else already has it

	var target_slot: int = _free_slot(slot)
	if target_slot == -1: # Inventory full: swap with the held item
		target_slot = slot
		_release(slot)
	_set_slot(target_slot, item_id)

# Host controls moving items between the selected slot and the left hand
@rpc("any_peer", "call_local", "reliable")
func _swap_left_hand(slot: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return # Players can only ask for themselves
	if slot < 0 or slot >= SIZE:
		return # Bad request
	if slots[slot] == 0 and slots[LEFT_HAND] == 0:
		return # Nothing to move
	var moving: Item = Game.items.get_item(slots[slot])
	if moving != null and moving.two_handed:
		return # Two-handed items can't go in one hand

	# One new array so the sync sends a single change
	var new_slots: PackedInt32Array = slots.duplicate()
	new_slots[slot] = slots[LEFT_HAND]
	new_slots[LEFT_HAND] = slots[slot]
	slots = new_slots


# Host controlls drops
@rpc("any_peer", "call_local", "reliable")
func _drop(slot: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return # Players can only ask for themselves
	if slot < 0 or slot >= SIZE:
		return # Bad request
	if slots[slot] == 0:
		return # Slot is empty
	_release(slot)

# Host controls item use
@rpc("any_peer", "call_local", "reliable")
func _use(slot: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return # Players can only ask for themselves
	if slot < 0 or slot > LEFT_HAND:
		return # Bad request
	if slot == LEFT_HAND and is_left_hand_blocked():
		return # Both hands are on a two-handed item
	var item: Item = Game.items.get_item(slots[slot])
	if item == null:
		return # Slot is empty
	item.use(player)

##############################
# Internal helpers
##############################

func _number_key_slot(event: InputEvent) -> int:
	for slot: int in SIZE:
		if event.is_action_pressed("slot_%d" % (slot + 1)):
			return slot
	return -1

func _set_slot(slot: int, item_id: int) -> void:

	# New array for sync to see the change
	var new_slots: PackedInt32Array = slots.duplicate()
	new_slots[slot] = item_id
	slots = new_slots

func _free_slot(preferred: int) -> int:
	# Find next free slot or -1 if inventory is full
	if slots[preferred] == 0:
		return preferred
	for slot: int in SIZE:
		if slots[slot] == 0:
			return slot
	return -1

func _release(slot: int) -> void:
	# Release an empty slot
	assert(slots[slot] != 0, "Releasing an empty slot")
	var item: Item = Game.items.get_item(slots[slot])
	_set_slot(slot, 0)
	item.request_drop()
