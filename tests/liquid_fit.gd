extends Node3D

const FLAT := preload("res://tests/flat_level_test.gd")
const RETURN := preload("res://scripts/levels/return_layout.gd")
var report := ["# 模型顶面与实际支撑", "", "单位为米。尺寸为平台局部 XZ 投影，边缘间距为世界水平面投影，不含缓冲。返程采用初始位置，原间距以缩小前的返程模型为准。平坦段对比历史几何。", ""]
var issues := 0
var rays := 0
var voids := 0
var removed := 0
var reduced := 0
var protected := 0


func check_mesh(pad: CoffeePuddle) -> void:
	var model := pad.model_instance
	assert(pad.visual_root.find_children("*","MeshInstance3D",true,false) == [model])
	assert(pad.visual_root.find_children("*","MultiMeshInstance3D",true,false).is_empty())
	var vertices: PackedVector3Array = model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ring := pad.get_outline()
	var hits := 0
	for v in vertices:
		if v.y < model.mesh.get_aabb().end.y - 0.00001:
			continue
		var local := model.transform * v
		var err := INF
		for point in ring:
			err = minf(err,point.distance_to(Vector2(local.x,local.z)))
		if err > 0.0001:
			issues += 1
			if issues < 5:
				print("rim delta ",pad.name,err)
		hits += 1
	assert(hits == ring.size() and hits == 128)
	assert(model.basis.determinant() > 0)
	assert(not pad._outline_is_convex)


static func projected(pad: CoffeePuddle, previous: bool) -> PackedVector2Array:
	var ring := pad._build_outline() if previous else pad.get_outline()
	if previous and (pad.support or pad.name == &"H_EndFixed"):
		ring = pad.visuals.outline(pad.model_instance.mesh,pad.visuals.pose(pad.name,pad.model_instance.mesh,pad.size))
	var points := PackedVector2Array()
	for p in ring:
		var q := pad.to_global(Vector3(p.x,0,p.y))
		points.append(Vector2(q.x,q.z))
	return points


static func gap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for p in a:
		if Geometry2D.is_point_in_polygon(p,b):
			return 0.0
		for i in b.size():
			best = minf(best,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,b[i-1],b[i])))
	return sqrt(best)


func route(pads: Array, title: String) -> void:
	report.append_array(["", "## "+title,"","| 起点 → 目标 | 原间距 | 新间距 |","|---|---:|---:|"])
	for i in range(1,pads.size()):
		var line := "| %s → %s |" % [pads[i-1].name,pads[i].name]
		for old in [true,false]:
			var a := projected(pads[i-1],old)
			var b := projected(pads[i],old)
			line += " %.2f |" % minf(gap(a,b),gap(b,a))
		report.append(line)


func probe(pad: CoffeePuddle) -> void:
	var space := get_world_3d().direct_space_state
	var ring := pad.get_outline()
	var hull := Geometry2D.convex_hull(ring)
	for i in range(0,ring.size(),4):
		var mid := (ring[i]+ring[i-1])*0.5
		var tangent := (ring[i]-ring[i-1]).normalized()
		for d in [0.0,0.19,0.21,0.31]:
			var q: Vector2 = mid + Vector2(tangent.y,-tangent.x)*d
			var p := pad.to_global(Vector3(q.x,0,q.y))
			var distance := pad.distance_to_edge_global(p)
			var expected := distance <= 0.20
			if absf(distance-0.20)<0.003:
				continue
			var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.06,p-Vector3.UP*0.06,8)
			var actual: bool = space.intersect_ray(query).get("collider") == pad.support
			rays += 1
			if not expected and Geometry2D.is_point_in_polygon(q,hull):
				voids += 1
			if actual != expected:
				issues += 1
				if issues < 10:
					print("FAIL ",pad.name, q, distance, " ray=",actual)


func area(ring: PackedVector2Array) -> float:
	var total := 0.0
	for i in ring.size():
		total += ring[i-1].cross(ring[i])
	return absf(total)*0.5


func verify_shape(pad: CoffeePuddle) -> void:
	var mesh := pad.model_instance.mesh
	var base := pad.visuals.pose(pad.name,mesh,pad.size)
	var before := pad.visuals.outline(mesh,base)
	var ratio := Vector2.ONE
	if pad.support and pad.support.route_index == 0:
		ratio = Vector2.ONE * pad.support.branch_scale if pad.support.branch_scale > 0 else pad.visuals.return_xz
		reduced += 1
	else:
		protected += 1
	var ring := pad.get_outline()
	assert(absf(area(ring)/area(before)-ratio.x*ratio.y)<0.00001)
	var box := pad.model_instance.global_transform * mesh.get_aabb()
	var top := pad.global_position.y + (0.0 if pad.support else pad.thickness)
	var depth := pad.visuals.drop_depth if pad.support else pad.thickness
	assert(absf(box.end.y-top)<0.0001)
	assert(absf(box.size.y-depth*pad.visuals.return_depth_multiplier)<0.0001)
	for i in ring.size():
		assert(ring[i].distance_to(before[i]*ratio)<0.00001)
		if ratio == Vector2.ONE:
			continue
		var p := pad.to_global(Vector3(before[i].x,0,before[i].y))
		if pad.distance_to_edge_global(p) <= 0.205:
			continue
		var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.06,p-Vector3.UP*0.06,8)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		removed += 1
		if hit.get("collider") == pad.support:
			issues += 1


