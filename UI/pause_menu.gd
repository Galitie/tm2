extends Control

@onready var button_array = [%Continue, %VolumeSlider, %KillSwitch, %Restart, %Quit ]

@export var audio_player : AudioStreamPlayer2D
@export var error_audio_player: AudioStreamPlayer2D
@export var bus_name : String = "Master"
var bus_index : int

var current_position_in_menu : int = 0
var input_paused : bool = true
var set_up : bool = false
var button

func _ready():
	bus_index = AudioServer.get_bus_index(bus_name)


func _physics_process(_delta: float) -> void:
	if !input_paused:
		set_up_pause_menu()
		for player in Globals.game.players:
			var dpad_vertical_input: int =  Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_DOWN) - Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_UP)
			var dpad_horizontal_input: int =  Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_RIGHT) - Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_LEFT)
			if Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_B):
				audio_player.play()
				unpause_game()
				return
			if Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_DOWN) || Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_DPAD_UP):
				current_position_in_menu += dpad_vertical_input
				if current_position_in_menu <= -1:
					current_position_in_menu = button_array.size() - 1
				if current_position_in_menu >= button_array.size():
					current_position_in_menu = 0
				button = button_array[current_position_in_menu]
				audio_player.play()
				button.grab_focus()
			elif Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_A):
				button = button_array[current_position_in_menu]
				if button.disabled:
					error_audio_player.play()
					return
				audio_player.play()
				if button == %Quit:
					get_tree().quit()
				elif button == %Continue:
					audio_player.play()
					unpause_game()
					return
				elif button == %KillSwitch:
					if Globals.game.previous_mode == Globals.game.Modes.FIGHT:
						for mon in Globals.game.players:
							mon.monster.take_damage(null, "", false, 0, 999)
				elif button == %Restart:
					await unpause_game()
					get_tree().change_scene_to_packed(load("uid://cnviuf3qmq26f"))


func unpause_game():
	await audio_player.finished
	hide()
	Globals.game.current_mode = Globals.game.previous_mode
	input_paused = true
	set_up = false
	Globals.game.unpause()


func _on_volume_slider_value_changed(value: float) -> void:
	audio_player.play()
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))


func set_up_pause_menu():
	if !set_up:
		current_position_in_menu = 0
		%Continue.grab_focus()
		if Globals.game.previous_mode != Globals.game.Modes.FIGHT:
			%KillSwitch.disabled = true
		else:
			%KillSwitch.disabled = false
		set_up = true
