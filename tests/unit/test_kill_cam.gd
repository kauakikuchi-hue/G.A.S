extends GutTest
## Cada jeito de morrer toca até o fim, com e sem gore.


func test_every_death_runs_to_the_end() -> void:
	for style: int in AttackData.Death.values():
		for calm: bool in [false, true]:
			var cam: KillCam = KillCam.new()
			cam.style = style as AttackData.Death
			cam.calm = calm
			add_child(cam)
			watch_signals(cam)
			for i: int in KillCam.FRAMES:
				cam._physics_process(1.0 / 60.0)
			assert_signal_emitted(cam, "finished")
	await get_tree().process_frame


func test_blows_know_their_death() -> void:
	var crush: AttackData = load("res://data/attack_enemy_crush.tres")
	var pistol: AttackData = load("res://data/attack_pistol.tres")
	assert_eq(crush.death, AttackData.Death.FLAT)
	assert_eq(pistol.death, AttackData.Death.FRIEND)
