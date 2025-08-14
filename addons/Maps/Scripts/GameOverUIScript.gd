extends Control

@onready var game_manager: GameManager = get_parent()

func _on_restart_button_pressed():
	if game_manager:
		game_manager.restart_game()

func _on_menu_button_pressed():
	if game_manager:
		game_manager.quit_to_menu()