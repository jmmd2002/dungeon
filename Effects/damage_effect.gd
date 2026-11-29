class_name DamageEffect
extends Effect

enum Track { BODY, MIND }
enum Severity { MINOR, MAJOR, LETHAL }

@export var track: Track = Track.BODY
@export var severity: Severity = Severity.MINOR
@export_range(0.0, 1.0, 0.05) var amount: float = 0.25 # Minor only: how much of the meter it fills


func apply(player: Player) -> void:
	var target: WoundTrack = player.body if track == Track.BODY else player.mind
	target.take_hit(self)
