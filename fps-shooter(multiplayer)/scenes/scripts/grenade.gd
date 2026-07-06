extends Node3D
class_name Grenade

func _ready() -> void:
	AudioManager.play_sfx(AudioManager.SFXKeys.GRENADE_THROW, global_position, 0.1)

func lerp_tform(old_data, new_data, lerp_weight):
	transform = old_data.tform.interpolate_with(new_data.tform, lerp_weight)
