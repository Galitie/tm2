extends State
class_name BeingThrown

var monster: CharacterBody2D
var throw = false
var hit_ground = false
var random_direction
var tween: Tween


func Enter():
	random_direction = Vector2(randf_range(-1.0, 1.0),randf_range(-1.0, 1.0)).normalized()

	monster.velocity = Vector2.ZERO
	monster.animation_player.play("idle")

	monster.global_rotation = 0

	tween = get_tree().create_tween()
	tween.set_parallel(true)

	tween.tween_property(monster, "global_rotation", PI, .25)
	tween.tween_property(
		monster,
		"global_position",
		monster.tyler_position.throw_position.global_position,
		.25
	)

	await tween.finished
	await get_tree().create_timer(.5).timeout
	throw = true
	await get_tree().create_timer(1).timeout
	throw = false
	hit_ground = true


func Update(delta: float):
	if throw:
		monster.global_position += random_direction * 500 * delta
		monster.global_rotation += 10.0 * delta

	if hit_ground:
		monster.global_rotation = 0
		Controller.Vibrate(monster.player.controller_port, 1, 1, .50)
		hit_ground = false
		monster.velocity = Vector2.ZERO
		monster.take_damage(null, "", true, monster.attack_type.THROWN)


func Exit():
	throw = false
	hit_ground = false
	if tween and tween.is_running():
		tween.kill()
	monster.global_rotation = 0


func animation_finished(anim_name: String) -> void:
	pass
