extends Control

@onready var button_array = [%Continue, %VolumeSlider, %Restart, %Quit ]

@export var audio_player : AudioStreamPlayer2D
@export var bus_name : String = "Master"
var bus_index : int

var current_position_in_menu : int = 0
var input_paused : bool = true
var button

func _ready():
	bus_index = AudioServer.get_bus_index(bus_name)

func _physics_process(_delta: float) -> void:
	if !input_paused:
		button_array[current_position_in_menu].grab_focus()
		for player in Globals.game.players:
			var dpad_vertical_input: int =  Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_DOWN) - Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_UP)
			var dpad_horizontal_input: int =  Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_RIGHT) - Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_LEFT)
			#if Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_START) or Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_B):
				#unpause_game()
				# This caused the menu to quickly open then close lol
			if Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_DOWN) || Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_UP):
				current_position_in_menu += dpad_vertical_input
				if current_position_in_menu <= -1:
					current_position_in_menu = button_array.size() - 1
				if current_position_in_menu >= button_array.size():
					current_position_in_menu = 0
				button = button_array[current_position_in_menu]
				button.grab_focus()
				audio_player.play()
			elif Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_A):
				audio_player.play()
				if button == %Quit:
					get_tree().quit()
				if button == %Continue:
					audio_player.play()
					unpause_game()
				if button == %Restart:
					await unpause_game()
					get_tree().change_scene_to_packed(load("uid://cnviuf3qmq26f"))


func unpause_game():
	hide()
	Globals.game.current_mode = Globals.game.previous_mode
	input_paused = true
	Globals.game.unpause()


func _on_volume_slider_value_changed(value: float) -> void:
	audio_player.play()
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
