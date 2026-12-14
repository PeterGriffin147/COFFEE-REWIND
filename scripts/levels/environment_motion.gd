extends Node

## 只由 GamePhase 的物理时钟驱动，不维护第二套阶段或计时器。
@export var decor: Node3D
@export var landmark: Node3D
@export var flat: Node3D
@export var slope: Node3D
## 坠落前停留秒数，剩余转换时间用于加速下落。
@export_range(0.0, 2.5, 0.05) var drop_delay := 0.5
## 整体竖直位移（米）。
@export_range(10.0, 100.0, 1.0) var drop_distance := 40.0
## 演出中段镜头到玩家的距离（米）。
@export_range(5.0, 24.0, 0.5) var shot_distance := 15.0
## 终点杯模型中心的世界坐标（米）。
@export var landmark_center := Vector3(-1.9, 8.25, 5.4)
## 自转速度范围（度/秒）。
@export var spin_degrees := Vector2(3, 12)
## 上下振幅范围（米）。
@export var bob_height := Vector2(0.15, 0.5)
## 上下往返周期范围（秒）。
@export var bob_period := Vector2(3, 7)

# 各模型中心相对去程的世界位移（米）。将杯、碟分开，避让正 Z 的逆坡支线及负 Z 的两条平地支线。
const OFFSETS := {
	"MorningTea/CupSaucer": Vector3(-4, 3, -2),
	"MorningTea/Cup": Vector3(-4.2, 6, -2.5),
	"MorningTea/UtensilSpoon": Vector3(-2, 2.6, 1),
	"ButterCroissant/CupSaucer": Vector3(-3, 2.5, 4),
	"ButterCroissant/Croissant": Vector3(-3.6, 5.6, 3.8),
	"BiscuitPair/Cookie": Vector3(-1, 2.1, 5.7),
	"BiscuitPair/CookieChocolate": Vector3(3.5, 2.8, 4.6),
	"HoneyAndSpoon/Honey": Vector3(5.9, 2.0, 0.6),
	"HoneyAndSpoon/UtensilSpoon": Vector3(0.5, 4.5, 4),
	"NorthCup/Cup": Vector3(3, 2.4, -3),
	"NorthCup/CookieChocolate": Vector3(2, 3.5, 1),
	"ChocolateBreak/ChocolateWrapper": Vector3(3.6, 2.1, -4.7),
	"GlazedRing/CupSaucer": Vector3(-1, 2.3, -3.2),
	"GlazedRing/DonutChocolate": Vector3(-1.65, 5.85, -4.5),
	"GlazedRing/UtensilSpoon": Vector3(2.8, 2.1, -3),
	"SandwichCookies/CookieChocolate": Vector3(-1.5, 2.2, -5.4),
	"SandwichCookies/Cookie": Vector3(3.5, 2.8, -4.5),
	"SidePlate/CupSaucer": Vector3(-4, 3.5, 1.5),
	"SidePlate/Cookie": Vector3(-1, 7.8, 4),
	"SidePlate/CookieChocolate": Vector3(-2.8, 3.4, 3.7),
	"MilkBreak/CartonSmall": Vector3(2.8, 2, -4.6),
	"MilkBreak/ChocolateWrapper": Vector3(4.8, 2.1, -1.4),
	"LooseCroissant/Croissant": Vector3(3, 2.2, -2),
	"SouthCup/CupSaucer": Vector3(-3.9, 2.3, 1.5),
	"SouthCup/Cup": Vector3(5.8, 3.4, 0.3),
	"SouthCup/UtensilSpoon": Vector3(0.7, 2.3, 3.2),
	"DarkChocolate/ChocolateWrapper": Vector3(-2, 6.7, -3),
	"DarkChocolate/Cookie": Vector3(3, 3.2, -1),
	"HoneyCroissant/Honey": Vector3(2.2, 2.4, 4.6),
	"HoneyCroissant/Croissant": Vector3(2.6, 2.9, 0.5),
	"LastSaucer/CupSaucer": Vector3(-1.5, 2.6, -4.1),
	"LastSaucer/Cup": Vector3(3.2, 6.2, -0.5),
	"SpoonOnF/UtensilSpoon": Vector3(-3.3, 4.6, 0.7),
	"SpoonOnF/Croissant": Vector3(3.5, 2.7, -3),
	"CrumbsOnG/Cookie": Vector3(-5.5, 2.2, 0),
	"CrumbsOnG/CookieChocolate": Vector3(-3, 2.4, -3),
	"ChocolateOnH/ChocolateWrapper": Vector3(2.5, 4.7, -2.5),
	"BottomService/CupSaucer": Vector3(3.4, 3.3, -1.5),
	"BottomService/Cup": Vector3(4.7, 6.6, 3.3),
	"BottomService/UtensilSpoon": Vector3(-3.5, 4.6, 2.3),
}

