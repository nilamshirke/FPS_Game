extends Node3D
class_name Lobby

enum{
	IDLE,
	LOCKED,
	GAME,
	FINISHED
}

const WORLD_STATE_SEND_FRAME = 3
const WORLD_STATES_TO_REMEMBER = 60
const DEATH_COOLDOWN_LENGTH = 5
const MATCH_LENGTH_SEC = 600
const TEAM_SCORE_TO_WIN = 20

var status = IDLE
var client_data = {}
var ready_clients : Array[int] = []
var current_world_state = {"ps" : {}, "t" : 0, "gr" : {}} # ps = player_state, t = time, gr = grenades
var server_players = {}
var previous_world_states : Array[Dictionary] = []
var pickups : Array[Pickup] = []
var spawn_points : Array[Node3D] = []
var match_time_left = MATCH_LENGTH_SEC
var match_timer = Timer.new()
var grenades = {}
var callable_when_clients_ready
var waiting_players_ready

func _ready() -> void:
	set_physics_process(false)
	add_child(match_timer)
	match_timer.timeout.connect(match_timer_sec_passed)

func get_connected_clients():
	var connected_client_ids = []
	
	for client_id in client_data.keys():
		if client_data.get(client_id).connected:
			connected_client_ids.append(client_id)
	
	return connected_client_ids

func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 3 == 0:
		current_world_state.t = floori(Time.get_unix_time_from_system() * 1000)
		
		update_grenades_in_world_state()
		
		for client_id in get_connected_clients():
			s_send_world_state.rpc_id(client_id, current_world_state)
	
	while previous_world_states.size() >= WORLD_STATES_TO_REMEMBER:
		previous_world_states.pop_back()
	
	for client_id in server_players.keys():
		if not current_world_state.ps.has(client_id): continue
		
		current_world_state.ps[client_id].anim_pos = server_players.get(client_id).real.animation_player.current_animation_position
	
	previous_world_states.push_front(current_world_state.duplicate(true))

func update_grenades_in_world_state():
	for grenade_name in grenades.keys():
		current_world_state.gr[grenade_name] = {
			"tform" : grenades.get(grenade_name).transform
		}

@rpc("authority", "call_remote", "unreliable_ordered")
func s_send_world_state(new_world_state):
	pass

func add_client(id, player_name):
	client_data[id] = {"display_name" : player_name, "connected" : true, "kills" : 0, "deaths" : 0}

func remove_client(id):
	client_data.get(id).connected = false
	check_players_ready()
	maybe_delete_empty_lobby()
	delete_player(id)
	check_both_teams_are_connected()

func check_both_teams_are_connected():
	var connected_blue_players = 0
	var connected_red_players = 0
	
	for client_id in get_connected_clients():
		if not client_data.get(client_id).has("team"): return
		
		if client_data.get(client_id).team == 0:
			connected_blue_players += 1
		else:
			connected_blue_players += 1
	
	if not connected_blue_players or not connected_red_players:
		end_match()

func delete_player(client_id):
	if server_players.has(client_id):
		server_players.get(client_id).real.queue_free()
		server_players.get(client_id).dummy.queue_free()
		server_players.erase(client_id)
		
		for connected_client_id in get_connected_clients():
			s_delete_player.rpc_id(connected_client_id, client_id)

@rpc("authority", "call_remote", "reliable")
func s_delete_player(client_id):
	pass

func maybe_delete_empty_lobby():
	for data in client_data.values():
		if data.connected:
			return
	
	Server.delete_lobby(self)

@rpc("any_peer", "call_remote", "reliable")
func c_lock_client():
	var client_id = multiplayer.get_remote_sender_id()
	if not client_id in client_data.keys() or client_id in ready_clients:
		return
	
	ready_clients.append(client_id)
	
	waiting_players_ready = true
	check_players_ready(start_loading_map)

func check_players_ready(maybe_callable = null):
	if not waiting_players_ready: return
	
	for maybe_ready_client in get_connected_clients():
		if not maybe_ready_client in ready_clients: return
	
	if maybe_callable is Callable:
		callable_when_clients_ready = maybe_callable
	
	callable_when_clients_ready.call()
	
	ready_clients.clear()
	waiting_players_ready = false

