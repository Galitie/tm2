extends CharacterBody2D
class_name Monster

var max_hp : int = 3
var current_hp : int = max_hp
var base_damage : int = 1
var intelligence : int = 1
var move_speed : float = 50
var attack_speed : int = 1
var crit_chance: int = 1
var crit_multiplier: float = 1.75
var damage_received_mult: float = 1.0
var damage_dealt_mult: float = 1.0
var thorns : bool = false
var poisoned : bool = false
var poison_stack : int = 1
enum attack_type {NONE, MONSTER, BOMB, PROJECTILE, THORN, SLIME, POISON, TYLER}
var current_state : String

var mon_name : String
@onready var name_label = $NameCanvas/Name
@onready var name_label_behind = $NameBehindCanvas/NameBehind
@onready var upgrade_label = $NameUpgrade
@onready var light = $root/Light

var player : Player

@onready var root = $root
@onready var state_machine = $StateMachine
@onready var hp_bar = %HPBar
@onready var hp_bar_behind = %HPBarBehind
@onready var current_hp_label = %current_hp
@onready var current_hp_label_behind = %current_hp_behind
@onready var max_hp_label = %max_hp
@onready var max_hp_label_behind = %max_hp_behind
@onready var animation_player : AnimationPlayer = $root/anim_player
@onready var animation_player_damage = $AnimationPlayer_Damage
@onready var animation_player_heal = $AnimationPlayer_Heal
@onready var heal_label = $Heal
@onready var health_texture : Texture = load("res://UI/health.png")
@onready var low_health_texture : Texture = load("res://UI/health_low.png")
@onready var poop_checker = $root/PoopChecker
@onready var body_collision = $body_collision
@onready var slime_timer = $SlimeTimer
@onready var poison_timer = $PoisonTimer
@onready var audio_player = $AudioStreamPlayer
@onready var paused_audio_player = $PlayDuringPause
@onready var aura = $aura
@onready var winner_particles = $WinnerParticles
@onready var rainbow_particles = %RainbowEffect
@onready var poison_particles = $PoisonParticles
var rainbow_tween : Tween
var rainbow_colors = [
	Color("ff0e1b"),
	Color("ff8c0e"),
	Color("ffff0e"),
	Color("6bff7d"),
	Color("3467ff"),
	Color("a335ff") 
]


var block_texture = load("uid://bn3ju1wjp60ea")
var mirror_block_texture = load("uid://ck7a7uoebctrw")
var thorns_texture = load("uid://mbp3wn4a84i6")

var hitbox_collision
var hurtbox_collision
var hurtbox
var hitbox 
@onready var proximity_chase_area
var attacked : bool = false

var sent_flying: bool = false
var knockback: float
var tyler_position

var debug_mode : bool
@export var pre_loaded_cards : Array[Resource]
var facing : String = "right"
var target_point : Vector2

@export var player_color: Color
var mod_color: Color = Color.TRANSPARENT

#TODO: Raam, temp stuff for explode on death
var temp_timer = Timer.new()
var temp_area = Area2D.new()

var effect_tween: Tween

func _ready():
	add_to_group("DepthEntity")
	current_hp_label.text = str(max_hp)
	current_hp_label_behind.text = str(max_hp)
	max_hp_label.text = str(max_hp)
	max_hp_label_behind.text = str(max_hp)
	hp_bar.max_value = max_hp
	hp_bar_behind.max_value = max_hp
	hp_bar.value = max_hp
	hp_bar_behind.value = max_hp
	generate_random_name()
	state_machine.monster = self
	
	root.material.set_shader_parameter("outer_color", player_color)
	
	# NOTE: Only calculated once for now
	var size_diff: float = Globals.get_window_size_diff()
	var original_line_thickness: float = root.material.get_shader_parameter("line_thickness")
	var new_thickness: float = size_diff * original_line_thickness
	root.material.set_shader_parameter("line_thickness", new_thickness)


