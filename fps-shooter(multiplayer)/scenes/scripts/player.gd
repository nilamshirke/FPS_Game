extends PlayerCharacter
class_name PlayerLocal

@export var grenade_amount_label : Label

@onready var guns = $Head/CameraShakeComponent/Camera3D.get_children()
@onready var pistol = $Head/CameraShakeComponent/Camera3D/Pistol
@onready var shotgun = $Head/CameraShakeComponent/Camera3D/Shotgun
@onready var knife = $Head/CameraShakeComponent/Camera3D/Knife
@onready var gun = guns[gun_idx]
@onready var camera_3d = $Head/CameraShakeComponent/Camera3D
@onready var mesh_instance_3d: MeshInstance3D = $MeshInstance3D
@onready var footstep_timer: Timer = $FootstepTimer
@onready var pause_screen: Control = $PauseScreen
@onready var exit_button: Button = $PauseScreen/VBoxContainer/ExitButton
@onready var head: Node3D = $Head
@onready var crosshairs = {
	"Rifle" : $HUD/RifleCrosshair,
	"SniperRifle" : $HUD/SniperRifleCrosshair,
	"Shotgun" : $HUD/ShotgunCrosshair,
	"Pistol" : $HUD/PistolCrosshair,
	"Knife" : $HUD/KnifeCrosshair
}
@onready var scope_views = {
	"Rifle" : $HUD/RifleScopeView,
	"SniperRifle" : $HUD/SniperRifleScopeView,
	"Shotgun" : $HUD/ShotgunScopeView,
	"Pistol" : $HUD/PistolScopeView,
	"Knife" : $HUD/KnifeScopeView
}

const CAM_SENSITIVITY = 0.03
const DEFAULT_SPEED = 8.0
const MELEE_SPEED = 11.0
const CROUCH_SPEED = 3.0
const SPRINT_SPEED = 15.0
const JUMP_VELOCITY = 10
const MAX_HEALTH = 100
const MUZZLE_FLASH = 0
const GUN_MESH = 1
const RIFLE_IDLE_ANIM = "Rifle_idle"
const RIFLE_MOVING_ANIM = "Rifle_moving"
const RIFLE_SHOOT_ANIM = "Rifle_shoot"
const SNIPER_RIFLE_IDLE_ANIM = "SniperRifle_idle"
const SNIPER_RIFLE_MOVING_ANIM = "SniperRifle_moving"
const SNIPER_RIFLE_SHOOT_ANIM = "SniperRifle_shoot"
const SHOTGUN_IDLE_ANIM = "Shotgun_idle"
const SHOTGUN_MOVING_ANIM = "Shotgun_moving"
const SHOTGUN_SHOOT_ANIM = "Shotgun_shoot"
const PISTOL_IDLE_ANIM = "Pistol_idle"
const PISTOL_MOVING_ANIM = "Pistol_moving"
const PISTOL_SHOOT_ANIM = "Pistol_shoot"
const KNIFE_IDLE_ANIM = "Knife_idle"
const KNIFE_MOVING_ANIM = "Knife_moving"
const KNIFE_SHOOT_ANIM = "Knife_shoot"
const CROUCH_ANIM = "crouch"
const FOOTSTEP_AUDIO_INTERVAL_WALK = 0.6
const FOOTSTEP_AUDIO_INTERVAL_SPRINT = 0.3
const FOOTSTEP_AUDIO_INTERVAL_MELEE = 0.4
const FOOTSTEP_AUDIO_INTERVAL_CROUCH = 0.9

var username = "Player"
var gravity = 0
var player_speed
var is_crouching
var is_walking = false
var walk_flag = true
var is_scoping = false
var tween : Tween
var gun_idx = 0
var main_gun_id
var current_anim = RIFLE_IDLE_ANIM
var auto_freeze = false
var is_frozen : bool
var is_paused = false
var gun_zooms = {
	"Pistol" : 50,
	"Shotgun" : 55,
	"SniperRifle" : 20,
	"Rifle" : 30,
	"Knife" : 60
}

func apply_gravity(delta):
	if not is_on_floor():
		gravity += 1.5
		velocity.y -= gravity * delta
	else :
		gravity = 0