func start_loading_map():
	var map = load("res://scenes/server_level.tscn").instantiate()
	map.name = "Map"
	add_child(map, true)
	
	var spawn_point_holder = map.get_node("SpawnPoints")
	if spawn_point_holder != null:
		for spawn_point in spawn_point_holder.get_children():
			spawn_points.append(spawn_point)
	
	var pickup_holder = map.get_node("Pickups")
	if pickup_holder != null:
		for maybe_pickup in pickup_holder.get_children():
			if maybe_pickup is Pickup:
				maybe_pickup.lobby = self
				pickups.append(maybe_pickup)
	
	for ready_client in ready_clients:
		s_start_loading_map.rpc_id(ready_client)

@rpc("authority", "call_remote", "reliable")
func s_start_loading_map():
	pass

@rpc("any_peer", "call_remote", "reliable")
func c_map_ready():
	var client_id = multiplayer.get_remote_sender_id()
	if not client_id in client_data.keys() or client_id in ready_clients:
		return
	
	ready_clients.append(client_id)
	
	for pickup in pickups:
		s_spawn_pickup.rpc_id(client_id, pickup.name, pickup.pickup_type, pickup.position)
	
	waiting_players_ready = true
	check_players_ready(start_weapon_selection)
	
	#spawn_players()
	#await get_tree().create_timer(1).timeout
	#
	#for ready_client_id in ready_clients:
		#s_start_match.rpc_id(ready_client_id)
	#
	#ready_clients.clear()
	#set_physics_process(true)

func start_weapon_selection():
	for ready_client in get_connected_clients():
		s_start_weapon_selection.rpc_id(ready_client)

@rpc("authority", "call_remote", "reliable")
func s_start_weapon_selection():
	pass

func spawn_players():
	ready_clients.shuffle()
	for i in ready_clients.size():
		var team = 0
		var spawn_tform = Transform3D.IDENTITY
		var spawn_point = randi_range(0, len(spawn_points) - 1)
		
		if i % 2 == 0:
			team = 0
		else:
			team = 1
		client_data[ready_clients[i]].team = team
		
		spawn_tform = spawn_points[spawn_point].transform
		spawn_points.pop_at(spawn_point)
	
		spawn_server_player(ready_clients[i], spawn_tform)
		
		for ready_client_id in ready_clients:
			s_spawn_player.rpc_id(
				ready_client_id,
				ready_clients[i],
				spawn_tform,
				team,
				client_data.get(ready_clients[i]).display_name,
				client_data.get(ready_clients[i]).weapon_id,
				true
			)

func spawn_server_player(client_id, spawn_tform):
	var server_player_real = preload("res://scenes/player_server_real.tscn").instantiate()
	var server_player_dummy = preload("res://scenes/player_server_dummy.tscn").instantiate()
	server_player_real.name = str(client_id)
	server_player_dummy.name = str(client_id) + "_dummy"
	server_player_real.global_transform = spawn_tform
	server_player_real.lobby = self
	server_player_dummy.id = client_id
	add_child(server_player_real, true)
	add_child(server_player_dummy, true)
	server_players[client_id] = {
		"real" : server_player_real,
		"dummy" : server_player_dummy
	}

@rpc("authority", "call_remote", "reliable")
func s_spawn_player(client_id, spawn_tform, team, player_name, weapon_id, auto_freeze):
	pass

@rpc("authority", "call_remote", "reliable")
func s_start_match():
	pass

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_send_player_state(player_state):
	var client_id = multiplayer.get_remote_sender_id()
	
	if not server_players.has(client_id): return
	
	current_world_state.ps[client_id] = player_state
	
	server_players.get(client_id).real.position = player_state.pos
	server_players.get(client_id).real.rotation.y = player_state.rot_y
	server_players.get(client_id).real.set_anim(player_state.anim)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_weapon_selected(weapon_id):
	var client_id = multiplayer.get_remote_sender_id()
	if not client_id in client_data.keys() or client_id in ready_clients:
		return
	
	client_data[client_id].weapon_id = weapon_id
	
	if status == GAME:
		respawn_player(client_id)
		return
	
	ready_clients.append(client_id)
	
	waiting_players_ready = true
	check_players_ready(start_match)

func start_match():
	status = GAME
	spawn_players()
	
	await get_tree().create_timer(1).timeout
	
	for ready_client_id in get_connected_clients():
		s_start_match.rpc_id(ready_client_id)
	
	set_physics_process(true)
	match_timer.start()
	update_match_time_left()

