# Archived dormant/dead code (removed Sprint 0, 27 Dec 2026)

Kept for reference only. The village/second-island assets are not in the repo,
so this code cannot run as-is. Do not paste back without the assets + licences.

## _grain (medieval texture, asset removed)

```gdscript
func _grain(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat = mi.get_surface_override_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_texture = load("res://textures/medieval.png")
				dup.uv1_triplanar = true
				dup.uv1_scale = Vector3(0.1, 0.1, 0.1)
				dup.albedo_color = dup.albedo_color * Color(0.92, 0.76, 0.58)
				dup.normal_enabled = true
				dup.normal_texture = load("res://textures/medieval.png")
				dup.normal_scale = 0.25
				dup.roughness = 0.92
				mi.set_surface_override_material(i, dup)
	for child in node.get_children():
		_grain(child)
```

## _tree (unused procedural tree)

```gdscript
func _tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)
	_cylinder(tree, 0.55, 4.4, Vector3(0, 2.2, 0), Color(0.42, 0.29, 0.18))
	var crown := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = randf_range(3.0, 4.4)
	cone.height = randf_range(8.0, 11.0)
	cone.radial_segments = 10
	cone.material = _mat(Color(0.16, 0.48, 0.27))
	crown.mesh = cone
	crown.position = Vector3(0, 4.4 + cone.height * 0.42, 0)
	tree.add_child(crown)
```

## Second island + wild dragon + village (dormant, assets not in repo)