func SetCollisionRefs() -> void:
	hitbox = $root/hitbox
	hurtbox = $root/BODY/hurtbox
	hitbox_collision = hitbox.get_node("shape")
	hurtbox_collision = hurtbox.get_node("shape")
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)


func _physics_process(_delta):
	move_and_slide()
	var s: Vector2 = root.scale
	if velocity.length() > 0 and velocity.x > 0:
		s.x = abs(s.x)
		rainbow_particles.scale.x = abs(s.x)
		facing = "right"
	if velocity.length() > 0 and velocity.x < 0:
		s.x = -abs(s.x) 
		rainbow_particles.scale.x = -abs(s.x)
		facing = "left"
	root.scale = s


func _on_hurtbox_area_entered(area):
	if $UnicornTimer.time_left > 0 or current_state.contains("thrown"):
		return
	var attacker: Node
	if area != hitbox:
		if current_state.contains("block"):
			attacker = area.get_parent().get_parent()
			if area.is_in_group("Attack"):
				take_damage(attacker, current_state, true, attack_type.MONSTER)
			# Slime or projectile belongs to the monster, ignore it
			elif (area.is_in_group("Projectile") or area.is_in_group("Slime")) and area.owner.monster == self:
				return
			# if it doesn't, do block stuff
			elif area.is_in_group("Bomb") or area.is_in_group("Slime") or area.is_in_group("Bomb") or area.is_in_group("TylerAttack"):
				take_damage(null, current_state, true)
			return
	
		elif area.is_in_group("Attack"):
			attacker = area.get_parent().get_parent()
			take_damage(attacker, current_state, false, attack_type.MONSTER)
		
		elif area.is_in_group("TylerAttack") and area.get_parent().get_parent().monster != self:
			take_damage(null, current_state, true, attack_type.TYLER)

		elif area.is_in_group("Projectile") and area.owner.monster != self: #don't shoot self
			attacker = area.owner.emitter
			take_damage(null, current_state, true, attack_type.PROJECTILE)
				
		elif area.is_in_group("Bomb"):
			if area.owner is Drop:
				attacker = area.owner.monster
				take_damage(attacker, current_state, true, attack_type.BOMB)
			else:
				take_damage(null, current_state, true, attack_type.BOMB)
		
		elif area.is_in_group("Slime") and area.owner.monster != self:
			if area.global_position.y > global_position.y:
				take_damage(area.owner, current_state, true, attack_type.SLIME)


