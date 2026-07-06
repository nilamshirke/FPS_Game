extends Area3D
class_name Hitbox

@export var damage_multiplier = 1.0

var player

func _ready() -> void:
	monitoring = false
	
	collision_layer = 4
	collision_mask = 0
