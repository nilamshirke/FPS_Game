extends Control

@onready var auto_select_timer: Timer = $AutoSelectTimer
@onready var time_left: Label = $TimeLeft

func _process(_delta: float) -> void:
	time_left.text = str(floori(auto_select_timer.time_left))

func activate():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	auto_select_timer.start()

func _on_rifle_button_pressed() -> void:
	weapon_selected(0)
	AudioManager.play_sfx(AudioManager.SFXKeys.UI_CLICK)

func _on_sniper_button_pressed() -> void:
	weapon_selected(1)
	AudioManager.play_sfx(AudioManager.SFXKeys.UI_CLICK)

func _on_shotgun_button_pressed() -> void:
	weapon_selected(2)
	AudioManager.play_sfx(AudioManager.SFXKeys.UI_CLICK)

func weapon_selected(weapon_id):
	auto_select_timer.stop()
	get_tree().call_group("Lobby", "weapon_selected", weapon_id)
	hide()

func _on_auto_select_timer_timeout() -> void:
	weapon_selected(3)
