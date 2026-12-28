extends CharacterBody2D

var player : Player
@onready var monster : Monster
var monster_state

@onready var canvas = $canvas
@onready var anim_player = $anim_player
@onready var state_timer = $StateTimer
@onready var audio = $audio
@onready var throw_position = $throw_position

enum States {IDLE, NAPPING, FOLLOWING, KNOCKED_OUT, UPGRADE, FIGHT_START, CHASING, THROWING, FIRE_BREATHING} #Be careful changing the order
var keys = ["IDLE", "NAPPING", "FOLLOWING", "KNOCKED_OUT", "UPGRADE", "FIGHT_START", "CHASING", "THROWING","FIRE_BREATHING"]
var weights = [.5,.5,1,0,0,0,.5,0,.5] #Be careful changing the order
var current_state : States = States.IDLE
var rng = RandomNumberGenerator.new()
var nap_time: float = 5

var direction
var move_speed
var walk_audio : String = "res://sounds/tyler_walk.ogg"

var target_mon : Monster = null
var target_mon_state
var is_summoned = false

func _ready():
	add_to_group("DepthEntity")
	var size_diff: float = Globals.get_window_size_diff()
	var original_line_thickness: float = canvas.material.get_shader_parameter("line_thickness")
	var new_thickness: float = size_diff * original_line_thickness
	player = monster.player
	canvas.material.set_shader_parameter("line_thickness", new_thickness)
	canvas.material.set_shader_parameter("outer_color", monster.player_color)
	velocity = Vector2.ZERO
	move_speed = monster.move_speed * 1.25
	play_audio("uid://bfa4vnx1wdfxm", 10.00)


func _physics_process(_delta: float) -> void:
	monster_state = monster.state_machine.current_state.name.to_lower()
	if current_state == States.FOLLOWING:
		direction = monster.global_position - global_position
		if direction.length() > 100 and monster.current_hp > 0:
			velocity = direction.normalized() * move_speed
		else:
			velocity = Vector2()
			state_timer.stop()
			choose_new_state()
	if current_state == States.CHASING and (target_mon == null or target_mon.current_hp <= 0):
		choose_new_state()
	elif current_state == States.CHASING:
		direction = target_mon.global_position - global_position
		target_mon_state = target_mon.state_machine.current_state.name.to_lower()
		if direction.length() > 50 and target_mon.current_hp > 0:
			velocity = direction.normalized() * move_speed
		elif !target_mon_state.contains("block"):
			state_timer.stop()
			choose_new_state(States.THROWING)
			target_mon._on_throwing_mon(self)
	move_and_slide()
	if monster.current_hp == 0 and current_state != States.KNOCKED_OUT:
		state_timer.stop()
		set_state(States.KNOCKED_OUT)
	if monster_state == "win":
		set_state(States.UPGRADE)
	if monster_state == "lose" and current_state != States.KNOCKED_OUT:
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
			play_audio("uid://b3qa6dj0at08k", 0, true, true)
			anim_player.play("tyler_sleep")
			velocity = Vector2.ZERO
			state_timer.wait_time = nap_time
			state_timer.start()
		States.FOLLOWING:
			play_audio(walk_audio, 15, true, true)
			anim_player.play("tyler_walk")
			state_timer.wait_time = randf_range(2,5)
			state_timer.start()
		States.KNOCKED_OUT:
			velocity = Vector2.ZERO
			anim_player.play("tyler_knocked_out")
			get_tree().create_tween().tween_method(func(value): canvas.material.set_shader_parameter("alpha", value), 1.0, 0.5, 1.0)
			canvas.material.set_shader_parameter("outer_color", Color.TRANSPARENT)
			z_index = -99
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
		States.CHASING:
			select_target()
			anim_player.play("tyler_walk")
			state_timer.wait_time = 3
			state_timer.start()
		States.THROWING:
			velocity = Vector2.ZERO
			if target_mon.current_hp > 0:
				anim_player.play("tyler_throw")
				await anim_player.animation_finished
				choose_new_state()
			else:
				choose_new_state()
		States.FIRE_BREATHING:
			var rand_direction = [0,1].pick_random()
			if rand_direction:
				$GarbageAttack.scale.x = -1
			else:
				$GarbageAttack.scale.x = 1
			velocity = Vector2.ZERO
			anim_player.play("tyler_garbage_attack")
			await anim_player.animation_finished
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


func play_audio(audio_ref : String, db : float = 0.0, pitch : bool = false, loop = false):
	audio.stream = load(audio_ref)
	if loop:
		audio.stream.loop = true
	else:
		audio.stream.loop = false
	audio.volume_db = db
	if pitch:
		audio.pitch_scale = randf_range(0.7, 1.5)
	else:
		audio.pitch_scale = 1
	audio.play()


func select_target() -> void:
	var targetable_monsters = _get_targetable_monsters()
	if targetable_monsters.size() > 0:
		target_mon = targetable_monsters.pick_random()
	else:
		target_mon = null
		choose_new_state()


func _get_targetable_monsters() -> Array[CharacterBody2D]:
	var targetable: Array[CharacterBody2D] = []
	var mons = get_tree().get_nodes_in_group("Monster")
	mons.erase(monster)

	for mon in mons:
		if mon.current_hp > 0:
			targetable.append(mon)

	return targetable

func get_caffinated():
	weights[1] = 0
	$canvas/BODY/ITEM.visible = true


func summon():
	if is_summoned:
		player.tyler.set_state(5) #Fightmode
	else:
		anim_player.play("summon")
		play_audio("uid://bsbuisim3x65o")
		await anim_player.animation_finished
		anim_player.play("tyler_throw")
		play_audio("uid://drv4tvxa7hl2v", -5.0)
		await anim_player.animation_finished
		is_summoned = true
		choose_new_state()
