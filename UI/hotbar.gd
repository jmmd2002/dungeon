class_name Hotbar
extends HBoxContainer

const SLOT: PackedScene = preload(P.HOTBAR_SLOT)
const LEFT_HAND_GAP: float = 32.0

var _inventory: Inventory
var _left_hand_box: HotbarSlot
var _slot_boxes: Array[HotbarSlot] = []

func watch(inventory: Inventory) -> void:
	_inventory = inventory # load inv

	# Added first, so the HBoxContainer puts it on the left
	_left_hand_box = SLOT.instantiate()
	add_child(_left_hand_box)

	var gap: Control = Control.new()
	gap.custom_minimum_size.x = LEFT_HAND_GAP
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)

	for i: int in Inventory.SIZE:
		var box: HotbarSlot = SLOT.instantiate()
		add_child(box) #add slots
		_slot_boxes.append(box)
	# Repaint when inventory changes
	inventory.changed.connect(_refresh) 
	_refresh()

func _refresh() -> void:

	# Highlight active item slots

	var left_item: Item = Game.items.get_item(_inventory.slots[Inventory.LEFT_HAND])
	var left_active: bool = left_item != null and not _inventory.is_left_hand_blocked()
	_left_hand_box.show_slot(Helpers.key(&"swap_left_hand"), left_item, left_active)

	for slot: int in Inventory.SIZE:
		var item: Item = Game.items.get_item(_inventory.slots[slot])
		_slot_boxes[slot].show_slot(str(slot + 1), item, slot == _inventory.selected_slot)