func respawn_player(respawn_client_id):
	var spawn_point = spawn_points.pick_random()
	
	spawn_server_player(respawn_client_id, spawn_point.transform)
	
	for client_id in get_connected_clients():
			s_spawn_player.rpc_id(
				client_id,
				respawn_client_id,
				spawn_point.transform,
				client_data.get(respawn_client_id).team,
				client_data.get(respawn_client_id).display_name,
				client_data.get(respawn_client_id).weapon_id,
				false
			)

@rpc("authority", "call_remote", "unreliable")
func s_play_shoot_effects(target_client_id):
	pass

@rpc("any_peer", "call_remote", "unreliable")
func c_shot_fired(time_stamp, player_data):
	var sender_id = multiplayer.get_remote_sender_id()
	
	for client_id in get_connected_clients():
		if client_id != sender_id:
			s_play_shoot_effects.rpc_id(client_id, sender_id)
	
	if sender_id in server_players.keys():
		calculate_shot_results(sender_id, time_stamp, player_data)

func calculate_shot_results(shooter_id, time_stamp, player_data):
	var target_time = time_stamp - 100 # 100 ms buffering delay
	var target_world_state : Dictionary
	
	for world_state in previous_world_states:
		if world_state.t < target_time:
			target_world_state = world_state
			break
	
	if target_world_state == null: return
	if not target_world_state.has("ps"): return
	
	for client_id in target_world_state.ps.keys():
		if not client_id in server_players.keys(): continue
		if not client_id in previous_world_states[0].ps.keys(): continue
		
		if client_id == shooter_id:
			server_players.get(client_id).dummy.update_body_geometry(player_data)
			continue
		
		if not target_world_state.ps.get(client_id).is_empty():
			server_players.get(client_id).dummy.update_body_geometry(target_world_state.ps.get(client_id))
	
	await get_tree().physics_frame
	
	if not shooter_id in server_players.keys(): return
	
	var gun_id = player_data.gun if player_data.gun != 2 else client_data.get(shooter_id).weapon_id
	var weapon_data = WeaponConfig.get_weapon_data(gun_id)
	var space_state = get_world_3d().direct_space_state
	var shooter_dummy = server_players.get(shooter_id).dummy
	var ray_params = PhysicsRayQueryParameters3D.new()
	var head_tform = shooter_dummy.head.global_transform
	
	ray_params.from = shooter_dummy.head.global_position
	ray_params.collide_with_areas = true
	ray_params.exclude = shooter_dummy.hitboxes
	ray_params.collision_mask = 1 + 4 # 4 = hitbox, 1 = environment
	
	for i in weapon_data.projectiles:
		var rand_rot = deg_to_rad(randf() * (1 - weapon_data.accuracy) * 5) # 5 is the max deg
		var shoot_tform = head_tform.rotated_local(Vector3.FORWARD, randf() * PI * 2)
		shoot_tform = shoot_tform.rotated_local(Vector3.UP, rand_rot)
		
		ray_params.to = ray_params.from + (shoot_tform.basis.z * -100)
		var result = space_state.intersect_ray(ray_params)
		
		if result.is_empty(): return
		
		if result.collider is Hitbox:
			var hurt_client_id = result.collider.player.id
			
			if not server_players.has(hurt_client_id): continue
			
			var hurt_server_player = server_players.get(hurt_client_id).real
			var health_change = - weapon_data.damage * result.collider.damage_multiplier
			hurt_server_player.change_health(health_change, shooter_id)
			
			spawn_bullet_shoot_fx(result.position - global_position, result.normal, 1)
		else:
			spawn_bullet_shoot_fx(result.position - global_position, result.normal, 0)

@rpc("authority", "call_remote", "unreliable")
func s_spawn_bullet_hit_fx(pos, normal, type):
	pass

func spawn_bullet_shoot_fx(pos, normal, type):
	for client_id in get_connected_clients():
		s_spawn_bullet_hit_fx.rpc_id(client_id, pos, normal, type)

func update_health(target_client_id, current_health, max_health, changed_amount):
	for client_id in get_connected_clients():
		s_update_health.rpc_id(client_id, target_client_id, current_health, max_health, changed_amount)

@rpc("authority", "call_remote", "unreliable_ordered")
func s_update_health(target_client_id, current_health, max_health, changed_amount):
	pass

@rpc("authority", "call_remote", "reliable")
func s_spawn_pickup(pickup_name, pickup_type, pos):
	pass

@rpc("authority", "call_remote", "reliable")
func s_pickup_cooldown_started(pickup_name):
	pass

func pickup_cooldown_started(pickup_name):
	for client_id in get_connected_clients():
		s_pickup_cooldown_started.rpc_id(client_id, pickup_name)