func handle_movement():
	var input_dir := Input.get_vector("player_left", "player_right", "player_forward", "player_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if Input.is_action_just_pressed("player_jump") and is_on_floor() and not is_crouching:
		AudioManager.play_sfx(AudioManager.SFXKeys.JUMP, Vector3.ZERO, 0.2)
		velocity.y = JUMP_VELOCITY
	
	if is_on_floor() and not direction.is_zero_approx() and footstep_timer.is_stopped():
		AudioManager.play_sfx(AudioManager.SFXKeys.FOOTSTEP, Vector3.ZERO, 0.2)
		var footstep_audio_interval
		if player_speed == DEFAULT_SPEED:
			footstep_audio_interval = FOOTSTEP_AUDIO_INTERVAL_WALK
		elif player_speed == CROUCH_SPEED:
			footstep_audio_interval = FOOTSTEP_AUDIO_INTERVAL_CROUCH
		elif player_speed == MELEE_SPEED:
			footstep_audio_interval = FOOTSTEP_AUDIO_INTERVAL_MELEE
		else:
			footstep_audio_interval = FOOTSTEP_AUDIO_INTERVAL_SPRINT
		
		footstep_timer.start(footstep_audio_interval)
	
	if direction:
		is_walking = true
		velocity.x = direction.x * player_speed
		velocity.z = direction.z * player_speed
	else:
		is_walking = false
		velocity.x = 0.0
		velocity.z = 0.0
func handle_crouching():
	if Input.is_action_pressed("player_crouch") and is_on_floor() :
		is_crouching = true
		player_speed = CROUCH_SPEED
		mesh_instance_3d.mesh.height = 1.4
		mesh_instance_3d.position.y = -0.3
		$CollisionShape3D.shape.height = 1.4
		$CollisionShape3D.position.y = -0.3
		head.position.y = 0.0
	elif not Input.is_action_pressed("player_crouch") and is_crouching and not $ShapeCast3D.is_colliding():
		is_crouching = false
		player_speed = DEFAULT_SPEED
		mesh_instance_3d.mesh.height = 2
		mesh_instance_3d.position.y = 0
		$CollisionShape3D.shape.height = 2
		$CollisionShape3D.position.y = 0
		head.position.y = 0.511
func handle_sprinting():
	if Input.is_action_pressed("player_sprint"):
		player_speed = SPRINT_SPEED
func play_shoot_fx():
	for i in gun.get_child(MUZZLE_FLASH).get_children():
		i.restart()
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
	
	AudioManager.play_sfx(sfx_key, Vector3.ZERO, 0.1)
func handle_gun_shooting():
	if Input.is_action_pressed(("player_shoot")) and $AnimationPlayer.current_animation != gun.name + "_shoot":
		play_shoot_fx()
		$AnimationPlayer.stop()
		$AnimationPlayer.play(gun.name + "_shoot")
		get_tree().call_group("Lobby", "local_shot_fired")
		get_tree().call_group("CameraShakeComponent", "add_noise", 0.1)
func handle_gun_scope():
	if Input.is_action_pressed("player_scope") and not is_scoping:
		is_scoping = true
		tween = get_tree().create_tween()
		tween.tween_property($Head/CameraShakeComponent/Camera3D, "fov", gun_zooms[gun.name], 0.2)
		if gun != pistol and gun != shotgun and gun != knife:
			gun.get_child(MUZZLE_FLASH).hide()
			gun.get_child(GUN_MESH).hide()
		if guns[gun_idx].name == "SniperRifle":
			show_crosshair("SniperRifle")
		show_scope_view(gun.name)
	elif not Input.is_action_pressed("player_scope") and is_scoping:
		is_scoping = false
		tween = get_tree().create_tween()
		tween.tween_property($Head/CameraShakeComponent/Camera3D, "fov", 75, 0.2)
		if gun != pistol and gun != shotgun and gun != knife:
			gun.get_child(MUZZLE_FLASH).show()
			gun.get_child(GUN_MESH).show()
		if guns[gun_idx].name == "SniperRifle":
			hide_crosshair("SniperRifle")
		hide_scope_view(gun.name)
func change_gun(gun_id):
	gun.hide()
	hide_crosshair(gun.name)
	gun_idx = gun_id
	gun = guns[gun_idx]
	gun.show()
	AudioManager.play_sfx(AudioManager.SFXKeys.WEAPON_CHANGE, Vector3.ZERO, 0.1)
	if guns[gun_id].name != "SniperRifle":
		show_crosshair(gun.name)
func handle_gun_switch():
	if gun != guns[2] and Input.is_action_just_pressed("gun_1") and main_gun_id != 3:
		change_gun(2)#.rpc(0)
	elif gun != guns[3] and Input.is_action_just_pressed("gun_2"):
		change_gun(3)#.rpc(3)
	elif gun != guns[4] and Input.is_action_just_pressed("gun_3"):
		change_gun(4)#.rpc(4)
	
	if Input.is_action_just_pressed("gun_up") and gun_idx != len(guns) - 1:
		change_gun(gun_idx + 1)#.rpc(gun_idx + 1)
	elif Input.is_action_just_pressed("gun_down") and gun_idx != (2 if main_gun_id != 3 else 3):
		change_gun(gun_idx - 1)#.rpc(gun_idx - 1)
	
	if gun_idx == len(guns) - 1:
		player_speed = MELEE_SPEED
	else :
		player_speed = DEFAULT_SPEED
func handle_gun():
	handle_gun_shooting()
	handle_gun_scope()
	handle_gun_switch()
func handle_camera(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED :
		rotate_y(-event.relative.x * (CAM_SENSITIVITY * 0.1))
		$Head/CameraShakeComponent/Camera3D.rotate_x(-event.relative.y * (CAM_SENSITIVITY * 0.1))
		$Head/CameraShakeComponent/Camera3D.rotation.x = clamp($Head/CameraShakeComponent/Camera3D.rotation.x, deg_to_rad(-90), deg_to_rad(90))
func handle_pause():
	if Input.is_action_just_pressed("toggle_mouse_mode") :
		pause() if not is_paused else unpause()
func show_crosshair(crosshair: String):
	#if is_multiplayer_authority():
		#crosshairs[crosshair].show()
	#else:
		#crosshairs[crosshair].hide()
	crosshairs[crosshair].show()
func hide_crosshair(crosshair: String):
	crosshairs[crosshair].hide()
func show_scope_view(scope_view: String):
	#if is_multiplayer_authority():
		#scope_views[scope_view].show()
	#else:
		#scope_views[scope_view].hide()
	scope_views[scope_view].show()
func hide_scope_view(scope_view: String):
	scope_views[scope_view].hide()

#func _enter_tree() -> void:
	#set_multiplayer_authority(str(name).to_int())
func set_processes(enabled):
	set_process(enabled)
	set_physics_process(enabled)
	set_process_input(enabled)
func choose_anim():
	current_anim = $AnimationPlayer.current_animation
func handle_grenades():
	if Input.is_action_just_pressed("player_throw_grenade"):
		get_tree().call_group("Lobby", "try_throw_grenade")
func update_grenades_left(grenades_left):
	grenade_amount_label.text = str(grenades_left)
func update_health_bar(current_health, max_health, changed_amount):
	super(current_health, max_health, changed_amount)
	
	if changed_amount < 0:
		get_tree().call_group("CameraShakeComponent", "add_noise", absi(changed_amount) / float(max_health))
	
	get_tree().call_group("HealthChangeMask", "update_mask", remap(clampf(current_health / float(max_health), 0.0, 0.5), 0.0, 0.5, 0.0, 1.0))
func freeze():
	set_processes(false)
	is_frozen = true
func unfreeze():
	if not is_paused:
		set_processes(true)
	
	is_frozen = false
func pause():
	set_processes(false)
	is_paused = true
	pause_screen.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
func unpause():
	if not is_frozen:
		set_processes(true)
	
	is_paused = false
	pause_screen.hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_key_input(event: InputEvent) -> void:
	handle_pause()

func _input(event: InputEvent) -> void:
	handle_camera(event)

func _ready() -> void:
	character_setup()
	if auto_freeze:
		freeze()
	pause_screen.hide()
	player_speed = DEFAULT_SPEED
	$Head/CameraShakeComponent/Camera3D.current = true
	$AnimationPlayer.set_current_animation(current_anim)
	guns[2] = guns[main_gun_id]
	change_gun(2)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	apply_gravity(delta)
	handle_movement()
	handle_gun()
	handle_grenades()
	handle_sprinting()
	handle_crouching()
	move_and_slide()
	choose_anim()
