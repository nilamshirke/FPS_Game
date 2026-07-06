extends CharacterBody3D
class_name PlayerCharacter

@export var health_bar : ProgressBar

const HEALTH_GRADIENT = preload("res://scenes/resources/health_gradient.tres")

var health_bar_fill_style_box : StyleBoxFlat

func character_setup():
	if health_bar != null:
		health_bar_fill_style_box = health_bar.get_theme_stylebox("fill")
		update_health_bar(1, 1, 0)

func update_health_bar(current_health, max_health, changed_amount):
	if health_bar == null: return
	
	var new_value = current_health / float(max_health)
	health_bar.value = new_value
	health_bar_fill_style_box.bg_color = HEALTH_GRADIENT.gradient.sample(new_value)