class Prop:
	var node: Node3D
	var start: Transform3D
	var center: Vector3
	var target: Vector3
	var axis: Vector3
	var speed: float
	var amplitude: float
	var frequency: float

	func pose(weight: float, seconds: float, bob := 0.0) -> void:
		var spin := Basis(axis, speed * seconds)
		var position := center.lerp(target, weight) + Vector3.UP * bob
		node.global_transform = Transform3D(spin * start.basis, position + spin * (start.origin - center))


var props: Array[Prop] = []
var _decks: Dictionary[Node3D, Vector3] = {}
var _pivot: ThirdPersonCamera
var _length: float
var _pitch: float
var _spin_time: float


func _add_prop(node: Node3D, offset: Vector3) -> void:
	var mesh := node.get_child(0) as MeshInstance3D
	var prop := Prop.new()
	prop.node = node
	prop.start = node.global_transform
	prop.center = mesh.to_global(mesh.get_aabb().get_center())
	prop.target = prop.center + offset
	# 从稳定的场景路径取不同运动参数，重开时不依赖全局随机数或实例顺序。
	var id := str(get_path_to(node)).hash()
	prop.axis = Vector3(cos(id % 97), 0.35 + (id % 13) * 0.1, sin(id % 97)).normalized()
	prop.speed = deg_to_rad(lerpf(spin_degrees.x, spin_degrees.y, (id % 101) / 100.0))
	prop.amplitude = lerpf(bob_height.x, bob_height.y, (id % 37) / 36.0)
	prop.frequency = TAU / lerpf(bob_period.x, bob_period.y, (id % 67) / 66.0)
	if node == landmark:
		prop.target = landmark_center
		prop.axis = Vector3.UP
		prop.speed = deg_to_rad(spin_degrees.x)
	props.append(prop)


func begin(player: Player) -> void:
	# 两个物理体下只有桌板和隐藏的路径标记。碰撞先停用，移动同一世界偏移量。
	for deck: StaticBody3D in [flat.get_node("Table"), slope.get_node("SlopeSurface")]:
		_decks[deck] = deck.global_position
		deck.get_node("CollisionShape3D").disabled = true
	for level in [flat, slope]:
		level.get_node("FallDetector").monitoring = false
	for path in OFFSETS:
		_add_prop(decor.get_node(path), OFFSETS[path])
	_add_prop(landmark, Vector3.ZERO)
	_pivot = player.camera_pivot
	_pivot.set_process_unhandled_input(false)
	_length = _pivot.spring_arm.spring_length
	_pitch = _pivot.spring_arm.rotation.x


func transition(elapsed: float, duration: float, weight: float) -> void:
	var t := clampf(elapsed / duration, 0.0, 1.0)
	var delay := minf(drop_delay, duration * 0.9)
	var fall := clampf((elapsed - delay) / (duration - delay), 0.0, 1.0)
	for deck in _decks:
		deck.global_position = _decks[deck] + Vector3.DOWN * drop_distance * fall * fall
	# 杯口起初接触出生咖啡，提前分开。旋转在转换末尾平滑接入待机角速度。
	_spin_time = duration * (t * t * 0.5 + weight)
	var rise := smoothstep(0.0, 0.75, t)
	for prop in props:
		prop.pose(smoothstep(0.0, 0.61, t) if prop.node == landmark else rise, _spin_time)
	# 只拉远和俯视，不改变水平朝向及操作方向。
	var wide := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.65, 1.0, t))
	_pivot.spring_arm.spring_length = lerpf(_length, shot_distance, wide)
	_pivot.spring_arm.rotation.x = lerpf(_pitch, deg_to_rad(-45), wide)
	if elapsed >= duration - 0.000001:
		_pivot.set_process_unhandled_input(true)


func drift(seconds: float) -> void:
	for prop in props:
		prop.pose(1.0, _spin_time + seconds, prop.amplitude * sin(seconds * prop.frequency))
