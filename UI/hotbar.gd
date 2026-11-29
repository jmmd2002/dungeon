class_name Hotbar
extends HBoxContainer

const SLOT: PackedScene = preload(P.HOTBAR_SLOT)

var _inventory: Inventory
var _left_hand_box: HotbarSlot
var _slot_boxes: Array[HotbarSlot] = []

func watch(inventory: Inventory) -> void:
	_inventory = inventory # load inv

	# Added first, so the HBoxContainer puts it on the left
	_left_hand_box = SLOT.instantiate()
	add_child(_left_hand_box)

	for i: int in Inventory.SIZE:
		var box: HotbarSlot = SLOT.instantiate()
		add_child(box) #add slots
		_slot_boxes.append(box)
	# Repaint when inventory changes
	inventory.changed.connect(_refresh) 
	_refresh()

func _refresh() -> void:
	var left_item: Item = Game.items.get_item(_inventory.slots[Inventory.LEFT_HAND])
	_left_hand_box.show_slot(Helpers.key(&"swap_left_hand"), left_item, true) # Always bright: it's always held

	for slot: int in Inventory.SIZE:
		var item: Item = Game.items.get_item(_inventory.slots[slot])
		_slot_boxes[slot].show_slot(str(slot + 1), item, slot == _inventory.selected_slot)