@rpc("authority", "call_remote", "reliable")
func s_pickup_cooldown_ended(pickup_name):
	pass

func pickup_cooldown_ended(pickup_name):
	for client_id in get_connected_clients():
		s_pickup_cooldown_ended.rpc_id(client_id, pickup_name)

func player_died(dead_player_id, killer_id):
	server_players.get(dead_player_id).real.queue_free()
	server_players.get(dead_player_id).dummy.queue_free()
	server_players.erase(dead_player_id)
	current_world_state.ps.erase(dead_player_id)
	
	client_data.get(dead_player_id).deaths += 1
	if dead_player_id != killer_id:
		client_data.get(killer_id).kills += 1
	
	for client_id in get_connected_clients():
		s_player_died.rpc_id(client_id, dead_player_id, killer_id)
	
	update_game_scores()
	
	await get_tree().create_timer(DEATH_COOLDOWN_LENGTH).timeout
	
	s_start_weapon_selection.rpc_id(dead_player_id)

@rpc("authority", "call_remote", "reliable")
func s_player_died(dead_player_id, killer_id):
	pass

func update_game_scores():
	var blue_team_kills = 0
	var red_team_kills = 0
	
	for data in client_data.values():
		if data.team == 0:
			red_team_kills += data.deaths
		else:
			blue_team_kills += data.deaths
	
	for client_id in get_connected_clients():
		s_update_game_scores.rpc_id(client_id, blue_team_kills, red_team_kills)
	
	if blue_team_kills >= TEAM_SCORE_TO_WIN or red_team_kills >= TEAM_SCORE_TO_WIN:
		end_match()

@rpc("authority", "call_remote", "reliable")
func s_update_game_scores(blue_score, red_score):
	pass

func match_timer_sec_passed():
	match_time_left -= 1
	update_match_time_left()
	if match_time_left <= 0:
		end_match()

@rpc("authority", "call_remote", "unreliable_ordered")
func s_update_match_time_left(time_left):
	pass

func update_match_time_left():
	for client_id in get_connected_clients():
		s_update_match_time_left.rpc_id(client_id, match_time_left)

func end_match():
	status = FINISHED
	match_timer.stop()
	set_physics_process(false)
	
	for client_id in get_connected_clients():
		s_end_match.rpc_id(client_id, client_data)
	
	Server.delete_lobby(self)

@rpc("authority", "call_remote", "reliable")
func s_end_match(end_client_data):
	pass

@rpc("any_peer", "call_remote", "reliable")
func c_try_throw_grenade(player_state):
	var client_id = multiplayer.get_remote_sender_id()
	if not server_players.has(client_id): return
	var player = server_players.get(client_id).real
	
	if player.grenades_left <= 0: return
	
	player.update_grenades_left(player.grenades_left - 1)
	
	var grenade = preload("res://scenes/grenade.tscn").instantiate()
	var direction = Vector3.FORWARD
	direction = direction.rotated(Vector3.RIGHT, player_state.rot_x)
	direction = direction.rotated(Vector3.UP, player_state.rot_y)
	
	grenade.set_data(self, direction, player)
	grenade.position = player_state.pos + (Vector3.UP * 1.2)
	grenade.name = str(grenade.get_instance_id())
	add_child(grenade, true)
	
	grenades[grenade.name] = grenade
	

@rpc("any_peer", "call_remote", "unreliable_ordered")
func s_update_grenades_left(grenades_left):
	pass

func grenade_exploded(grenade):
	var grenade_name = grenade.name
	
	grenades.erase(grenade_name)
	current_world_state.gr.erase(grenade_name)
	grenade.queue_free()
	
	for client_id in get_connected_clients():
		s_explode_grenade.rpc_id(client_id, grenade_name)

@rpc("authority", "call_remote", "reliable")
func s_explode_grenade(grenade_name):
	pass

func update_grenades_left(client_id, amount):
	s_update_grenades_left.rpc_id(client_id, amount)

func play_pickup_fx(client_id, pickup_type):
	s_play_pickup_fx.rpc_id(client_id, pickup_type)

@rpc("authority", "call_remote", "unreliable")
func s_play_pickup_fx(pickup_type):
	pass

@rpc("any_peer", "call_remote", "reliable")
func c_client_quit_match():
	var client_id = multiplayer.get_remote_sender_id()
	remove_client(client_id)
	current_world_state.erase(client_id)
