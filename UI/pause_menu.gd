extends Control



func _physics_process(_delta: float) -> void:
	for player in Globals.game.players:
		if Controller.IsButtonJustPressed(player.controller_port, JOY_BUTTON_START):
			hide()
			Globals.game.current_mode = Globals.game.previous_mode
			Globals.game.unpause()