```gdscript
const ISLE2 := Vector3(300, 0, -220)
const ISLE2_R := 58.0
var wild_dragon: Node3D
var wild_tamed := false
var wild_hp := 100.0
var player_hp := 100.0
var hp_label: Label
var wild_breath: GPUParticles3D
var wild_breath_t := 0.0
var wild_label: Label3D
var breath: GPUParticles3D
var breath_layers: Array = []
var breath_light: OmniLight3D
var breath_cone: MeshInstance3D
var feed_count := 0

func _build_second_island() -> void:
	var top := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = ISLE2_R
	cyl.bottom_radius = ISLE2_R * 0.82
	cyl.height = 5.0
	cyl.radial_segments = 40
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://textures/grass_color.jpg")
	gm.albedo_color = Color(0.5, 0.62, 0.62)
	gm.uv1_scale = Vector3(9, 9, 9)
	gm.roughness = 0.95
	cyl.material = gm
	top.mesh = cyl
	top.position = ISLE2 + Vector3(0, -2.5, 0)
	add_child(top)
	var ground := StaticBody3D.new()
	var gshape := CollisionShape3D.new()
	var gcyl := CylinderShape3D.new()
	gcyl.radius = ISLE2_R
	gcyl.height = 5.0
	gshape.shape = gcyl
	ground.add_child(gshape)
	ground.position = top.position
	add_child(ground)
	var rock := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = ISLE2_R * 0.82
	cone.bottom_radius = 0.5
	cone.height = ISLE2_R * 1.5
	cone.radial_segments = 20
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = load("res://textures/rock.png")
	rm.uv1_scale = Vector3(8, 5, 8)
	rm.roughness = 0.95
	cone.material = rm
	rock.mesh = cone
	rock.position = ISLE2 + Vector3(0, -5.0 - ISLE2_R * 0.75, 0)
	add_child(rock)
	for i in 26:
		var a := randf() * TAU
		var d := ISLE2_R * randf_range(0.45, 0.82)
		var pos := ISLE2 + Vector3(cos(a) * d, 0, sin(a) * d)
		if i % 2 == 0:
			var ts := randf_range(6.5, 8.5)
			_place_model("res://models/R_tall-green-pine-tree.glb", pos, randf() * TAU, ts, Vector3(1.6, 6, 1.6), ts * 0.95)
		else:
			var rs := randf_range(2.2, 3.8)
			_place_model("res://models/R_grey-rock.glb", pos, randf() * TAU, rs, Vector3(6, 5, 6), rs * 0.65)
	var scene: PackedScene = load("res://models/Dragon2.glb")
	wild_dragon = Node3D.new()
	wild_dragon.position = ISLE2 + Vector3(0, 0.2, 0)
	var model: Node3D = scene.instantiate()
	model.scale = Vector3.ONE * 1.9
	model.rotation.y = PI
	model.rotation.x = -0.32
	wild_dragon.add_child(model)
	add_child(wild_dragon)
	wild_label = Label3D.new()
	wild_label.position = Vector3(0, 11, 0)
	wild_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	wild_label.font_size = 96
	wild_label.modulate = Color(1, 0.45, 0.4)
	wild_label.outline_size = 12
	wild_label.text = "Wild Dragon  HP 100"
	wild_dragon.add_child(wild_label)
	wild_breath = GPUParticles3D.new()
	wild_breath.amount = 160
	wild_breath.lifetime = 0.9
	wild_breath.emitting = false
	wild_breath.position = Vector3(0, 4.2, -8.5)
	var wpm := ParticleProcessMaterial.new()
	wpm.direction = Vector3(0, 0.1, -1)
	wpm.spread = 7.0
	wpm.initial_velocity_min = 26.0
	wpm.initial_velocity_max = 36.0
	wpm.gravity = Vector3(0, 2, 0)
	wpm.scale_min = 0.7
	wpm.scale_max = 1.4
	wild_breath.process_material = wpm
	var wq := QuadMesh.new()
	wq.size = Vector2(3.4, 3.4)
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wm.particles_anim_h_frames = 8
	wm.particles_anim_v_frames = 8
	wm.albedo_texture = load("res://assets/flipbooks/fb_fire_plume_8x8.png")
	wm.albedo_color = Color(0.9, 0.6, 0.38, 0.38)
	wq.material = wm
	wild_breath.draw_pass_1 = wq
	wild_dragon.add_child(wild_breath)
	_play(_find_anim(model), "idle")


func _build_village() -> void:
	_place_model("res://models/R_medieval-timber-frame-house.glb", Vector3(-24, 0, -14), 0.4, 7.0, Vector3(10, 13, 10), 6.65)
	_place_model("res://models/R_german-half-timbered-house.glb", Vector3(24, 0, -26), -0.5, 8.0, Vector3(9, 15, 9), 7.6)
	_place_model("res://models/R_english-stone-cottage.glb", Vector3(-14, 0, 26), 2.6, 6.5, Vector3(12, 12, 10), 6.2)
	_place_model("res://models/R_tudor-style-house.glb", Vector3(30, 0, 16), 1.2, 7.5, Vector3(14, 14, 12), 7.1)
	_place_model("res://models/R_thatched-cottage.glb", Vector3(-34, 0, 10), 1.8, 6.2, Vector3(11, 12, 10), 5.9)
	_place_model("res://models/R_stone-round-tower.glb", Vector3(20, 0, -12), 0.3, 12.0, Vector3(13, 23, 13), 11.4)
	var plaza := _cylinder(self, 13, 0.25, Vector3(0, 0.12, 0), Color(0.8, 0.73, 0.54))
	var cm := StandardMaterial3D.new()
	cm.albedo_texture = load("res://textures/cobble.png")
	cm.uv1_triplanar = true
	cm.uv1_scale = Vector3(0.25, 0.25, 0.25)
	cm.roughness = 0.95
	(plaza.mesh as CylinderMesh).material = cm
	_place_model("res://models/R_medieval-stone-well.glb", Vector3(0, 0, 0), 0.0, 3.0, Vector3(5, 6, 5), 2.85)
	_place_model("res://models/R_cottage.glb", Vector3(-58, 0, -34), 0.9, 6.5, Vector3(11, 12, 9), 6.2)
	_place_model("res://models/R_tavern.glb", Vector3(56, 0, -40), -0.8, 7.2, Vector3(11, 14, 9), 6.85)
	_place_model("res://models/R_barn.glb", Vector3(-62, 0, 30), 1.9, 7.0, Vector3(13, 12, 13), 5.9)
	_place_model("res://models/R_farmhouse.glb", Vector3(60, 0, 38), 2.4, 7.0, Vector3(14, 10, 13), 4.6)
	_place_model("res://models/R_wooden-cabin.glb", Vector3(-30, 0, -62), 0.2, 6.2, Vector3(12, 10, 10), 4.9)
	_place_model("res://models/R_blacksmith.glb", Vector3(34, 0, 64), 3.0, 7.0, Vector3(12, 13, 7), 6.6)
	_place_model("res://models/R_wizard-tower.glb", Vector3(-70, 0, -8), 0.0, 10.0, Vector3(8, 19, 6), 9.5)
	_place_model("res://models/R_windmill.glb", Vector3(86, 0, -34), -0.6, 8.5, Vector3(10, 16, 8), 8.1)
	_place_model("res://models/R_lighthouse.glb", Vector3(96, 0, 74), 0.0, 11.0, Vector3(7, 20, 7), 10.4)
	_place_model("res://models/R_medieval-inn.glb", Vector3(-44, 0, 52), 0.7, 7.0, Vector3(13, 12, 13), 0.0)
	_place_model("res://models/V_Gatehouse.glb", Vector3(0, 0, 128), 0.0, 3.2, Vector3(13, 20, 11))
```

## _collect_particles (unused)

