extends Node3D
class_name Lobby

const INTERPOLATION_DELAY = 100

var players = {}
var world_state_buffer : Array[Dictionary] = []
var pickups = {}
var grenades = {}
var player_names_and_teams = {}

func _ready() -> void:
	add_to_group("Lobby")
	c_lock_client.rpc_id(1)
	set_physics_process(false)

func _physics_process(_delta: float) -> void:
	send_player_state()
	handle_world_state()

func send_player_state():
	if get_local_player() == null:
		return
	c_send_player_state.rpc_id(1, create_player_data())

func handle_world_state():
	if world_state_buffer.size() < 2: return
	
	var target_render_unix_ms : int = floori(Time.get_unix_time_from_system() * 1000) - INTERPOLATION_DELAY - Server.clock_deviation_ms
	
	while world_state_buffer.size() > 2 and target_render_unix_ms > world_state_buffer[1].t:
		world_state_buffer.pop_front()
	
	var lerp_weight = remap(target_render_unix_ms, world_state_buffer[0].t, world_state_buffer[1].t, 0, 1)
	
	if world_state_buffer[0].has("gr") and world_state_buffer[1].has("gr"):
		handle_grenades(world_state_buffer[0].gr, world_state_buffer[1].gr, lerp_weight)
	
	var remote_players = get_remote_players()
	
	if not world_state_buffer[0].has("ps") or not world_state_buffer[1].has("ps"): return
	
	for client_id in world_state_buffer[1].ps.keys():
		if not client_id in remote_players.keys(): continue
		if not client_id in world_state_buffer[0].ps.keys(): continue
		if not is_instance_valid(players.get(client_id)): continue
		
		var remote_player = remote_players.get(client_id)
		
		remote_player.update_body_geometry(
			world_state_buffer[0].ps.get(client_id),
			world_state_buffer[1].ps.get(client_id),
			lerp_weight
		)

func handle_grenades(old_grenade_data, new_grenade_data, lerp_weight):
	#spawning grenades
	for grenade_name in new_grenade_data.keys():
		if not grenade_name in grenades.keys():
			var grenade = preload("res://scenes/grenade.tscn").instantiate()
			grenades[grenade_name] = {
				"inst" : grenade,
				"exploded" : false
			}
			grenade.name = grenade_name
			grenade.global_transform = new_grenade_data.get(grenade_name).tform
			add_child(grenade, true)
	
	#exploding grenades
	for grenade_name in old_grenade_data.keys():
		if not grenade_name in new_grenade_data.keys():
			if not grenade_name in grenades.keys(): continue
			
			if not grenades.get(grenade_name).exploded:
				explode_grenade(grenade_name)
			
			grenades.erase(grenade_name)
			continue
		
		if grenades.get(grenade_name).exploded: continue
		
		# moving grenades
		var grenade = grenades.get(grenade_name).inst
		grenade.lerp_tform(old_grenade_data.get(grenade_name), new_grenade_data.get(grenade_name), lerp_weight)

func create_player_data():
	var local_player = get_local_player()
	var player_state = {
		"pos" : local_player.position,
		"rot_y" : local_player.rotation.y,
		"rot_x" : local_player.camera_3d.rotation.x,
		"hy" : local_player.mesh_instance_3d.mesh.height, # hy = height_y
		"pos_y" : local_player.mesh_instance_3d.position.y,
		"head_y" : local_player.head.position.y,
		"anim" : local_player.current_anim,
		"gun" : local_player.gun_idx,
		"gun_name" : local_player.gun.name,
		"is_crouching" : local_player.is_crouching
	}
	return player_state

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_send_player_state(player_state):
	pass

func get_local_player():
	return players.get(multiplayer.get_unique_id())

func get_remote_players():
	var remote_players = {}
	
	for client_id in players.keys():
		if client_id == multiplayer.get_unique_id():
			continue
			
		var maybe_remote_player = players.get(client_id)
		if is_instance_valid(maybe_remote_player):
			remote_players[client_id] = maybe_remote_player
	
	return remote_players

@rpc("any_peer", "call_remote", "reliable")
func c_lock_client():
	pass

@rpc("authority", "call_remote", "reliable")
func s_start_loading_map():
	var map = load("res://scenes/level.tscn").instantiate()
	map.name = "Map"
	map.ready.connect(map_ready)
	add_child(map, true)
	get_tree().call_group("LocalGameSceneManager", "clear_scenes")
	AudioManager.play_music(AudioManager.MusicKeys.BATTLE_MUSIC)

func map_ready():
	c_map_ready.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func c_map_ready():
	pass

@rpc("authority", "call_remote", "reliable")
func s_start_match():
	get_tree().call_group("PlayerLocals", "unfreeze")
	set_physics_process(true)

@rpc("authority", "call_remote", "reliable")
func s_spawn_player(client_id, spawn_tform, team, player_name, weapon_id, auto_freeze):
	var player
	if client_id == multiplayer.get_unique_id():
		player = preload("res://scenes/player.tscn").instantiate()
		player.auto_freeze = auto_freeze
	else:
		player = preload("res://scenes/remote_player.tscn").instantiate()
		player.team = team
		player.display_name = player_name
	
	player.name = str(client_id)
	player.global_transform = spawn_tform
	player.main_gun_id = weapon_id
	add_child(player, true)
	
	players[client_id] = player
	player_names_and_teams[client_id] = {"display_name" : player_name, "team" : team}

@rpc("authority", "call_remote", "unreliable_ordered")
func s_send_world_state(new_world_state):
	world_state_buffer.append(new_world_state)

func weapon_selected(weapon_id):
	c_weapon_selected.rpc_id(1, weapon_id)

