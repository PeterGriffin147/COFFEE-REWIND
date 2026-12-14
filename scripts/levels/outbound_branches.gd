extends Node3D

const NORMAL := preload("res://scenes/coffee/coffee_puddle.tscn")
const FOAM := preload("res://scenes/coffee/coffee_foam.tscn")
const BEAN := preload("res://scenes/coffee/golden_bean.tscn")
## Easy, medium and hard horizontal multipliers relative to local coffee sizes.
@export var scales := Vector3(0.75, 0.65, 0.55)
# Flat rows: X, Z, optional foam lifetime. Slope rows: along-slope origin,
# Z, lifetime (zero for coffee), speed, seconds from cycle start to spawn.
const ROUTES := [
	[&"out_bend", 0, Vector2(2.8,2.4), [
		[13.6,-2.3],[17.5,-1.4],[20.5,-4.0]]],
	[&"out_reach", 1, Vector2(2.8,2.4), [
		[25.0,5.2],[25.1,10.1],[29.0,11.8]]],
	[&"out_foam", 1, Vector2(2.6,2.4), [
		[53.0,0.6],[56.3,-1.8,3.5],[58.8,-3.25],[62.4,-4.1]]],
	[&"out_current", 1, Vector2(2.25,2.35), [
		[12.8,-0.85,0,1.45,9.6],[15.9,2.05,0,1.75,11.6],
		[19.1,4.8,0,1.55,1.6],[22.45,2.95,0,1.25,3.6]]],
	[&"out_drop", 2, Vector2(2.15,2.2), [
		[32.6,-2.85,0,2.1,3.65],[35.13,-5.45,3,2.35,5.2],
		[38.56,-8.0,0,2.05,6.7],[41.28,-5.5,2,2.5,8.2],
		[44.55,-3.05,0,2.2,9.7]]],
]
var beans := {}
var destinations := {}


func _ready() -> void:
	for i in ROUTES.size():
		var route: Array = ROUTES[i]
		for j in route[3].size():
			var row: Array = route[3][j]
			var foam: bool = row.size() > 2 and row[2] > 0
			var pad: CoffeePuddle = (FOAM if foam else NORMAL).instantiate()
			pad.name = "Side%d_%d" % [i+1,j+1]
			pad.surface_name = pad.name
			pad.size = route[2] * scales[route[1]]
			if foam:
				pad.dissolve_duration = row[2]
			if i < 3:
				pad.position = Vector3(row[0],0,row[1])
			else:
				_add_flow(pad,row,i == 4)
			# Isolated perimeter above the level, beyond all playable return jumps.
			var lane := 50 if i % 2 == 0 else -53
			var stagger: int = (3 if lane > 0 else -3) * (j % 2)
			destinations[pad] = Vector3(pad.position.x, 15.0 + j % 3, lane + stagger)
			if j == route[3].size()-1:
				var bean := BEAN.instantiate()
				bean.bean_id = route[0]
				pad.add_child(bean)
				beans[pad] = bean
			add_child(pad)
			if beans.has(pad):
				beans[pad].activate()


func _add_flow(pad: CoffeePuddle, row: Array, steep: bool) -> void:
	var direction := Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(-10))
	var origin := Vector3(80,0.008,row[1]) + direction * 12
	direction = Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(-20))
	if steep:
		origin += direction * 18
		direction = Vector3.RIGHT.rotated(Vector3.BACK,deg_to_rad(-30))
	pad.rotation.z = deg_to_rad(-30 if steep else -20)
	# Keep the intended intercept, show the target before the jump.
	var preview := 0.5 if steep else 0.32
	var start: float = row[0] - row[3] * preview
	pad.position = origin + direction * (start - (30 if steep else 12))
	var mover := CoffeeMover.new()
	mover.name = "CoffeeMover"
	mover.start_position = pad.position
	mover.speed = row[3]
	var period := 3.0 if steep else 4.0
	var travel := minf((49.3 if steep else 29.3) - start,mover.speed*(period-0.45))
	mover.end_position = pad.position + direction * travel
	mover.respawn_delay = period - travel / mover.speed
	var spawn := fposmod(row[4] - preview,period)
	if spawn <= mover.respawn_delay:
		mover.initial_delay = spawn
	else:
		mover.initial_progress = (period-spawn)*mover.speed/travel
	pad.add_child(mover)
