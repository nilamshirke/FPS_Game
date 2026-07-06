extends VBoxContainer
class_name PlayerInfoRowContainer

@onready var player_name_label: Label = $HBoxContainer/PlayerName
@onready var kills_amount_label: Label = $HBoxContainer/KillsAmount
@onready var deaths_amount_label: Label = $HBoxContainer/DeathsAmount

var player_name = "Player_name"
var kills_amount = 0
var deaths_amount = 0

func _ready() -> void:
	player_name_label.text = player_name
	kills_amount_label.text = str(kills_amount)
	deaths_amount_label.text = str(deaths_amount)

func set_data(_player_name, _kills_amount, _deaths_amount):
	player_name = _player_name
	kills_amount = _kills_amount
	deaths_amount = _deaths_amount