```gdscript
func _collect_particles(node: Node) -> void:
	if node is GPUParticles3D:
		node.emitting = false
		breath_layers.append(node)
		var tints := [Color(0.35, 1.0, 0.45), Color(0.35, 0.65, 1.0), Color(1, 1, 1)]
		for i in node.draw_passes:
			var m: Material = node.draw_pass_1.surface_get_material(0) if i == 0 else null
			if m is ShaderMaterial:
				var d: ShaderMaterial = m.duplicate()
				d.set_shader_parameter("tint_color", tints[dragon_type])
				node.draw_pass_1 = node.draw_pass_1.duplicate()
				node.draw_pass_1.surface_set_material(0, d)
	for child in node.get_children():
		_collect_particles(child)
```

## _saddle_part (unused)

```gdscript
func _saddle_part(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color, 0.8)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
```

## _tint (scale textures removed)

```gdscript
func _tint(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var names := ["grass", "water", "fire"]
		var tex: Texture2D = load("res://textures/scales_" + names[dragon_type] + ".png")
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.albedo_color = Color(1.15, 1.15, 1.15)
		m.uv1_scale = Vector3(6, 6, 6)
		m.roughness = 0.55
		m.metallic = 0.08
		m.normal_enabled = true
		m.normal_texture = tex
		m.normal_scale = 0.6
		node.material_override = m
	for child in node.get_children():
		_tint(child, color)
```

## _grey_rock (unused)

```gdscript
func _grey_rock(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si)
			if m is StandardMaterial3D:
				var dup := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = Color(0.85, 0.87, 0.88)  # light grey rock, BOTW cliffs
				mi.set_surface_override_material(si, dup)
	for c in node.get_children():
		_grey_rock(c)
```

## Old _unhandled_input (replaced Sprint 1)

```gdscript
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured:
		yaw -= event.relative.x * 0.0032
		pitch = clamp(pitch + event.relative.y * 0.003, -0.15, 1.1)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if dragon == null:
			var e := _nearest_egg()
			if not e.is_empty():
				_hatch(e)
		elif not riding and wild_dragon and not wild_tamed and knight.position.distance_to(wild_dragon.position) < 14.0:
			feed_count += 1
			if feed_count >= 3:
				wild_tamed = true
				toast.text = "🐉 Wild dragon tamed! It trusts you now."
			else:
				toast.text = "Fed the wild dragon (%d/3) — it is warming to you..." % feed_count
		elif not riding and knight.position.distance_to(dragon.position) < 11.0:
			riding = true
			landing = false
			_play(dragon_anim, "fly")
			knight_state = "Sit"
			_sit_pose()
			toast.text = "W forward · Space up · Shift down · E land/dismount"
		elif riding:
			if dragon.position.y > 0.6:
				landing = true
				toast.text = "Landing..."
			else:
				riding = false
				_play(dragon_anim, "idle")
				_reset_pose()
				knight_state = "Idle"
				_play(knight_anim, "Idle")
				knight.position = dragon.position + Vector3(cos(yaw), 0, -sin(yaw)) * 4.5 + Vector3(0, 1, 0)
				toast.text = "Dismounted — press E near your dragon to mount"
	if event.is_action_pressed("ui_cancel"):
		mouse_captured = not mouse_captured
		_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_captured else Input.MOUSE_MODE_VISIBLE
```

## Wild-dragon combat in _physics_process (dormant)

```gdscript
	if firing and wild_dragon and wild_hp > 0.0:
		var to_wild: Vector3 = wild_dragon.position + Vector3(0, 3, 0) - dragon.position
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		if to_wild.length() < 38.0 and fwd.dot(to_wild.normalized()) > 0.82:
			wild_hp = maxf(wild_hp - 22.0 * delta, 0.0)
			wild_label.text = "Wild Dragon  HP %d" % int(wild_hp)
			if wild_hp <= 0.0:
				wild_label.text = "Wild Dragon defeated!"
				toast.text = "🐉 Wild dragon defeated!"
				wild_dragon.rotation.z = 1.35
	if wild_dragon and wild_hp > 0.0 and dragon:
		var dist: float = wild_dragon.position.distance_to(dragon.position)
		wild_breath_t += delta
		var attacking: bool = dist < 48.0 and fmod(wild_breath_t, 4.0) < 1.6
		wild_breath.emitting = attacking
		if dist < 48.0 and dist > 2.0:
			wild_dragon.look_at(Vector3(dragon.position.x, wild_dragon.position.y, dragon.position.z), Vector3.UP)
			wild_dragon.rotate_y(PI)
		if attacking and dist < 40.0:
			player_hp = maxf(player_hp - 4.0 * delta, 0.0)
			hp_label.text = "❤ HP %d" % int(player_hp)
			if player_hp <= 0.0:
				player_hp = 100.0
				hp_label.text = "❤ HP 100"
				toast.text = "You were defeated — HP restored for testing"
```
