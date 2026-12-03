extends State
class_name BeingThrown

var monster: CharacterBody2D
var throw = false
var hit_ground = false


func Enter():
	monster.velocity = Vector2.ZERO
	monster.animation_player.play("idle")
	get_tree().create_tween().tween_property(monster, "rotation_degrees", 180, .50)
	get_tree().create_tween().tween_property(monster, "global_position", monster.tyler_position.throw_position.global_position, .50)
	await get_tree().create_timer(1).timeout
	throw = true
	await get_tree().create_timer(1.5).timeout
	Controller.Vibrate(monster.player.controller_port, 1, 1, .50)
	throw = false
	hit_ground = true


func Update(delta:float):
	if throw:
		monster.global_position += Vector2((monster.global_position - monster.tyler_position.position).normalized().x, -1.0) * 500 * delta
		monster.rotation += 10.0 * delta
	if hit_ground:
		monster.global_rotation = 0
		monster.global_rotation_degrees = 0
		hit_ground = false
		monster.take_damage(null, "" , true, monster.attack_type.THROWN)


func Exit():
	monster.global_rotation = 0
	monster.global_rotation_degrees = 0
	var root: Node2D = monster.get_node("root")
	var s: Vector2 = root.scale
	s.x = abs(s.x)
	root.scale = s
	monster.velocity = Vector2.ZERO
	
func animation_finished(anim_name: String) -> void:
	pass
