extends Control

func _on_resume_button_pressed() -> void:
	get_tree().call_group("PlayerLocals", "unpause")

func _on_exit_button_pressed() -> void:
	get_tree().call_group("LocalGameSceneManager", "change_scene", "res://scenes/main_menu.tscn")
	get_tree().call_group("Lobby", "exit_game")
