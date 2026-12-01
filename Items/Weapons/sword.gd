class_name Sword
extends Item


func use(user: Player) -> void:
	print("%s swung %s" % [user.name, display_name])
