extends PlayerCharacter
class_name PlayerRemote

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var guns = $Head/Camera3D.get_children()
@onready var gun = guns[gun_idx]
@onready var camera_3d = $Head/Camera3D
@export var username: Label

const ANIM_BLEND_TIME = 1

var gun_idx = 0
var display_name
var team
var main_gun_id
var prev_pos = Vector3.ZERO

func _ready() -> void:
	character_setup()
	update_color()
	update_name_tag()
	guns[2] = guns[main_gun_id]
	change_gun(2)

func set_anim(anim_name):
	if animation_player.assigned_animation == anim_name: return
	animation_player.stop()
	animation_player.play(anim_name, ANIM_BLEND_TIME)

func change_gun(gun_id):
	gun.hide()
	if gun_idx != gun_id:
		AudioManager.play_sfx(AudioManager.SFXKeys.WEAPON_CHANGE, global_position, 0.1)
	gun_idx = gun_id
	gun = guns[gun_idx]
	gun.show()

func update_body_geometry(old_data, new_data, lerp_weight):
	position = lerp(old_data.pos, new_data.pos, lerp_weight)
	rotation.y = lerp_angle(old_data.rot_y, new_data.rot_y, lerp_weight)
	camera_3d.rotation.x = lerp_angle(old_data.rot_x, new_data.rot_x, lerp_weight)
	$MeshInstance3D.mesh.height = lerp(old_data.hy, new_data.hy, lerp_weight)
	$MeshInstance3D.position.y = lerp(old_data.pos_y, new_data.pos_y, lerp_weight)
	$CollisionShape3D.shape.height = lerp(old_data.hy, new_data.hy, lerp_weight)
	$CollisionShape3D.position.y = lerp(old_data.pos_y, new_data.pos_y, lerp_weight)
	$Head.position.y = lerp(old_data.head_y, new_data.head_y, lerp_weight)
	$Eyes.position.y = lerp(old_data.pos_y, new_data.pos_y, lerp_weight) + 0.694
	set_anim(new_data.anim)
	change_gun(new_data.gun)

func update_name_tag():
	username.text = display_name

func play_shoot_fx():
	for i in gun.get_child(0).get_children():
		i.emitting = true
	
	var sfx_key
	
	if gun_idx == 2:
		match main_gun_id:
			0:
				sfx_key = AudioManager.SFXKeys.SHOOT_RIFLE
			1:
				sfx_key = AudioManager.SFXKeys.SHOOT_SNIPER_RIFLE
			2:
				sfx_key = AudioManager.SFXKeys.SHOOT_SHOTGUN
	else:
		match gun_idx:
			3:
				sfx_key = AudioManager.SFXKeys.SHOOT_PISTOL
			4:
				sfx_key = AudioManager.SFXKeys.SHOOT_KNIFE
	
	AudioManager.play_sfx(sfx_key, global_position, 0.1)

func update_color():
	var color = Color(0.0, 0.719, 1.0, 1.0) if team == 0 else Color(0.867, 0.359, 0.203, 1.0)
	$MeshInstance3D.mesh.material.albedo_color = color

func play_footstep_sfx():
	AudioManager.play_sfx(AudioManager.SFXKeys.FOOTSTEP, global_position, 0.2)