func take_damage(attacker = null, current_state : String = "", ignore_crit: bool = false, type : attack_type = attack_type.NONE, override_damage : int = 0):
	var unlocks = get_tree().get_nodes_in_group("Unlocks")
	unlocks = unlocks[0]
	var damage : int
	var critted : bool
	var crit_text : String
	var mod_text : String
	var random_modifier : int
	var is_blocking : bool = false
	var shield_broken : bool = false
	if override_damage:
		if $UnicornTimer.time_left > 0:
			return
		modify_hp(-override_damage)
		damage = override_damage
	elif current_state.contains("block") and type != attack_type.POISON:
		is_blocking = true
		if attacker is Monster:
			if attacker.player.shield_breaker:
				var broke_shield = [0,0,1].pick_random()
				if broke_shield:
					shield_broken = true
				else:
					match current_state.to_lower():
						"mirrorblock":
							attacker.take_damage(attacker, attacker.current_state, false, attack_type.MONSTER)
					block_feedback()
					return
			else:
				match current_state.to_lower():
					"mirrorblock":
						attacker.take_damage(attacker, attacker.current_state, false, attack_type.MONSTER)
				block_feedback()
				return
		else: #Not damage from a monster, block it
			block_feedback()
			return
	if type == attack_type.MONSTER:
		if $UnicornTimer.time_left > 0:
			return
		if shield_broken:
			var effect: Sprite2D = $effect
			if effect_tween:
				effect_tween.kill()
			effect.get_node("AnimationPlayer").play("block_broken")
		var attack : String = attacker.state_machine.current_state.name
		match attack.to_lower():
			"bite":
				if (!is_blocking or shield_broken) and attacker != self:
					if attacker.player.bite_heal_more and attacker.current_hp < attacker.max_hp:
						heal_effect(attacker, .10, "HP HEAL")
					else:
						heal_effect(attacker, .05, "HP HEAL")
				if player.poison:
					if player.poison and !player.poison_more and !player.poison_blood_3:
						attacker.poison_stack = 1
					if player.poison_more and !player.poison_blood_3:
						attacker.poison_stack = 2
						$PoisonTimer.wait_time = 8
					if player.poison_blood_3:
						attacker.poison_stack = 3
						$PoisonTimer.wait_time = 6
					attacker.get_poisoned()
		#TODO: Currently a bug that if someone else is doing a mirror block
		# but I have thorns, I am thorning myself over my own attack!
		if thorns:
			var attacker_state = attacker.state_machine.current_state.name.to_lower()
			attacker.take_damage(self, attacker_state, false, attack_type.THORN)
		critted = roll_crit()
		crit_text = " CRIT" if critted && !ignore_crit else ""
		random_modifier = randi_range(0,1)
		damage = round(attacker.base_damage * (attacker.crit_multiplier if critted else 1.0) * attacker.damage_dealt_mult * damage_received_mult) + random_modifier 
		if damage == 0:
			damage = 1
		modify_hp(-damage)
	elif type == attack_type.TYLER:
		if $UnicornTimer.time_left > 0:
			return
		damage = floori(current_hp / 2)
		if damage == 0:
			damage = 1
		modify_hp(-damage)
	elif type == attack_type.THORN:
		if $UnicornTimer.time_left > 0:
			return
		if attacker != self:
			await get_tree().create_timer(.25).timeout
			damage = 1
			mod_text = " THORN"
			modify_hp(-damage)
			thorn_effect()	
	elif type == attack_type.POISON:
		if $UnicornTimer.time_left > 0:
			return
		mod_monster(Color("6bff7d"))
		get_tree().create_tween().tween_method(mod_monster, Color("6bff7d"), mod_color, 1).set_trans(Tween.TRANS_CUBIC)
		mod_text = " POISON"
	elif type == attack_type.BOMB:
		if $UnicornTimer.time_left > 0:
			return
		if attacker != null:
			if player.bomb_no_damage and attacker == self:
				block_feedback()
				return
		random_modifier = randi_range(-3,0)
		damage = round(10 + random_modifier)
		modify_hp(-damage)
	elif type == attack_type.PROJECTILE:
		if $UnicornTimer.time_left > 0:
			return
		if player.super_matrix:
			var rand = [1,2].pick_random()
			if rand == 1:
				block_feedback()
				heal_label.text = "DODGED"
				animation_player_heal.play("heal")
				return
		elif player.matrix:
			var rand = [1,2,3].pick_random()
			if rand == 1:
				block_feedback()
				heal_label.text = "DODGED"
				animation_player_heal.play("heal")
				return
		random_modifier = randi_range(1,5)
		damage = random_modifier
		modify_hp(-damage)
	elif type == attack_type.SLIME:
		if $UnicornTimer.time_left > 0:
			return
		damage = randi_range(1,5)
		mod_text = " SLIME"
		attacker.remove_slime()
		modify_hp(-damage)
	if Globals.is_sudden_death_mode:
		if $UnicornTimer.time_left > 0:
			return
		damage = 999
		modify_hp(-damage)
	$Damage.text = str(int(damage)) + crit_text + mod_text
	unlocks.add_counter("total_damage_dealt", int(damage))
	animation_player_damage.play("damage")
	hit_effect(critted, shield_broken)
	if $UnicornTimer.time_left > 0:
			return
	state_machine.transition_state("hurt")
	if current_hp <= 0:
		if player.zombie and !player.revived and !Globals.is_sudden_death_mode:
			zombify()
			return
		elif player.zombie_sudden_death and !player.revived and Globals.is_sudden_death_mode:
			zombify()
			return
		toggle_collisions(false)
		if player.death_explode and !Globals.is_sudden_death_mode:
			explode_on_death()
		if Globals.is_sudden_death_mode:
			send_flying(attacker)
		Globals.game.count_death(self)
		unlocks.add_counter("total_bunnies_killed", 1)


