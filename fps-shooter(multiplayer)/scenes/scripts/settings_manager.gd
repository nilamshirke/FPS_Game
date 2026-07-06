extends Node

var mute_sfx_enabled = false
var mute_bg_enabled = false

func set_bg_audio_mute(enabled):
	mute_bg_enabled = enabled
	AudioServer.set_bus_mute(1, enabled)

func set_sfx_audio_mute(enabled):
	mute_sfx_enabled = enabled
	AudioServer.set_bus_mute(2, enabled)
