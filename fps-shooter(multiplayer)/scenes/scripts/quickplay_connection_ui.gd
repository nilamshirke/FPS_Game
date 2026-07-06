extends Control

@onready var status_label = $VBoxContainer/StatusLabel
@onready var back_button = $VBoxContainer/BackButton
@onready var cancel_button = $VBoxContainer/CancelButton

func _enter_tree() -> void:
	hide()
	Server.on_lobby_clients_updated.connect(_on_lobby_clients_updated)
	Server.on_cant_connect_to_lobby.connect(_on_cant_connect_to_lobby)
	Server.on_lobby_locked.connect(_on_lobby_locked)

func activate():
	if Server.peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		back_button.hide()
		cancel_button.show()
		status_label.text = "Connecting to lobby..."
	else:
		back_button.show()
		cancel_button.hide()
		status_label.text = "You are not connected to the server.\nTry restarting the game."
	show()

func _on_lobby_clients_updated(connected_clients, max_clients):
	status_label.text = "Searching for players %d/%d" % [connected_clients, max_clients]

func _on_cant_connect_to_lobby():
	status_label.text = "Server is full! Try again later"
	back_button.show()
	cancel_button.hide()

func _on_lobby_locked():
	status_label.text = "Game starting..."
	back_button.hide()
	cancel_button.hide()

func _on_back_button_pressed() -> void:
	hide()
	AudioManager.play_sfx(AudioManager.SFXKeys.UI_CLICK)

func _on_cancel_button_pressed() -> void:
	hide()
	Server.cancel_quickplay_search()
	AudioManager.play_sfx(AudioManager.SFXKeys.UI_CLICK)