#TODO: Raam explosion animation???
func explode_on_death():
	mod_monster(Color("ff0e1b"))
	temp_area = Area2D.new()
	var temp_collision = CollisionShape2D.new()
	var temp_shape_resource = CircleShape2D.new()
	var temp_sprite = Sprite2D.new()
	var temp_audio = AudioStreamPlayer2D.new()
	temp_audio.stream = load("uid://boyc823kxorwi")
	temp_audio.autoplay = true
	temp_sprite.texture = load("uid://cgrc4jxdyeooy")
	temp_sprite.scale = Vector2(3,3)
	temp_shape_resource.radius = hurtbox_collision.shape.size.x * 1.15
	temp_collision.shape = temp_shape_resource
	temp_area.add_to_group("Bomb")
	temp_area.add_to_group("CleanUp")
	temp_area.add_child(temp_collision)
	temp_area.add_child(temp_audio)
	temp_timer = Timer.new()
	temp_timer.timeout.connect(_on_temp_timer_timeout)
	temp_area.add_child(temp_sprite)
	temp_area.add_child(temp_timer)
	temp_timer.wait_time = .30
	temp_timer.autostart = true
	await get_tree().create_timer(.50).timeout
	call_deferred("add_child", temp_area)

#TODO: Raam explosion animation???
func _on_temp_timer_timeout():
	if temp_area != null:
		temp_area.queue_free()


func zombify():
	state_machine.transition_state("zombie")
	toggle_collisions(false)
	modify_hp(null, 1)
	$ZombieTimer.start()


func unzombify():
	player.revived = false
	mod_color = Color.TRANSPARENT
	mod_monster(mod_color)

func start_unicorn_immunity():
	$UnicornTimer.start()
	rainbow_effect()
	$UnicornTime.play()
	await $UnicornTime.finished

	

func rainbow_effect():
	rainbow_tween = get_tree().create_tween()
	rainbow_tween.set_loops()

	for i in range(rainbow_colors.size()):
		var next_color = rainbow_colors[(i + 1) % rainbow_colors.size()]

		rainbow_tween.tween_method(
			mod_monster,
			rainbow_colors[i],
			next_color,
			.10
		).set_trans(Tween.TRANS_CUBIC)


func stop_rainbow():
	if rainbow_tween and rainbow_tween.is_running():
		rainbow_tween.kill()
	mod_color = Color.TRANSPARENT
	mod_monster(mod_color)


func _on_zombie_timer_timeout():
	play_generic_sound("uid://s01jaub4gq8s")
	player.revived = true
	$Heal.text = "+1 HP ZOMBIE"
	animation_player_heal.play("heal")
	toggle_collisions(true)
	if Globals.game.current_mode != Globals.game.Modes.UPGRADE or Globals.game.Modes.GAME_END:
		state_machine.transition_state("getupandgo")
		mod_monster(Color(0.0, 0.39, 0.0, 0.7))
	else:
		state_machine.transition_state("upgradestart")


func modify_hp(amount, set_hp_amount = null):
	if set_hp_amount != null:
		current_hp = clamp(set_hp_amount, 1, max_hp)
	else:
		current_hp = clamp(current_hp + amount, 0, max_hp)
	current_hp_label.text = str(current_hp)
	current_hp_label_behind.text = str(current_hp)
	hp_bar.value = current_hp
	hp_bar_behind.value = current_hp
	update_hp_color()


func modify_max_hp(amount):
	max_hp = clamp(max_hp + amount, 1, 1000)
	max_hp_label.text = str(max_hp)
	max_hp_label_behind.text = str(max_hp)
	hp_bar.max_value = max_hp
	hp_bar_behind.max_value = max_hp


