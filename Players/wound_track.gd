class_name WoundTrack
extends Node

signal changed # emit when player takes damage
signal died # emit when player dies

@export var max_wounds: int = 3 # This many major wounds is lethal


var minor: float = 0.0: # minor wounds -> full creates a major wound
	set(value):
		minor = value
		changed.emit()
var wounds: int = 0: # major wounds; max_wounds = death
	set(value):
		var was_dead: bool = is_dead()
		wounds = value
		changed.emit()
		if is_dead() and not was_dead:
			died.emit()


func is_dead() -> bool:
	return wounds >= max_wounds

func take_hit(damage: DamageEffect) -> void:
	assert(multiplayer.is_server(), "Only the host changes wounds")
	if is_dead():
		return
	match damage.severity:
		DamageEffect.Severity.MINOR:
			_add_minor(damage.amount)
		DamageEffect.Severity.MAJOR:
			_add_wound()
		DamageEffect.Severity.LETHAL:
			wounds = max_wounds
	print("%s %s: minor %.2f, wounds %d/%d" % [get_parent().name, name, minor, wounds, max_wounds])

func _add_minor(amount: float) -> void:
	var total: float = minor + amount
	if total >= 1.0: # Meter is full: it becomes a major wound
		total -= 1.0 # wrap around to the remainder
		_add_wound()
	minor = total

func _add_wound() -> void:
	wounds = mini(wounds + 1, max_wounds)
