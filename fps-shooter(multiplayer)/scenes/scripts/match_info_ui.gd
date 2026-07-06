extends Control

@onready var blue_team_score: Label = $MarginContainer/HBoxContainer/BlueTeamScorePanel/BlueScore
@onready var red_team_score: Label = $MarginContainer/HBoxContainer/RedTeamScorePanel/RedScore
@onready var minutes_left: Label = $MarginContainer/HBoxContainer/MatchTimeLeftPanel/MarginContainer/HBoxContainer/Minutes
@onready var seconds_left: Label = $MarginContainer/HBoxContainer/MatchTimeLeftPanel/MarginContainer/HBoxContainer/Seconds
@onready var elimination_texts_container: VBoxContainer = $MarginContainer/EliminationTextsContainer
@onready var eliminate_label_animation_player: AnimationPlayer = $EliminatedLabel/EliminateLabelAnimationPlayer

const BLUE_TEAM_COLOR = "#0087ff"
const RED_TEAM_COLOR = "#ff4d00"

func _ready() -> void:
	update_score(0, 0)
	update_match_time_left(0)

func update_score(blue_score, red_score):
	blue_team_score.text = str(blue_score)
	red_team_score.text = str(red_score)

func update_match_time_left(time_left : int):
	var minutes = time_left / 60
	var seconds = time_left - minutes * 60
	
	minutes_left.text = str(minutes).lpad(2, "0")
	seconds_left.text = str(seconds).lpad(2, "0")

func show_elimination_text(killer_id, killed_id, killer_name, killer_team, killed_name, killed_team):
	var elimination_text = preload("res://scenes/elimination_text.tscn").instantiate()
	var killer_color = BLUE_TEAM_COLOR if killer_team == 0 else RED_TEAM_COLOR
	var killed_color = BLUE_TEAM_COLOR if killed_team == 0 else RED_TEAM_COLOR
	elimination_text.text = "[color=%s]%s[/color]  killed  [color=%s]%s[/color]" % [
		killer_color, killer_name, killed_color, killed_name
	]
	
	elimination_texts_container.add_child(elimination_text)
	
	if killer_id == multiplayer.get_unique_id() and killer_id != killed_id:
		eliminate_label_animation_player.play("animate_eliminated_label")
