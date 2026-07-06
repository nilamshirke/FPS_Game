extends CharacterBody3D
class_name PlayerServerReal

@onready var animation_player: AnimationPlayer = $AnimationPlayer

const ANIM_BLEND_TIME = 1
const MAX_HEALTH = 100

var current_health = MAX_HEALTH

var lobby
var grenades_left = 2

func set_anim(anim_name):
	if animation_player.assigned_animation == anim_name: return
	animation_player.stop()
	animation_player.play(anim_name, ANIM_BLEND_TIME)

func change_health(amount, maybe_damage_dealer = 0):
	current_health = clampi(current_health + amount, 0, MAX_HEALTH)
	
	if current_health <= 0:
		die(maybe_damage_dealer)
	
	lobby.update_health(name.to_int(), current_health, MAX_HEALTH, amount)

func die(killer_id):
	lobby.player_died(name.to_int(), killer_id)

func update_grenades_left(new_amount):
	grenades_left = new_amount
	lobby.update_grenades_left(name.to_int(), grenades_left)
