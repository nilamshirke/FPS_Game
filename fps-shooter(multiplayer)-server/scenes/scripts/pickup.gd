extends Node3D
class_name Pickup

@onready var cooldown_timer: Timer = $CooldownTimer

enum PickupTypes{
	HEALTH,
	GRENADE
}

@export var pickup_type = PickupTypes.HEALTH
@export var cooldown_time = 30.0

var lobby : Lobby
var is_picked = false

func _ready() -> void:
	cooldown_timer.wait_time = cooldown_time

func _on_area_3d_body_entered(player: Node3D) -> void:
	if is_picked: return
	
	match pickup_type:
		PickupTypes.HEALTH:
			if player.current_health < player.MAX_HEALTH:
				player.change_health(50)
				picked_up(player)
		PickupTypes.GRENADE:
			player.update_grenades_left(player.grenades_left + 1)
			picked_up(player)

func picked_up(player):
	is_picked = true
	cooldown_timer.start()
	lobby.pickup_cooldown_started(name)
	lobby.play_pickup_fx(player.name.to_int(), pickup_type)

func _on_cooldown_timer_timeout() -> void:
	is_picked = false
	lobby.pickup_cooldown_ended(name)
