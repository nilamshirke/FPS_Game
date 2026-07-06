extends Node

enum MusicKeys{
	MENU_MUSIC,
	BATTLE_MUSIC
}

enum SFXKeys{
	UI_CLICK,
	PICKUP_HEALTH,
	PICKUP_GRENADE,
	SHOOT_PISTOL,
	SHOOT_KNIFE,
	SHOOT_SHOTGUN,
	SHOOT_SNIPER_RIFLE,
	SHOOT_RIFLE,
	FOOTSTEP,
	JUMP,
	GRENADE_THROW,
	GRENADE_EXPLODE,
	WEAPON_CHANGE
}

@onready var music_player: AudioStreamPlayer = $MusicPlayer

var music_transition_tween : Tween

func _ready() -> void:
	set_music_volume(0)

func play_music(music_key):
	var stream
	
	match music_key:
		MusicKeys.MENU_MUSIC:
			stream = load("res://audio/fps-battle-bg-sound.mp3")
		MusicKeys.BATTLE_MUSIC:
			stream = load("res://audio/fps-menu-bg-sound.mp3")
	
	if music_transition_tween != null:
		music_transition_tween.kill()
	
	music_transition_tween = create_tween()
	
	if music_player.playing:
		music_transition_tween.tween_method(set_music_volume, 1.0, 0.0, 1)
	
	music_transition_tween.tween_callback(music_player.set_stream.bind(stream))
	music_transition_tween.tween_callback(music_player.play)
	
	music_transition_tween.tween_method(set_music_volume, 0.0, 1.0, 1)

func set_music_volume(volume_linear):
	AudioServer.set_bus_volume_db(1, linear_to_db(volume_linear))

func play_sfx(sfx_key, position = Vector3.ZERO, pitch_rand = 0.0):
	var stream
	
	match sfx_key:
		SFXKeys.UI_CLICK:
			stream = load("res://audio/click-sound(fps).mp3")
		SFXKeys.PICKUP_HEALTH:
			stream = load("res://audio/health-pickup-sound.mp3")
		SFXKeys.PICKUP_GRENADE:
			stream = load("res://audio/item-pickup.mp3")
		SFXKeys.SHOOT_PISTOL:
			stream = load("res://audio/pistol-shoot-sound.mp3")
		SFXKeys.SHOOT_KNIFE:
			stream = load("res://audio/knife-shoot-sound.mp3")
		SFXKeys.SHOOT_SHOTGUN:
			stream = load("res://audio/shotgun-shoot-sound.mp3")
		SFXKeys.SHOOT_SNIPER_RIFLE:
			stream = load("res://audio/sniper-shoot-sound.mp3")
		SFXKeys.SHOOT_RIFLE:
			stream = load("res://audio/ak-47-shoot-sound.mp3")
		SFXKeys.FOOTSTEP:
			stream = load("res://audio/footstep.mp3")
		SFXKeys.JUMP:
			stream = load("res://audio/jump_a.ogg")
		SFXKeys.GRENADE_THROW:
			stream = load("res://audio/grenade-throw.mp3")
		SFXKeys.GRENADE_EXPLODE:
			stream = load("res://audio/grenade-explode.mp3")
		SFXKeys.WEAPON_CHANGE:
			stream = load("res://audio/weapon_change.ogg")
	
	var sfx_player
	
	if position == Vector3.ZERO:
		sfx_player = AudioStreamPlayer.new()
	else:
		sfx_player = AudioStreamPlayer3D.new()
		sfx_player.position = position
	
	sfx_player.stream = stream
	sfx_player.bus = "SFX"
	sfx_player.pitch_scale = 1 + randf_range(-pitch_rand, pitch_rand)
	sfx_player.finished.connect(sfx_player.queue_free)
	add_child(sfx_player)
	sfx_player.play()
