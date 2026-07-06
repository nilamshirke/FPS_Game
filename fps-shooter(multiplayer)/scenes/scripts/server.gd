extends Node

@onready var clock_sync_timer: Timer = $ClockSyncTimer

const PORT = 10024
#const ADDRESS = "localhost"
const ADDRESS = "must-installed.gl.at.ply.gg"

var peer = ENetMultiplayerPeer.new()
var clock_deviation_ms = 0

signal on_lobby_clients_updated(connected_clients, max_clients)
signal on_cant_connect_to_lobby
signal on_lobby_locked

func _ready() -> void:
	var err = peer.create_client(ADDRESS, PORT)
	if err != OK:
		print("Failed to connect to server")
	
	multiplayer.multiplayer_peer = peer
	
	multiplayer.connected_to_server.connect(_connected_to_server)
	multiplayer.connection_failed.connect(_connection_failed)

func _connected_to_server():
	await get_tree().process_frame
	await get_tree().process_frame
	
	var enet_peer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	
	if enet_peer:
		var server_peer = enet_peer.get_peer(1)
		
		if is_instance_valid(server_peer):
			server_peer.set_timeout(0, 15000, 30000)
	
	clock_sync_timer.start()
	print("Connected to server")

func _connection_failed():
	print("Failed to connect to server")

func try_connect_client_to_lobby(player_name):
	c_try_connect_client_to_lobby.rpc_id(1, player_name)

@rpc("any_peer", "call_remote", "reliable")
func c_try_connect_client_to_lobby(player_name):
	pass

@rpc("authority", "call_remote", "reliable")
func s_lobby_clients_updated(connected_clients, max_clients):
	on_lobby_clients_updated.emit(connected_clients, max_clients)

@rpc("authority", "call_remote", "reliable")
func s_client_cant_connect_to_lobby():
	on_cant_connect_to_lobby.emit()

func cancel_quickplay_search():
	c_cancel_quickplay_search.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func c_cancel_quickplay_search():
	pass
@rpc("authority", "call_remote", "reliable")
func s_create_lobby_on_clients(lobby_name):
	var lobby = Lobby.new()
	lobby.name = lobby_name
	add_child(lobby, true)
	on_lobby_locked.emit()

@rpc("any_peer", "call_remote", "unreliable_ordered")
func c_get_server_clock_time(client_clock_time):
	pass

func _on_clock_sync_timer_timeout() -> void:
	c_get_server_clock_time.rpc_id(1, floori(Time.get_unix_time_from_system() * 1000))

@rpc("authority", "call_remote", "unreliable_ordered")
func s_return_server_clock_time(server_clock_time, old_client_clock_time):
	var local_time_when_server_sent_time = ((floori(Time.get_unix_time_from_system() * 1000)) + old_client_clock_time) / 2
	clock_deviation_ms = lerp(int(clock_deviation_ms), local_time_when_server_sent_time - server_clock_time, 0.5)
