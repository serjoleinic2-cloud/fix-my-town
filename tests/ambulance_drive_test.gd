extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var drive := preload("res://scripts/ambulance_drive.gd").new()
	root.add_child(drive)
	drive.setup("ambulance", "ru")
	await process_frame
	check(drive.active.size() == 2, "Two infected houses at the start")
	check(drive.houses.size() == 64, "64 houses in the town")
	# throttle forward for a second: car moves
	var start: Vector2 = drive.car_pos
	drive.joy = Vector2(0, -1)
	for i in range(30):
		drive._process(1.0 / 30.0)
	check(drive.car_pos.distance_to(start) > 4.0, "Car drives forward with joystick up")
	check(drive.speed > 5.0, "Car accelerates")
	drive.joy = Vector2(0, 1)
	for i in range(10):
		drive._process(1.0 / 30.0)
	check(drive.pitch > 0.0, "Body pitches nose down while braking")
	drive.joy = Vector2(0.9, -0.6)
	for i in range(20):
		drive._process(1.0 / 30.0)
	check(absf(drive.roll) > 0.002, "Body rolls in a turn")
	# tow-rope control: pulling the stick east turns the nose east, pulling south reverses
	drive.car_pos = Vector2(0.0, 30.0)
	drive.heading = PI
	drive.speed = 0.0
	drive.joy = Vector2(1.0, 0.0)
	for i in range(120):
		drive._process(1.0 / 30.0)
	check(drive.car_pos.x > 6.0 and absf(wrapf(drive.heading - PI / 2.0, -PI, PI)) < 0.5, "Stick east steers the car east (x=%s h=%s)" % [drive.car_pos.x, drive.heading])
	drive.car_pos = Vector2(0.0, 30.0)
	drive.heading = PI
	drive.speed = 0.0
	drive.joy = Vector2(0.0, 1.0)
	for i in range(60):
		drive._process(1.0 / 30.0)
	check(drive.car_pos.y > 30.5 or drive.speed < 0.0, "Stick south from standstill reverses")
	# teleport to an infected house stop point and stand still for 5 seconds
	drive.joy = Vector2.ZERO
	drive.speed = 0.0
	var target: Dictionary = drive.active[0]
	drive.car_pos = Vector2(target.stop.x, target.stop.z)
	var before: int = drive.score
	for i in range(int(5.4 * 30.0)):
		drive._process(1.0 / 30.0)
		drive.speed = 0.0
	check(drive.score == before + 1, "Standing still for 5 s cures the house")
	check(not bool(target.infected), "House is no longer infected")
	# moving inside the zone must not cure
	var other: Dictionary = drive.active[0]
	drive.car_pos = Vector2(other.stop.x, other.stop.z)
	before = drive.score
	for i in range(int(6.0 * 30.0)):
		drive.joy = Vector2(0, -0.5)
		drive.car_pos = Vector2(other.stop.x, other.stop.z)
		drive._process(1.0 / 30.0)
	check(drive.score == before, "Driving through the zone does not cure")
	var result := {"done": false}
	drive.finished.connect(func(_k: String, _s: bool) -> void: result.done = true)
	drive.score = drive.GOAL
	drive._process(0.02)
	check(result.done, "Finishes when the goal is reached")
	print("AMBULANCE DRIVE: ", "PASS" if failures == 0 else "FAIL")
	quit(failures)
