extends Node2D
@onready var pause_menu: Panel = $CanvasLayer/Panel/PauseMenu


func _on_menu_btn_pressed() -> void:
	pause_menu.visible = true


func _on_resume_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/arena/arena.tscn")


func _on_quit_button_pressed() -> void:
	get_tree().quit()
