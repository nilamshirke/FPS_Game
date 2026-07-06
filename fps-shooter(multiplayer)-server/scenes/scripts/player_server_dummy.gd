extends CharacterBody3D
class_name ServerPlayerDummy

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var head: Node3D = $Head

var hitboxes = []
var id

func _ready() -> void:
	for hitbox in $Hitboxes.get_children():
		hitboxes.append(hitbox.get_rid())
		hitbox.player = self

func set_anim(anim_name, anim_pos):
	animation_player.play(anim_name)
	animation_player.seek(anim_pos, true)
	animation_player.pause()

func update_body_geometry(player_data):
	position = player_data.pos
	rotation.y = player_data.rot_y
	head.rotation.x = player_data.rot_x
	$CollisionShape3D.shape.height = player_data.hy
	$CollisionShape3D.position.y = player_data.pos_y
	if player_data.has("anim_pos") and player_data.anim != "":
		set_anim(player_data.anim, player_data.anim_pos)
	if player_data.is_crouching:
		head.position.y = -0.133
	else:
		head.position.y = 0.398
