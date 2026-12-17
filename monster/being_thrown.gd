extends State
class_name BeingThrown

var monster: CharacterBody2D
var throw = false
var hit_ground = false
var random_direction


func Enter():
	random_direction = Vector2(randf_range(-1.0, 1.0),randf_range(-1.0, 1.0)).normalized()
	monster.velocity = Vector2.ZERO
	monster.animation_player.play("idle")
	get_tree().create_tween().tween_property(monster, "rotation_degrees", 180, .25)
	get_tree().create_tween().tween_property(monster, "global_position", monster.tyler_position.throw_position.global_position, .25)
	await get_tree().create_timer(.5).timeout
	throw = true
	await get_tree().create_timer(1).timeout
	Controller.Vibrate(monster.player.controller_port, 1, 1, .50)
	throw = false
	hit_ground = true


func Update(delta:float):
	if throw:
		monster.global_position += random_direction * 500 * delta
		monster.rotation += 10.0 * delta
	if hit_ground:
		monster.rotation_degrees = 0
		monster.rotation = 0
		monster.global_rotation = 0
		monster.global_rotation_degrees = 0
		hit_ground = false
		monster.velocity = Vector2.ZERO
		monster.take_damage(null, "" , true, monster.attack_type.THROWN)


func Exit():
	var root: Node2D = monster.get_node("root")
	var s: Vector2 = root.scale
	s.x = abs(s.x)
	root.scale = s
	throw = false
	hit_ground = false
	monster.rotation_degrees = 0
	monster.rotation = 0
	monster.global_rotation = 0
	monster.global_rotation_degrees = 0
	
func animation_finished(anim_name: String) -> void:
	pass