func hit_effect(crit: bool = false, shield_broken: bool = false) -> void:
	if shield_broken:
		play_generic_sound("uid://dqxckyrkr4ax5", -4.0)
	elif crit:
		play_generic_sound("uid://dfjgpdho3lcvd", -5.0)
	else:
		play_generic_sound("uid://djhtlpq02uk4n", -5.0)
	mod_monster(Color("ff0e1b"))
	get_tree().create_tween().tween_method(mod_monster, Color("ff0e1b"), mod_color, 1).set_trans(Tween.TRANS_CUBIC)


func mod_monster(color: Color) -> void:
	MonsterGeneration.ModulateMonster(self, color)


func play_generic_sound(uid: String, volume_db: float = 0.0) -> void:
	audio_player.stream = load(uid)
	audio_player.pitch_scale = randf_range(0.8, 1.2)
	audio_player.volume_db = volume_db
	audio_player.play()
	await audio_player.finished
	audio_player.pitch_scale = 1.0

func play_during_pause_sound(uid: String, volume_db: float = 0.0):
	paused_audio_player.stream = load(uid)
	paused_audio_player.pitch_scale = randf_range(0.8, 1.2)
	paused_audio_player.volume_db = volume_db
	paused_audio_player.play()
	await paused_audio_player.finished
	paused_audio_player.pitch_scale = 1.0

func thorn_effect() -> void:
	play_generic_sound("uid://can2y656sbycd", -5.0)
	mod_monster(Color("6bff7d"))
	get_tree().create_tween().tween_method(mod_monster, Color("6bff7d"), mod_color, 1).set_trans(Tween.TRANS_CUBIC)
	toggle_effect_graphic(true, EffectType.THORNS)
	await get_tree().create_timer(0.5).timeout
	toggle_effect_graphic(false)


func block_feedback() -> void:
	play_generic_sound("uid://cf8aw1xy3pg34")
	mod_monster(Color("3467ff"))
	get_tree().create_tween().tween_method(mod_monster, Color("3467ff"), mod_color, 1).set_trans(Tween.TRANS_CUBIC)


func heal_effect(attacker:Monster, amount: float, label_text: String):
	var heal_amount = roundi(attacker.max_hp * amount)
	if heal_amount <= 0:
		heal_amount = 1
	attacker.modify_hp(heal_amount)
	attacker.heal_label.text = "+"+ str(heal_amount) + " " + label_text
	attacker.animation_player_heal.play("heal")


func send_flying(attacker: Node) -> void:
	mod_monster(Color("ff0e1b"))
	sent_flying = true
	state_machine.transition_state("knockedout")
	var attacker_position: Vector2
	if attacker != null:
		attacker_position = attacker.global_position
	else:
		attacker_position = global_position
	knockback = (global_position - attacker_position).normalized().x
	play_during_pause_sound("uid://dfjgpdho3lcvd")
	Globals.game.freeze_frame(self)
	await get_tree().create_timer(1).timeout
	Controller.Vibrate(player.controller_port, 1, 1, .75)


func update_hp_color():
	if current_hp <= (max_hp / 3.0):
		hp_bar.texture_progress = low_health_texture
		hp_bar_behind.texture_progress = low_health_texture
	else:
		hp_bar.texture_progress = health_texture
		hp_bar_behind.texture_progress = health_texture


func move_name_upgrade():
	$NameUpgrade.visible = true
	name_label.visible = false
	name_label_behind.visible = false


func move_name_fight():
	$NameUpgrade.visible = false
	name_label.visible = true
	name_label_behind.visible = true


func toggle_collisions(is_enabled: bool):
	hurtbox_collision.set_deferred("disabled", !is_enabled)
	body_collision.set_deferred("disabled", !is_enabled)
	hitbox_collision.set_deferred("disabled", true)


func roll_crit() -> bool:
	var chance = randi_range(1,100)
	if crit_chance >= chance:
		return true
	return false


