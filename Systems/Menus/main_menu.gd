class_name MainMenu
extends Control


signal start_requested
signal settings_requested

@export var game_scene: PackedScene
@export var tutorial_scene: PackedScene
@export var settings_menu: Control

@onready var start_button: Button = %StartButton
@onready var tutorial_button: Button = %TutorialButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	start_button.pressed.connect(
		_on_start_pressed
	)

	tutorial_button.pressed.connect(
		_on_tutorial_pressed
	)

	settings_button.pressed.connect(
		_on_settings_pressed
	)

	quit_button.pressed.connect(
		_on_quit_pressed
	)

	start_button.grab_focus()


func _on_start_pressed() -> void:
	start_requested.emit()

	if is_instance_valid(game_scene):
		get_tree().change_scene_to_packed(game_scene)

func _on_tutorial_pressed() -> void:
	if is_instance_valid(tutorial_scene):
		get_tree().change_scene_to_packed(tutorial_scene)

func _on_settings_pressed() -> void:
	settings_requested.emit()

	if is_instance_valid(settings_menu):
		settings_menu.show_menu(false)


func _on_quit_pressed() -> void:
	get_tree().quit()