func _ready() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	add_child(world)
	var phase := world.get_node("GamePhase")
	var pads := get_tree().get_nodes_in_group("coffee_surface")
	var rows := {}
	var path := []
	for pad: CoffeePuddle in pads:
		check_mesh(pad)
		rows[pad] = "| %s | %.2f × %.2f | %.2f × %.2f |" % [pad.name,pad.size.x,pad.size.y,pad._bounds.size.x,pad._bounds.size.y]
	for id in FLAT.ROUTE:
		path.append(world.get_node("FlatLevel/"+id))
	route(path,"平坦")
	for i in 3:
		var start: String = ["A2","B3","D1_Foam3"][i]
		var finish: String = ["B1","B4","D4_Checkpoint"][i]
		path = [world.get_node("FlatLevel/"+start)]
		for j in [3,3,4][i]:
			path.append(world.get_node("OutboundBranches/Side%d_%d" % [i+1,j+1]))
		path.append(world.get_node("FlatLevel/"+finish))
		route(path,"Outbound %d" % (i+1))
	phase.player.position = phase.checkpoint.position
	for i in 205:
		await get_tree().physics_frame
	assert(phase.stage_name() == "RETURN")

	for pad: CoffeePuddle in pads:
		check_mesh(pad)
		verify_shape(pad)
	print("mesh issues=",issues," removed edge probes=",removed)
	for pad: CoffeePuddle in pads:
		if pad.support:
			probe(pad)
	# Compare projected outlines of every added pad, including both edge buffers.
	var nearest := INF
	for pad in phase.branches.destinations:
		var a := projected(pad,false)
		for other in pads:
			if other == pad:
				continue
			var z: float = other.support.home.z if other.support else other.global_position.z
			var dz: float = absf(pad.global_position.z-z)
			if not phase.branches.destinations.has(other):
				var motion: float = absf(other.support.amplitude.z) if other.support else 0.0
				assert(dz-motion >= 24.6)
				continue
			if pad.global_position.distance_to(other.global_position) > 10.0:
				continue
			var b := projected(other,false)
			var distance := minf(gap(a,b),gap(b,a))
			nearest = minf(nearest,distance)
	assert(nearest > 0.4 and nearest < INF)
	print("PASS detached pads gap ",nearest)
	report.append("Min. spacing of lifted outbound pads before buffers: %.3f m" % nearest)
	path = [phase.trigger]
	for row in RETURN.ROUTE:
		var body: Node3D = phase.platforms.get_node(NodePath(row[0]))
		body.global_position = body.home
		path.append(body.coffee)
	route(path,"返程")
	for branch in RETURN.BRANCHES:
		path = [phase.platforms.get_node(str(branch.entry)).coffee]
		for row in branch.pads:
			var body: Node3D = phase.platforms.get_node(str(row[0]))
			body.global_position = body.home
			path.append(body.coffee)
		path.append(phase.platforms.get_node(str(branch.merge)).coffee)
		route(path,str(branch.id))
	report.append_array(["","## 全部平台","","| ID | 原去程标称尺寸 | 去程顶面 | 返程顶面 |","|---|---:|---:|---:|"])
	for pad in pads:
		report.append(rows[pad]+" %.2f × %.2f |" % [pad._bounds.size.x,pad._bounds.size.y])
	var sample: CoffeePuddle = phase.platforms.get_node("A2").coffee
	var player: Player = phase.player
	# 从底部进入液滴以及在侧壁高度穿越，均不能触发合法接地。
	var side := sample.get_outline()[0]
	for offset in [Vector3.ZERO,Vector3(side.x,0,side.y)]:
		player.global_position = sample.global_position + offset + Vector3.UP*0.17
		player.velocity = Vector3.ZERO
		for i in 3:
			await get_tree().physics_frame
			assert(not player.is_on_floor() and not player.is_on_coffee())
	assert(reduced == 52 and protected == 6)
	report.append_array(["","面积缩小 %d 块，保留 %d 块。另检查原轮廓中位于新缓冲外的 %d 个位置。" % [reduced,protected,removed]])
	print("PASS side and underside, reduced=",reduced," protected=",protected)
	var summary := "单模型 %d × 2 阶段，支撑射线 %d，其中凸包内应留空 %d，差异 %d" % [pads.size(),rays,voids,issues]
	print(summary)
	report.append_array(["",summary])
	var file := FileAccess.open("res://docs/outbound_fit.md",FileAccess.WRITE)
	file.store_line("\n".join(report))
	get_tree().quit(int(issues != 0 or voids == 0 or rays == 0))