func generate_random_name():
	var name_parts = []
	var title_start_list = ["Witch-King", "Master", "Eru", "Sir", "Madam", "Lord", "My Lady", "Baron", "Baroness", "Count", "Countess", "Duke", "Princess", "Duchess", "Emperor", "Empress", "King", "Queen", "Prince", "Dark Lord", "Archduke", "High Priest", "Commander", "Captain", "Major", "General", "Colonel", "Admiral", "Professor", "Dr.", "Reverend", "The Honorable", "Your Grace", "Warden", "Inquisitor", "Chancellor", "Vizier", "Grandmaster", "Sovereign", "Archmage", "Mystic", "The Unyielding", "Lil'", "The Gentle", "The Great", "Super", "O'", "Dear", "Darling", "Mega", "Champion", "Mr.", "Miss", "Dame", "Overlord", "Warlord", "Sheriff", "President", "Prof.", "The Magic", "High King", "Steward"]
	var first_name_prefixes = ["Chin", "Salem", "Skelly", "Scooby", "Snuggle", "Fluffy", "Bunny", "Cuddle", "Muffin", "Puffy", "Doodle", "Wiggly", "Tootsie", "Chubby", "Fuzzy", "Wubby", "Jiggly", "Nibbles", "Boop", "Pookie", "Winky", "Bubbles", "Sprinkle", "Taffy", "Wobble", "Twirly", "Giggly", "Zippy", "Blinky", "Snoot", "Scooty", "Tater", "Tinky", "Tippy", "Mochi", "Mopsy", "Coco", "Tuggy", "Wubby", "Twinkle", "Squee", "Dizzy", "Blinky", "Nibby", "Smoosh", "Pip", "Huggy", "Binky", "Rolo", "Peachy", "Baba", "Boopsy", "Sniffy", "Derek", "Bruce", "Dan", "Tim", "Dennis", "Tushy", "Daddy", "Fabio", "Nippy", "Weenie", "Nubby", "Nub", "Batty", "Bobo", "Piggy", "Shmeckle","Lily", "Dale", "Egg", "Humpy", "Mac", "Fitz", "Von", "Van", "Pickle", "Baby", "Sabun", "Goober", "Gob", "Robo", "Niblet", "Bongo", "Noodle", "Spooky", "Batty", "Drago", "Peepee", "Digi", "Bee", "Rat", "Gus", "Jim", "Chester", "Loki", "Tyler", "Sabrina", "Ryan", "Talia", "Galit", "Carson", "Julian", "Adam", "Cleo", "Ada", "Bast", "Bumi"]
	var last_name_suffixes = ["roo","wump", "humps" , "wuff", "kins", "poo", "buns", "muff", "wubby", "wuzzy", "boo", "bean", "puff", "snug", "wiggles", "socks", "nugget", "bop", "tush", "sniff", "chub", "nubs", "flop", "snick", "pookie", "bloop", "giggles", "lumps", "floops", "tickles", "munch", "lolly", "hug", "nuzzle", "tots", "zoo", "binky", "sweetie", "nib", "toes", "twix", "peeps", "bubbles", "piddles", "gushs", "wubs", "sprig", "doodles", "noms", "bits", "squeaks", "mon", "nips", "butts", "cheeks", "frog", "shmoops", "shrimps", "prickles", "ween", "burt", "smeeks", "licky", "wax", "pops", "nops", "tits", "shnicky", "hots", "shits", "dicks", "poopsy", "poops", "pug", "pips", "legs", "vicky", "goobs", "goober", "bats", "balls", "lops", "bee", "schnee", "bags", "nut", "staff", "ass", "piss", "bones", "chin"]
	var end_name_suffixes = ["Jr.", "Sr.", "II", "III", "Esq.", "PhD", "The Undying", "The Maw", "The Forsaken", "The Cute", "The Unbearable", "The Cruel", "The Worn", "The Loved", "The Joyful", "The Kind", "The Stinky", "The Opulent", "The Grim", "The Cursed", "The Faded", "The Burdened", "The Adorable", "The Weird", "The Beefy", "The Elderly", "The Bloodthirsty", "The Sexy", "The Horny", "The Terrible", "The Hideous", "The Vile", "The Cutie", "The Beefcake", "The Hunk", "The Twinkly", "The Generous", "The Gulliable", "The Handsome", "The Shitty", "The Dark", "of Fuckshire", "of Yore", "of Legend", "The Wicked", "The Fabulous", "The Baby", "The Ghastly", "The Timid", "The Hunk", "The Poopy", "The Godly", "The Shafted", "The Treasure", "V", "MD", "The Mighty", "of Chaos", "of Shadows", "The Cringe", "The Creep", "of Tinkles", "The White", "The Grey", "The Thick", "of Gondor", "of Mordor", "The Deadly", "The Undead", "The Boney"]
	if randi() % 4 == 0:
		name_parts.append(title_start_list[randi() % title_start_list.size()])
	var first_name = first_name_prefixes[randi() % first_name_prefixes.size()]
	if randi() % 2 == 0:
		first_name += last_name_suffixes[randi() % last_name_suffixes.size()]
	name_parts.append(first_name)
	if randi() % 4 == 0:
		name_parts.append(end_name_suffixes[randi() % end_name_suffixes.size()])
	var whole_name: String =  " ".join(name_parts)
	name_label.text = whole_name
	name_label_behind.text = whole_name
	upgrade_label.text = whole_name
	mon_name = whole_name
	return whole_name

