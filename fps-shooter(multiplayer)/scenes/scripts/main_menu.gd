extends Control

@onready var username_input: LineEdit = $Menu/MarginContainer/VBoxContainer/UsernameInput

const USERNAME_SAVE_PATH = "user://player_name.dat"

func _ready() -> void:
	if FileAccess.file_exists(USERNAME_SAVE_PATH):
		var file = FileAccess.open(USERNAME_SAVE_PATH, FileAccess.READ)
		username_input.text = file.get_as_text().left(16)
	
	AudioManager.play_music(AudioManager.MusicKeys.MENU_MUSIC)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("click"):
		AudioManager.play_sfx(AudioManager.SFXKeys.UI_CLICK)

func _on_play_button_pressed() -> void:
	var player_name = username_input.text
	if player_name.is_empty():
		player_name = "Player_#" + str(randi() % 1024)
	var file = FileAccess.open(USERNAME_SAVE_PATH, FileAccess.WRITE)
	file.store_string(player_name)
	
	Server.try_connect_client_to_lobby(player_name)
	$QuickplayConnectionUI.activate()
