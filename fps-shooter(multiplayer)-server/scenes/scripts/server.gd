extends Node

const PORT = 7777
const MAX_CLIENTS = 60
const MAX_LOBBIES = 20
const LOBBY_MAX_PLAYERS = 3
const LOBBY_SPACING = 2000

var peer = ENetMultiplayerPeer.new()
var lobbies : Array[Lobby] = []
var idle_clients : Array[int] = []
var lobby_spots : Array[Lobby] = []

func _ready() -> void:
	var err = peer.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		print("Failed to start server")
		return
	
	print("Server started")
	
	multiplayer.multiplayer_peer = peer
	
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)
	
	lobby_spots.resize(MAX_LOBBIES)

func _on_peer_connected(peer_id):
	await get_tree().process_frame
	await get_tree().process_frame
	
	var connected_ids = multiplayer.get_peers()
	
	if peer_id in connected_ids:
		var enet_peer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		
		if enet_peer:
			var packet_peer = enet_peer.get_peer(peer_id)
			
			if is_instance_valid(packet_peer):
				packet_peer.set_timeout(0, 15000, 30000)
	
	idle_clients.append(peer_id)
	print("Client %s connected to server" % str(peer_id))

func _on_peer_disconnected(peer_id):
	remove_client_from_lobby(peer_id)
	idle_clients.erase(peer_id)
	print("Client %s disconnected from server" % str(peer_id))

func remove_client_from_lobby(client_id):
	var maybe_lobby = get_lobby_from_client_id(client_id)
	if maybe_lobby:
		maybe_lobby.remove_client(client_id)
		if is_instance_valid(maybe_lobby):
			lobby_clients_updated(maybe_lobby)
	print("Client %s disconnected from lobby" % str(client_id))

func update_lobby_spots():
	# inserting new lobbies
	for lobby in lobbies:
		if lobby in lobby_spots:
			continue
		
		for i in lobby_spots.size():
			if lobby_spots[i] == null:
				lobby_spots[i] = lobby
				lobby.global_position.y = LOBBY_SPACING * i
				break
	
	# deleting unused lobby spots
	for i in lobby_spots.size():
		if lobby_spots[i] != null and not lobby_spots[i] in lobbies:
			lobby_spots[i] = null

func get_lobby_from_client_id(id):
	for lobby in lobbies:
		if lobby.client_data.keys().has(id):
			return lobby
	return null

@rpc("any_peer", "call_remote", "reliable")
func c_try_connect_client_to_lobby(player_name):
	var client_id = multiplayer.get_remote_sender_id()
	var maybe_lobby = get_available_lobby()
	if maybe_lobby:
		maybe_lobby.add_client(client_id, player_name)
		idle_clients.erase(client_id)
		
		if maybe_lobby.client_data.keys().size() >= LOBBY_MAX_PLAYERS:
			lock_lobby(maybe_lobby)
		
		print("Client %s connected to lobby %s" % [str(client_id), maybe_lobby.name])
		lobby_clients_updated(maybe_lobby)
		return
	
	s_client_cant_connect_to_lobby.rpc_id(client_id)

func lock_lobby(lobby):
	lobby.status = Lobby.LOCKED
	create_lobby_on_clients(lobby)

func create_lobby_on_clients(lobby):
	for lobby_client_id in lobby.client_data.keys():
		s_create_lobby_on_clients.rpc_id(lobby_client_id, lobby.name)

@rpc("authority", "call_remote", "reliable")
func s_create_lobby_on_clients(lobby_name):
	pass

func get_available_lobby():
	for lobby in lobbies:
		if lobby.status != Lobby.IDLE:
			continue
		
		if lobby.client_data.keys().size() < LOBBY_MAX_PLAYERS:
			return lobby
	
	if lobbies.size() < MAX_LOBBIES:
		var new_lobby = Lobby.new()
		lobbies.append(new_lobby)
		new_lobby.name = str(new_lobby.get_instance_id())
		add_child(new_lobby)
		update_lobby_spots()
		return new_lobby
	
	print("All lobbies are full")
	return null

func lobby_clients_updated(lobby):
	for client_id in lobby.get_connected_clients():
		s_lobby_clients_updated.rpc_id(client_id, lobby.client_data.keys().size(), LOBBY_MAX_PLAYERS)

@rpc("authority", "call_remote", "reliable")
func s_lobby_clients_updated(connected_clients, max_clients):
	pass

@rpc("authority", "call_remote", "reliable")
func s_client_cant_connect_to_lobby():
	pass

@rpc("any_peer", "call_remote", "reliable")
func c_cancel_quickplay_search():
	var client_id = multiplayer.get_remote_sender_id()
	remove_client_from_lobby(client_id)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_get_server_clock_time(client_clock_time):
	s_return_server_clock_time.rpc_id(
		multiplayer.get_remote_sender_id(),
		floori(Time.get_unix_time_from_system() * 1000),
		client_clock_time
	)

@rpc("authority", "call_remote", "unreliable_ordered")
func s_return_server_clock_time(ser_clock_time, old_client_clock_time):
	pass

func delete_lobby(lobby):
	lobbies.erase(lobby)
	lobby.queue_free()
	update_lobby_spots()