enum EffectType { BLOCK, MIRROR_BLOCK, THORNS }


func toggle_effect_graphic(toggle: bool, type: EffectType = EffectType.BLOCK) -> void:
	var effect_sprite: Sprite2D = $effect
	
	if (toggle):
		match type:
			EffectType.BLOCK:
				effect_sprite.texture = block_texture
			EffectType.MIRROR_BLOCK:
				effect_sprite.texture = mirror_block_texture
			EffectType.THORNS:
				effect_sprite.texture = thorns_texture
	effect_sprite.z_index = z_index + 1
	
	if toggle:
		effect_sprite.get_node("AnimationPlayer").play("RESET")
	
		if type == EffectType.THORNS && Globals.is_sudden_death_mode:
			effect_sprite.modulate = Color.WHITE
		else:
			effect_sprite.modulate = Color.TRANSPARENT
			effect_tween = create_tween()
			effect_tween.tween_property(effect_sprite, "modulate", Color.WHITE, 0.25)
	else:
		effect_tween = create_tween()
		effect_tween.tween_property(effect_sprite, "modulate", Color.TRANSPARENT, 0.25)

func _on_slime_timer_timeout():
	if player.slime_trail and current_hp > 0 and velocity != Vector2.ZERO:
		spawn_slime()


func set_thorns() -> void:
	thorns = true
	aura.visible = true


func spawn_slime():
	var slime = preload("uid://upayf74ibwcl").instantiate()
	slime.monster = self
	slime.global_position = global_position + Vector2(0,30)
	if player.larger_slimes:
		slime.scale += Vector2(randf_range(.50,.70), randf_range(.50,.70))
	if player.longer_slimes:
		slime.lifetime = 8
	get_tree().get_root().get_node("Game").add_child(slime)
	slime.add_to_group("Slime")
	slime.add_to_group("CleanUp")


func _on_unicorn_timer_timeout() -> void:
	stop_rainbow()


func get_poisoned():
	if !poisoned:
		play_generic_sound("res://sounds/poison.ogg")
		poisoned = true
	$PoisonTimer.start()
	poison_particles.emitting = true


func _on_poison_timer_timeout() -> void:
	if poisoned:
		take_damage(null, current_state, true, attack_type.POISON, poison_stack)
		

func _on_throwing_mon(attacker_tyler):
	tyler_position = attacker_tyler
	state_machine.transition_state("beingthrown")
