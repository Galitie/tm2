extends CharacterBody2D

var player : Player
@onready var monster : Monster

@onready var canvas = $canvas
@onready var anim_player = $anim_player
@onready var state_timer = $StateTimer
@onready var audio = $audio

enum States {IDLE, NAPPING, FOLLOWING, KNOCKED_OUT, UPGRADE, FIGHT_START}
var keys = ["IDLE", "NAPPING", "FOLLOWING", "KNOCKED_OUT", "UPGRADE", "FIGHT_START"]
var weights = [.5,.5,1,0,0,0]
var current_state : States = States.IDLE
var rng = RandomNumberGenerator.new()
var nap_time: float = 5

var direction
var move_speed

var walk_audio : String = "res://sounds/tyler_walk.ogg"

func _ready():
	add_to_group("DepthEntity")
	var size_diff: float = Globals.get_window_size_diff()
	var original_line_thickness: float = canvas.material.get_shader_parameter("line_thickness")
	var new_thickness: float = size_diff * original_line_thickness
	player = monster.player
	canvas.material.set_shader_parameter("line_thickness", new_thickness)
	canvas.material.set_shader_parameter("outer_color", monster.player_color)
	velocity = Vector2.ZERO
	move_speed = monster.move_speed * 2
	set_state(States.UPGRADE)


func _physics_process(_delta: float) -> void:
	if current_state == States.FOLLOWING:
		direction = monster.global_position - global_position
		if direction.length() > 100 and monster.current_hp > 0:
			velocity = direction.normalized() * move_speed
		else:
			velocity = Vector2()
	move_and_slide()
	if monster.current_hp == 0 and current_state != States.KNOCKED_OUT:
		state_timer.stop()
		set_state(States.KNOCKED_OUT)


func set_state(new_state : States) -> void:
	if new_state != current_state:
		anim_player.play("RESET")
		anim_player.advance(0)
		audio.stop()
	current_state = new_state
	match current_state:
		States.IDLE:
			anim_player.play("tyler_idle")
			velocity = Vector2.ZERO
			state_timer.wait_time = randf_range(2,5)
			state_timer.start()
		States.NAPPING:
			anim_player.play("tyler_sleep")
			velocity = Vector2.ZERO
			state_timer.wait_time = nap_time
			state_timer.start()
		States.FOLLOWING:
			play_audio(walk_audio, 15, true)
			anim_player.play("tyler_walk")
			state_timer.wait_time = randf_range(2,5)
			state_timer.start()
		States.KNOCKED_OUT:
			velocity = Vector2.ZERO
			anim_player.play("tyler_knocked_out")
			get_tree().create_tween().tween_method(func(value): canvas.material.set_shader_parameter("alpha", value), 1.0, 0.5, 1.0)
			canvas.material.set_shader_parameter("outer_color", Color.TRANSPARENT)
			z_index = -10
		States.UPGRADE:
			z_index = 0
			velocity = Vector2.ZERO
			get_tree().create_tween().tween_method(func(value): canvas.material.set_shader_parameter("alpha", value), 0.5, 1.0, 0.25)
			get_tree().create_tween().tween_method(func(value): canvas.material.set_shader_parameter("outer_color", value), Color(0.0, 0.0, 0.0, 0.0), monster.player_color, 0.25)
			global_position = player.upgrade_pos - Vector2(100,0)
			anim_player.play("tyler_idle")
		States.FIGHT_START:
			velocity = Vector2.ZERO
			global_position = player.fight_pos - Vector2(175,0)
			choose_new_state()


func choose_new_state(new_state = null):
	state_timer.stop()
	if new_state == null:
		new_state = keys[rng.rand_weighted(weights)]
		set_state(States[new_state])
	else:
		set_state(new_state)


func _on_state_timer_timeout() -> void:
	if current_state not in [States.KNOCKED_OUT, States.UPGRADE]:
		choose_new_state()


func play_audio(audio_ref : String, db : float = 0.0, pitch : bool = false):
	audio.stream = load(audio_ref)
	audio.volume_db = db
	if pitch:
		audio.pitch_scale = randf_range(0.8, 1.2)
	else:
		audio.pitch_scale = 1
	audio.play()
	