@rpc("authority", "call_remote", "reliable")
func s_start_weapon_selection():
	get_tree().call_group("WeaponSelectionUI", "activate")

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_weapon_selected(weapon_id):
	pass

func local_shot_fired():
	c_shot_fired.rpc_id(1, floori(Time.get_unix_time_from_system() * 1000) - Server.clock_deviation_ms, create_player_data())

@rpc("any_peer", "call_remote", "unreliable")
func c_shot_fired(time_stamp, player_data):
	pass

@rpc("authority", "call_remote", "unreliable")
func s_play_shoot_effects(target_client_id):
	var remote_players = get_remote_players()
	if not target_client_id in remote_players: return
	
	remote_players[target_client_id].play_shoot_fx()

@rpc("authority", "call_remote", "unreliable")
func s_spawn_bullet_hit_fx(pos, normal, type):
	var bullet_hit_fx
	match type:
		0:
			bullet_hit_fx = preload("res://scenes/bullet_hit_fx_environment.tscn").instantiate()
		1:
			bullet_hit_fx = preload("res://scenes/bullet_hit_fx_player.tscn").instantiate()
	
	var spawn_tform = Transform3D.IDENTITY
	if not normal.is_equal_approx(Vector3.UP) and not normal.is_equal_approx(Vector3.DOWN):
		spawn_tform = spawn_tform.looking_at(normal)
		spawn_tform = spawn_tform.rotated_local(Vector3.RIGHT, - PI / 2)
	
	spawn_tform.origin = pos
	bullet_hit_fx.global_transform = spawn_tform
	add_child(bullet_hit_fx)

@rpc("authority", "call_remote", "unreliable_ordered")
func s_update_health(target_client_id, current_health, max_health, changed_amount):
	var maybe_player = players.get(target_client_id)
	if is_instance_valid(maybe_player):
		maybe_player.update_health_bar(current_health, max_health, changed_amount)

@rpc("authority", "call_remote", "reliable")
func s_pickup_cooldown_started(pickup_name):
	pickups.get(pickup_name).cooldown_started()

@rpc("authority", "call_remote", "reliable")
func s_pickup_cooldown_ended(pickup_name):
	pickups.get(pickup_name).cooldown_ended()

@rpc("authority", "call_remote", "reliable")
func s_spawn_pickup(pickup_name, pickup_type, pos):
	var pickup = preload("res://scenes/pickup.tscn").instantiate()
	pickup.name = pickup_name
	pickup.position = pos
	pickup.pickup_type = pickup_type
	add_child(pickup)
	pickups[pickup_name] = pickup

@rpc("authority", "call_remote", "reliable")
func s_player_died(dead_player_id, killer_id):
	if players.has(dead_player_id):
		var eliminated_fx = preload("res://scenes/player_eliminate_fx.tscn").instantiate()
		eliminated_fx.global_position = players.get(dead_player_id).global_position
		add_child(eliminated_fx)
		players.get(dead_player_id).queue_free()
		players[dead_player_id] = null
	
	get_tree().call_group(
		"MatchInfoUI",
		"show_elimination_text",
		killer_id,
		dead_player_id,
		player_names_and_teams.get(killer_id).display_name,
		player_names_and_teams.get(killer_id).team,
		player_names_and_teams.get(dead_player_id).display_name,
		player_names_and_teams.get(dead_player_id).team
	)

@rpc("authority", "call_remote", "reliable")
func s_update_game_scores(blue_score, red_score):
	get_tree().call_group("MatchInfoUI", "update_score", blue_score, red_score)

@rpc("authority", "call_remote", "unreliable_ordered")
func s_update_match_time_left(time_left):
	get_tree().call_group("MatchInfoUI", "update_match_time_left", time_left)

@rpc("authority", "call_remote", "reliable")
func s_end_match(end_client_data):
	get_tree().call_group("LocalGameSceneManager", "change_scene", "res://scenes/match_end_info_ui.tscn", end_client_data)
	queue_free()

@rpc("any_peer", "call_remote", "reliable")
func c_try_throw_grenade(player_state):
	pass

func try_throw_grenade():
	c_try_throw_grenade.rpc_id(1, create_player_data())

@rpc("any_peer", "call_remote", "unreliable_ordered")
func s_update_grenades_left(grenades_left):
	get_local_player().update_grenades_left(grenades_left)

@rpc("authority", "call_remote", "reliable")
func s_explode_grenade(grenade_name):
	pass

func explode_grenade(grenade_name):
	if not grenade_name in grenades.keys(): return
	
	var grenade = grenades.get(grenade_name).inst
	
	if is_instance_valid(grenade):
		var explosion_fx = preload("res://scenes/grenade_explosion_fx.tscn").instantiate()
		explosion_fx.global_transform = grenade.global_transform
		add_child(explosion_fx)
		grenade.queue_free()
	
	grenades[grenade_name].exploded = true

@rpc("authority", "call_remote", "unreliable")
func s_play_pickup_fx(pickup_type):
	match pickup_type:
		Pickup.PickupTypes.HEALTH:
			AudioManager.play_sfx(AudioManager.SFXKeys.PICKUP_HEALTH)
		Pickup.PickupTypes.GRENADE:
			AudioManager.play_sfx(AudioManager.SFXKeys.PICKUP_GRENADE)

@rpc("any_peer", "call_remote", "reliable")
func c_client_quit_match():
	pass

func exit_game():
	c_client_quit_match.rpc_id(1)
	queue_free()

@rpc("authority", "call_remote", "reliable")
func s_delete_player(client_id):
	if players.has(client_id):
		players.get(client_id).queue_free()
		players.erase(client_id)
