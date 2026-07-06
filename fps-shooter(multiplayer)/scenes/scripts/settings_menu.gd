extends VBoxContainer

@onready var background_audio_check_box: CheckBox = $HBoxContainer/BackgroundAudioCheckBox
@onready var sfx_audio_check_box: CheckBox = $HBoxContainer2/SFXAudioCheckBox

func _ready() -> void:
	background_audio_check_box.button_pressed = not SettingsManager.mute_bg_enabled
	sfx_audio_check_box.button_pressed = not SettingsManager.mute_sfx_enabled

func _on_background_audio_check_box_toggled(toggled_on: bool) -> void:
	SettingsManager.set_bg_audio_mute(not toggled_on)

func _on_sfx_audio_check_box_toggled(toggled_on: bool) -> void:
	SettingsManager.set_sfx_audio_mute(not toggled_on)
