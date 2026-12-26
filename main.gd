extends Node3D
## RIFTWINGS — main scene bootstrap (PC + Mac first, Godot 4.8).
## Builds the Shattered Cliffs arena, egg podiums and sky in code.
## Sprint 3 systems live at the end of this file; Sprint 2 split is still pending;
## see docs/RIFTWINGS_FIX_PLAN.md.

const ISLAND_RADIUS := 150.0
const GRASS_BASE := Color(0.38, 0.76, 0.22)  # terrain = grass base: no seam
const GRASS_TIP := Color(0.64, 0.92, 0.34)

var knight: CharacterBody3D
var camera_rig: Node3D
var camera: Camera3D
var yaw := 0.0
var pitch := 0.35
var velocity_y := 0.0
var mouse_captured := false
var eggs: Array = []
var colliders: Array = []
var sun_light: DirectionalLight3D
var landing := false
var roll_t := -1.0
var egg_names := ["Verdant Wyrm", "Tide Serpent", "Ember Drake"]
var dragon: Node3D
var dragon_type := -1
var riding := false
var prompt: Label
var toast: Label
var knight_anim: AnimationPlayer
var knight_skel: Skeleton3D
var dragon_anim: AnimationPlayer
var dragon_skel: Skeleton3D
var seat_bone := -1
var saddle: Node3D
var knight_state := ""
var grass_mat: ShaderMaterial
var animals: Array = []
var animal_t := 0.0
var dragon_level := 1
var dragon_xp := 0
var xp_label: Label
var xp_bar: ProgressBar
var level_flash_t := 0.0
var breath_layers: Array = []
var breath_light: OmniLight3D
var hp_label: Label
var heat_bar: ProgressBar
var fps_label: Label
var pause_label: Label
var paused := false
var show_fps := false
var breath_heat := 0.0  # 0..1, overheats at 1.0
var breath_overheated := false
var boundary_warned := false
var quality := 1  # 0 Low, 1 Medium, 2 High (saved in user://settings.cfg)
var env_res: Environment
const OBJECTIVES := [
	"Repair the Sky Anchor (follow the marker, hold E)",
	"Hatch your dragon from an egg (E)",
	"Mount Veyra and take off (E, then Space)",
	"Destroy the 3 Covenant turrets with breath (hold LMB)",
	"Land and disable the restraint machine (hold E)",
	"Mount Veyra and fly through the escape ring",
]
var started := false
var objective_index := 0
var objective_label: Label
var objective_marker: MeshInstance3D
var player_hp := 100.0
var dragon_hp := 100.0
var checkpoint := Vector3(0, 1.2, 24)
var companion_mode := "stay"  # follow / stay / call (keys 1/2/3)
var call_target := Vector3.ZERO
var anchor_pos := Vector3(18, 0, 18)
var anchor_repaired := false
var anchor_progress := 0.0
var anchor_crystal_mat: StandardMaterial3D
var anchor_light: OmniLight3D
var anchor_beam: MeshInstance3D
var machine_pos := Vector3(-55, 0, -40)
var machine_disabled := false
var machine_progress := 0.0
var machine_crystal_mat: StandardMaterial3D
var ring_pos := Vector3(0, 38, -125)
var ring_node: MeshInstance3D
var turrets: Array = []
var projectiles: Array = []
var title_overlay: Control
var pause_buttons: VBoxContainer
var continue_button: Button

func _ready() -> void:
	seed(20261227)  # same island layout every run; bugs stay reproducible
	process_mode = Node.PROCESS_MODE_ALWAYS  # so Esc/F2/F3 work while paused
	_load_settings()
	_build_sky()
	_build_distant_mountains()
	_build_grass_blades()
	_build_grass_clumps()
	_build_clouds()
	_build_island()
	_build_eggs()
	_build_knight()
	_build_animals()
	_build_slice()
	_build_ui()
	_build_title()
	_update_objective_hud()
	_update_hp_hud()
	_place_camera(knight.position + Vector3(0, 3.4, 0), Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 14.0 + Vector3(0, 2, 0))
	# Wait on the title screen until New Game / Continue
	paused = true
	get_tree().paused = true
	mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _quality_name() -> String:
	return ["Low", "Medium", "High"][quality]

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		quality = clampi(int(cfg.get_value("video", "quality", 1)), 0, 2)
		show_fps = bool(cfg.get_value("video", "show_fps", false))

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.save("user://settings.cfg")

func _apply_quality_live() -> void:
	# Environment/shadow changes apply immediately; grass density needs a restart.
	if sun_light:
		sun_light.directional_shadow_max_distance = [140.0, 220.0, 300.0][quality]
	if env_res:
		env_res.volumetric_fog_enabled = quality >= 1
		env_res.ssao_enabled = quality >= 1
		env_res.ssil_enabled = quality >= 2
		env_res.glow_enabled = quality >= 1

func _cycle_quality() -> void:
	quality = (quality + 1) % 3
	_save_settings()
	_apply_quality_live()
	if toast:
		toast.text = "Quality: %s (grass density applies on restart)" % _quality_name()

func _mat(color: Color, roughness := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	_add_collision(mi, size)
	return mi

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	_add_collision(mi, Vector3(radius * 2, height, radius * 2))
	return mi

func _add_collision(mi: MeshInstance3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	mi.add_child(body)

func _build_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -42, 0)  # bright daylight, BOTW reference
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.97, 0.9)  # white-warm daylight
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [140.0, 220.0, 300.0][quality]
	sun.shadow_bias = 0.03
	sun.shadow_blur = 1.4
	sun.shadow_opacity = 0.65
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 1.2
	add_child(sun)
	sun_light = sun
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.72, 0.95)  # pale blue, BOTW
	sky_mat.sky_horizon_color = Color(0.88, 0.95, 1.0)  # near-white horizon
	sky_mat.ground_bottom_color = Color(0.75, 0.85, 0.92)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.08
	sky_mat.ground_horizon_color = Color(0.88, 0.95, 1.0)
	sky.sky_material = sky_mat
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.fog_enabled = true
	e.fog_light_color = Color(0.82, 0.9, 0.98)  # pale blue-white, slight far haze
	e.fog_density = 0.0007
	e.fog_sky_affect = 0.55
	e.fog_sun_scatter = 0.15
	e.volumetric_fog_enabled = quality >= 1
	e.volumetric_fog_density = 0.002
	e.volumetric_fog_albedo = Color(0.85, 0.92, 1.0)
	e.volumetric_fog_length = 420.0
	e.volumetric_fog_sky_affect = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05  # very bright, BOTW
	e.ambient_light_energy = 0.75
	e.ambient_light_sky_contribution = 0.65
	e.glow_enabled = quality >= 1
	e.glow_strength = 0.7
	e.glow_bloom = 0.08
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.glow_intensity = 0.9
	e.glow_hdr_threshold = 0.85
	e.ssao_enabled = quality >= 1
	e.ssao_radius = 3.0
	e.ssao_intensity = 1.1
	e.ssao_power = 1.25
	e.ssao_light_affect = 0.55
	e.ssil_enabled = quality >= 2
	e.ssil_radius = 8.0
	e.ssil_intensity = 0.55
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = 1.0
	e.adjustment_saturation = 1.05  # vivid lime
	env.environment = e
	env_res = e
	add_child(env)

func _place_model(path: String, pos: Vector3, rot_y: float, sc: float, collide := Vector3.ZERO, lift := 0.0) -> Node3D:
	var scene: PackedScene = load(path)
	if scene == null:
		return null
	var m := scene.instantiate()
	var fr := maxf(collide.x, collide.z) * 0.4
	var base_h := _terrain_h(pos.x, pos.z)
	for o in [Vector2(fr, 0), Vector2(-fr, 0), Vector2(0, fr), Vector2(0, -fr)]:
		base_h = minf(base_h, _terrain_h(pos.x + o.x, pos.z + o.y))
	m.position = pos + Vector3(0, lift + base_h - 0.3, 0)
	m.rotation.y = rot_y
	m.scale = Vector3.ONE * sc
	add_child(m)
	_enable_shadows(m)
	if collide != Vector3.ZERO:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = collide
		shape.shape = box
		body.add_child(shape)
		body.position = pos + Vector3(0, collide.y * 0.5, 0)
		body.rotation.y = rot_y
		add_child(body)
		colliders.append({"pos": pos, "r": maxf(collide.x, collide.z) * 0.5, "h": collide.y})
	return m


func _enable_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_enable_shadows(c)

func _build_clouds() -> void:
	var scene: PackedScene = load("res://models/R_cumulus-cloud.glb")
	for i in 18:
		var a := randf() * TAU
		var d := randf_range(320.0, 680.0)
		var c: Node3D = scene.instantiate()
		c.position = Vector3(cos(a) * d, randf_range(85.0, 150.0), sin(a) * d)
		c.rotation.y = randf() * TAU
		var sc := randf_range(18.0, 42.0)
		c.scale = Vector3(sc * 1.6, sc * 0.28, sc)
		add_child(c)


func _terrain_h(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	if d > ISLAND_RADIUS:
		return -60.0
	var edge := clampf((ISLAND_RADIUS - d) / 28.0, 0.0, 1.0)
	var mount := 6.0 * exp(-(Vector2(x + 88.0, z + 88.0).length_squared()) / 2600.0)
	var mount2 := 4.0 * exp(-(Vector2(x - 95.0, z + 70.0).length_squared()) / 1800.0)
	var hills := 2.3 * sin(x * 0.021 + 1.3) * cos(z * 0.018 - 0.6) + 1.5 * sin(x * 0.034 - z * 0.027 + 2.0) + 0.6 * sin(x * 0.07 + z * 0.055)
	var village_flat := clampf((Vector2(x, z).length() - 18.0) / 30.0, 0.0, 1.0)
	return ((mount + mount2) * village_flat + hills * village_flat) * edge

func _build_terrain() -> void:
	var n := 90
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for iz in n + 1:
		for ix in n + 1:
			var x := -ISLAND_RADIUS + 2.0 * ISLAND_RADIUS * float(ix) / n
			var z := -ISLAND_RADIUS + 2.0 * ISLAND_RADIUS * float(iz) / n
			var h := _terrain_h(x, z)
			verts.append(Vector3(x, h, z))
			var e := 2.0
			var dx := _terrain_h(x + e, z) - _terrain_h(x - e, z)
			var dz := _terrain_h(x, z + e) - _terrain_h(x, z - e)
			norms.append(Vector3(-dx, 2.0 * e, -dz).normalized())
			uvs.append(Vector2((x + ISLAND_RADIUS) / (2.0 * ISLAND_RADIUS), (z + ISLAND_RADIUS) / (2.0 * ISLAND_RADIUS)))
			var slope := clampf((absf(dx) + absf(dz)) / 14.0, 0.0, 1.0)
			var patch := 0.5 + 0.5 * sin(x * 0.055 + sin(z * 0.04) * 2.2) * cos(z * 0.048 - sin(x * 0.03) * 1.8)
			var c := GRASS_BASE.lerp(Color(0.5, 0.84, 0.27), patch * 0.55)  # same palette as grass base
			c = c.lerp(Color(0.42, 0.41, 0.38), slope * 0.8)
			var dip := clampf(0.97 + h * 0.012, 0.94, 1.03)  # gentle dip shading only
			c = Color(c.r * dip, c.g * dip, c.b * dip)
			if h > 26.0:
				c = c.lerp(Color(1.05, 1.08, 1.12), clampf((h - 26.0) / 12.0, 0.0, 0.85))
			cols.append(c)
	for iz in n:
		for ix in n:
			var cx := -ISLAND_RADIUS + 2.0 * ISLAND_RADIUS * (float(ix) + 0.5) / n
			var cz := -ISLAND_RADIUS + 2.0 * ISLAND_RADIUS * (float(iz) + 0.5) / n
			if Vector2(cx, cz).length() > ISLAND_RADIUS:
				continue
			var a := iz * (n + 1) + ix
			idx.append_array([a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# photo grass texture blended subtly over vertex colour: detail without dots/darkening
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
varying vec3 vcol;
void vertex() { vcol = COLOR.rgb; }
void fragment() {
	float d1 = texture(detail, UV * 22.0).g;
	float d2 = texture(detail, UV * 5.0 + 0.37).g;
	float det = mix(d2, d1, 0.55);
	float fade = exp(-length(VERTEX) * 0.018);
	float lum = mix(1.0, clamp(det * 2.1, 0.8, 1.2), 0.16 * fade + 0.05);
	vec3 far_col = mix(vcol, vec3(0.65, 0.95, 0.35), smoothstep(35.0, 135.0, length(VERTEX)) * 0.6);
	ALBEDO = far_col * lum;  // distant ground reads as grass field
	ROUGHNESS = 0.96;
	SPECULAR = 0.08;
}
"""
	var gm := ShaderMaterial.new()
	gm.shader = sh
	gm.set_shader_parameter("detail", load("res://textures/grass2_color.jpg"))
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_island() -> void:
	_build_terrain()
	var top := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = ISLAND_RADIUS
	cyl.bottom_radius = ISLAND_RADIUS * 0.82
	cyl.height = 5.0
	cyl.radial_segments = 48
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://textures/grass_color.jpg")
	gm.albedo_color = Color(0.62, 0.7, 0.58)
	gm.uv1_scale = Vector3(13, 13, 13)
	gm.roughness = 0.95
	cyl.material = gm
	top.mesh = cyl
	top.position = Vector3(0, -2.5, 0)
	top.visible = false
	add_child(top)
	var ground := StaticBody3D.new()
	var gshape := CollisionShape3D.new()
	var gcyl := CylinderShape3D.new()
	gcyl.radius = ISLAND_RADIUS
	gcyl.height = 5.0
	gshape.shape = gcyl
	ground.add_child(gshape)
	ground.position = top.position
	add_child(ground)
	var rock := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = ISLAND_RADIUS * 0.82
	cone.bottom_radius = 0.5
	cone.height = ISLAND_RADIUS * 1.5
	cone.radial_segments = 24
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = load("res://textures/rock.png")
	rm.uv1_scale = Vector3(10, 6, 10)
	rm.roughness = 0.95
	cone.material = rm
	rock.mesh = cone
	rock.position = Vector3(0, -5.0 - ISLAND_RADIUS * 0.75, 0)
	add_child(rock)
	# open field: no border ring, no buildings
	var keep_clear := [Vector3(0, 0, 0)]
	var placed_trees: Array[Vector3] = []
	for i in 18:
		var pos := Vector3.ZERO
		var found := false
		for attempt in 80:
			var a := randf() * TAU
			var d := ISLAND_RADIUS * randf_range(0.55, 0.92)
			pos = Vector3(cos(a) * d, 0, sin(a) * d)
			var ok := true
			for b in keep_clear:
				if pos.distance_to(b) < 40.0:
					ok = false
					break
			for t in placed_trees:
				if pos.distance_to(t) < 38.0:
					ok = false
					break
			if ok:
				found = true
				break
		if not found:
			continue
		placed_trees.append(pos)
		match i % 3:
			0:
				var ts2 := randf_range(9.0, 12.0)
				_place_model("res://models/R_oak-tree.glb", pos, randf() * TAU, ts2, Vector3(1.6, 6, 1.6), ts2 * 0.72)
			1:
				var ts := randf_range(7.0, 9.5)
				_place_model("res://models/R_tall-green-pine-tree.glb", pos, randf() * TAU, ts, Vector3(1.6, 6, 1.6), ts * 0.95)
			_:
				var ts3 := randf_range(8.0, 10.5)
				_place_model("res://models/R_oak-tree.glb", pos, randf() * TAU, ts3, Vector3(1.6, 6, 1.6), ts3 * 0.72)
	# spaced single boulders - never overlapping each other, buildings or trees
	var placed_rocks: Array[Vector3] = []
	for i in 12:
		var rp := Vector3.ZERO
		var rfound := false
		for attempt in 90:
			var ra := randf() * TAU
			var rd := randf_range(45.0, 130.0)
			rp = Vector3(cos(ra) * rd, 0, sin(ra) * rd)
			var rok := true
			for b in keep_clear:
				if rp.distance_to(b) < 32.0:
					rok = false
					break
			for t in placed_trees:
				if rp.distance_to(t) < 16.0:
					rok = false
					break
			for o in placed_rocks:
				if rp.distance_to(o) < 36.0:
					rok = false
					break
			if rok:
				rfound = true
				break
		if not rfound:
			continue
		placed_rocks.append(rp)
		var rsc := randf_range(2.4, 4.6)
		_place_model("res://models/R_grey-rock.glb", rp, randf() * TAU, rsc, Vector3(6, 5, 6), rsc * 0.62)
	# scattered dark-green bushes/shrubs like the reference plain
	var placed_bushes: Array[Vector3] = []
	for i in 90:
		var bp := Vector3.ZERO
		var bfound := false
		for attempt in 60:
			var ba2 := randf() * TAU
			var bd := 20.0 + pow(randf(), 0.8) * 118.0
			bp = Vector3(cos(ba2) * bd, 0, sin(ba2) * bd)
			var bok := true
			for o in placed_bushes:
				if bp.distance_to(o) < 8.0:
					bok = false
					break
			if bok:
				bfound = true
				break
		if not bfound:
			continue
		placed_bushes.append(bp)
		var bsc := randf_range(1.6, 3.2)
		var bush_path := "res://models/R_bush.glb" if i % 2 == 0 else "res://models/R_shrub.glb"
		var bush := _place_model(bush_path, bp, randf() * TAU, bsc, Vector3.ZERO, bsc * 0.82)
		if bush:
			_tint_bush(bush)

func _build_eggs() -> void:
	var colors := [Color(0.29, 0.87, 0.5), Color(0.22, 0.74, 0.97), Color(0.98, 0.57, 0.24)]
	for i in 3:
		var a := TAU * float(i) / 3.0 - PI / 2.0
		var pos := Vector3(cos(a) * 10, 0, sin(a) * 10)
		_cylinder(self, 2.9, 3.4, pos + Vector3(0, 1.7, 0), Color(0.72, 0.7, 0.65))
		colliders.append({"pos": pos, "r": 2.9, "h": 3.4})
		var egg_scene: PackedScene = load("res://models/R_fantasy-dragon-egg.glb")
		var egg: Node3D = egg_scene.instantiate()
		egg.scale = Vector3.ONE * 2.6
		egg.position = pos + Vector3(0, 5.9, 0)
		add_child(egg)
		_tint_egg(egg, colors[i])
		eggs.append({"pos": pos, "node": egg, "type": i})

func _tint_egg(node: Node, col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(si)
			if mat is StandardMaterial3D:
				var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = col * Color(0.75, 0.75, 0.75)
				dup.emission_enabled = true
				dup.emission = col
				dup.emission_energy_multiplier = 0.15
				mi.set_surface_override_material(si, dup)
	for c in node.get_children():
		_tint_egg(c, col)

func _build_knight() -> void:
	knight = CharacterBody3D.new()
	knight.position = Vector3(0, 1.2, 24)
	add_child(knight)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.9
	capsule.height = 3.4
	shape.shape = capsule
	shape.position.y = 1.7
	knight.add_child(shape)
	var model_scene: PackedScene = load("res://models/Rider.glb")
	if model_scene:
		var model := model_scene.instantiate()
		model.scale = Vector3.ONE * 2.1
		model.rotation.y = PI
		knight.add_child(model)
		_enable_shadows(model)
		knight_anim = _find_anim(model)
		knight_skel = _find_skel(model)
		_play(knight_anim, "Idle")
	camera_rig = Node3D.new()
	add_child(camera_rig)
	camera = Camera3D.new()
	camera.fov = 62
	camera.far = 6000.0  # distant mountains + ground disc
	camera_rig.add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	prompt = Label.new()
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position = Vector2(-320, -140)
	prompt.size = Vector2(640, 40)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 26)
	prompt.add_theme_color_override("font_shadow_color", Color.BLACK)
	prompt.add_theme_constant_override("shadow_offset_x", 2)
	prompt.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(prompt)
	toast = Label.new()
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.position = Vector2(-400, 60)
	toast.size = Vector2(800, 44)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 30)
	toast.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	toast.add_theme_color_override("font_shadow_color", Color.BLACK)
	toast.add_theme_constant_override("shadow_offset_x", 2)
	toast.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(toast)
	hp_label = Label.new()
	hp_label.position = Vector2(24, 24)
	hp_label.add_theme_font_size_override("font_size", 30)
	hp_label.add_theme_color_override("font_color", Color(1, 0.55, 0.5))
	hp_label.text = "Skykeeper HP 100    Veyra HP 100"
	layer.add_child(hp_label)
	objective_label = Label.new()
	objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	objective_label.position = Vector2(-500, 108)
	objective_label.size = Vector2(1000, 36)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size", 24)
	objective_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	objective_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	objective_label.add_theme_constant_override("shadow_offset_x", 2)
	objective_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(objective_label)
	xp_label = Label.new()
	xp_label.position = Vector2(24, 64)
	xp_label.add_theme_font_size_override("font_size", 28)
	xp_label.add_theme_color_override("font_color", Color(0.65, 1.0, 0.6))
	xp_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	xp_label.add_theme_constant_override("shadow_offset_x", 2)
	xp_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(xp_label)
	xp_bar = ProgressBar.new()
	xp_bar.position = Vector2(24, 104)
	xp_bar.size = Vector2(280, 18)
	xp_bar.min_value = 0
	xp_bar.max_value = 50
	xp_bar.show_percentage = false
	layer.add_child(xp_bar)
	heat_bar = ProgressBar.new()
	heat_bar.position = Vector2(24, 130)
	heat_bar.size = Vector2(280, 14)
	heat_bar.min_value = 0
	heat_bar.max_value = 100
	heat_bar.show_percentage = false
	layer.add_child(heat_bar)
	fps_label = Label.new()
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position = Vector2(-220, 24)
	fps_label.size = Vector2(196, 36)
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 24)
	fps_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	fps_label.visible = show_fps
	layer.add_child(fps_label)
	pause_label = Label.new()
	pause_label.set_anchors_preset(Control.PRESET_CENTER)
	pause_label.position = Vector2(-400, -60)
	pause_label.size = Vector2(800, 120)
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.add_theme_font_size_override("font_size", 34)
	pause_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	pause_label.text = "PAUSED\nEsc resume · F2 quality · F3 FPS"
	pause_label.visible = false
	layer.add_child(pause_label)
	pause_buttons = VBoxContainer.new()
	pause_buttons.set_anchors_preset(Control.PRESET_CENTER)
	pause_buttons.position = Vector2(-160, 40)
	pause_buttons.size = Vector2(320, 190)
	pause_buttons.add_theme_constant_override("separation", 12)
	pause_buttons.visible = false
	layer.add_child(pause_buttons)
	var resume_btn := _make_button("Resume")
	resume_btn.pressed.connect(_on_resume_pressed)
	pause_buttons.add_child(resume_btn)
	var save_btn := _make_button("Save")
	save_btn.pressed.connect(_on_save_pressed)
	pause_buttons.add_child(save_btn)
	var quit_btn := _make_button("Save & Quit")
	quit_btn.pressed.connect(_on_quit)
	pause_buttons.add_child(quit_btn)
	_update_xp_hud()
	toast.text = "Welcome to RIFTWINGS"

func _nearest_egg() -> Dictionary:
	var best := {}
	var best_d := 9.0
	for e in eggs:
		var d: float = knight.position.distance_to(e.pos + Vector3(0, 2, 0))
		if d < best_d:
			best_d = d
			best = e
	return best

func _hatch(e: Dictionary) -> void:
	for egg in eggs:
		egg.node.visible = false
	_spawn_dragon(int(e.type), e.pos + Vector3(0, 3.4, 0))
	toast.text = "Your " + egg_names[dragon_type] + " hatched! Press E to mount"

func _spawn_dragon(type: int, pos: Vector3) -> void:
	dragon_type = type
	companion_mode = "stay"
	dragon = Node3D.new()
	dragon.position = pos
	add_child(dragon)
	var scene: PackedScene = load("res://models/Dragon2.glb")
	if scene:
		var model := scene.instantiate()
		model.scale = Vector3.ONE * 1.55
		model.rotation.y = PI
		model.rotation.x = -0.32
		model.position.y = 0.0
		dragon.add_child(model)
		_enable_shadows(model)
		_element_tint(model)
		dragon_anim = _find_anim(model)
		dragon_skel = _find_skel(model)
		if dragon_skel:
			seat_bone = dragon_skel.find_bone("spine_02")
		_play(dragon_anim, "idle")
	dragon.look_at(Vector3(knight.position.x, dragon.position.y, knight.position.z), Vector3.UP)
	saddle = Node3D.new()
	saddle.visible = true
	add_child(saddle)
	var saddle_scene: PackedScene = load("res://models/Saddle.glb")
	if saddle_scene:
		var sm := saddle_scene.instantiate()
		sm.scale = Vector3.ONE * 3.0
		sm.position.y = 0.1
		saddle.add_child(sm)

	breath_layers = []
	var cols := [Color(0.5, 0.85, 0.55), Color(0.45, 0.65, 0.95), Color(0.9, 0.6, 0.38)]
	for cfg in [[260, 0.85, 3.2, 30.0], [140, 1.25, 5.0, 22.0]]:
		var p := GPUParticles3D.new()
		p.amount = cfg[0]
		p.lifetime = cfg[1]
		p.emitting = false
		p.position = Vector3(0, 3.2, -7.5)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0.14, -1)
		pm.spread = [10.0, 5.0, 7.0][dragon_type]
		pm.initial_velocity_min = cfg[3] * 0.85
		pm.initial_velocity_max = cfg[3] * 1.2
		pm.gravity = [Vector3(0, -3, 0), Vector3(0, -20, 0), Vector3(0, 3, 0)][dragon_type]
		pm.scale_min = 0.7
		pm.scale_max = 1.4
		pm.anim_speed_min = 0.9
		pm.anim_speed_max = 1.3
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.6
		pm.turbulence_noise_scale = 2.0
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(cfg[2], cfg[2])
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.particles_anim_h_frames = 8
		m.particles_anim_v_frames = 8
		m.particles_anim_loop = false
		m.albedo_texture = load("res://assets/flipbooks/fb_fire_plume_8x8.png")
		m.albedo_color = Color(cols[dragon_type], 0.38)
		q.material = m
		p.draw_pass_1 = q
		dragon.add_child(p)
		breath_layers.append(p)
	breath_light = OmniLight3D.new()
	breath_light.position = Vector3(0, 3.2, -14)
	breath_light.light_color = [Color(0.3, 0.55, 0.32), Color(0.3, 0.45, 0.6), Color(0.72, 0.32, 0.14)][dragon_type]
	breath_light.omni_range = 34.0
	breath_light.light_energy = 0.0
	dragon.add_child(breath_light)
	_apply_dragon_level()
	_update_xp_hud()

func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_anim(child)
		if found:
			return found
	return null

func _find_skel(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skel(child)
		if found:
			return found
	return null

func _pose_bone(bone: String, rot: Vector3) -> void:
	if knight_skel == null:
		return
	var idx := knight_skel.find_bone(bone)
	if idx >= 0:
		knight_skel.set_bone_pose_rotation(idx, Quaternion.from_euler(rot))

func _sit_pose() -> void:
	if knight_anim:
		knight_anim.stop()
	_pose_bone("LeftUpLeg", Vector3(-1.25, 0, 0.25))
	_pose_bone("RightUpLeg", Vector3(-1.25, 0, -0.25))
	_pose_bone("LeftLeg", Vector3(1.05, 0, 0))
	_pose_bone("RightLeg", Vector3(1.05, 0, 0))
	_pose_bone("LeftArm", Vector3(-0.5, 0, -1.15))
	_pose_bone("RightArm", Vector3(-0.5, 0, 1.15))
	_pose_bone("LeftForeArm", Vector3(-0.4, 0, 0))
	_pose_bone("RightForeArm", Vector3(-0.4, 0, 0))

func _reset_pose() -> void:
	if knight_skel:
		for i in knight_skel.get_bone_count():
			knight_skel.reset_bone_pose(i)

func _play(player: AnimationPlayer, clip: String, speed := 1.0) -> void:
	if player == null:
		return
	for clip_name in player.get_animation_list():
		if clip_name.to_lower().contains(clip.to_lower()):
			var anim := player.get_animation(clip_name)
			anim.loop_mode = Animation.LOOP_LINEAR
			player.speed_scale = speed
			player.play(clip_name)
			return

func _element_tint(node: Node) -> void:
	var cols := [Color(0.55, 0.95, 0.6), Color(0.55, 0.8, 1.1), Color(1.25, 0.7, 0.55)]
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat = mi.get_surface_override_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = cols[dragon_type]
				dup.emission_enabled = true
				dup.emission = cols[dragon_type]
				dup.emission_energy_multiplier = 0.03
				dup.roughness = 0.85
				mi.set_surface_override_material(i, dup)
	for child in node.get_children():
		_element_tint(child)


func _dismount() -> void:
	riding = false
	landing = false
	_play(dragon_anim, "idle")
	_reset_pose()
	knight_state = "Idle"
	_play(knight_anim, "Idle")
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * 4.5
	knight.position = dragon.position + side
	knight.position.y = _terrain_h(knight.position.x, knight.position.z) + 1.0
	velocity_y = 0.0
	toast.text = "Dismounted — press E near your dragon to mount"

func _set_paused(value: bool) -> void:
	paused = value
	get_tree().paused = paused
	if pause_label:
		pause_label.visible = paused
	if pause_buttons:
		pause_buttons.visible = paused
	mouse_captured = not paused
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mouse_captured else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured and not paused:
		yaw -= event.relative.x * 0.0032
		pitch = clamp(pitch + event.relative.y * 0.003, -0.15, 1.1)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			_cycle_quality()
			return
		if event.keycode == KEY_F3:
			show_fps = not show_fps
			_save_settings()
			if fps_label:
				fps_label.visible = show_fps
			return
	if event.is_action_pressed("ui_cancel") and started:
		_set_paused(not paused)
		return
	if paused or not started:
		return
	if event.is_action_pressed("companion_follow"):
		_set_companion("follow")
		return
	if event.is_action_pressed("companion_stay"):
		_set_companion("stay")
		return
	if event.is_action_pressed("companion_call"):
		_call_dragon()
		return
	if event.is_action_pressed("interact") and _interact_prompt() == "":
		if dragon == null:
			var e := _nearest_egg()
			if not e.is_empty():
				_hatch(e)
		elif not riding and knight.position.distance_to(dragon.position) < 11.0:
			riding = true
			landing = false
			_play(dragon_anim, "fly")
			knight_state = "Sit"
			_sit_pose()
			toast.text = "W forward · Space up · Shift down · E land/dismount"
		elif riding:
			var ground_y := _terrain_h(dragon.position.x, dragon.position.z) + 0.2
			if dragon.position.y > ground_y + 0.4:
				landing = true
				toast.text = "Landing..."
			else:
				_dismount()

# --- Animals: wander / flee / breath damage / XP levelling ---
# Breath stays non-destructive to trees/buildings; only animals take damage.
func _animal_mats(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si)
			if m is StandardMaterial3D:
				var dup := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.emission_enabled = true
				dup.emission = Color.BLACK
				mi.set_surface_override_material(si, dup)
				out.append(dup)
	for c in node.get_children():
		_animal_mats(c, out)

func _build_animals() -> void:
	# species: [slug, scale, lift(=half height*scale)]
	var species := [["sheep", 1.6, 1.5], ["deer", 1.6, 1.52], ["wild-boar", 1.9, 1.23], ["pig", 1.8, 1.24], ["goat", 1.6, 1.39], ["rabbit", 1.0, 0.9]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var placed: Array[Vector3] = []
	for i in 18:
		var sp: Array = species[i % species.size()]
		var scene: PackedScene = load("res://models/R_" + sp[0] + ".glb")
		if scene == null:
			continue
		var pos := Vector3.ZERO
		for attempt in 60:
			var a := rng.randf() * TAU
			var r := rng.randf_range(30.0, 122.0)
			pos = Vector3(cos(a) * r, 0, sin(a) * r)
			var ok := true
			for o in placed:
				if pos.distance_to(o) < 13.0:
					ok = false
					break
			if ok:
				break
		placed.append(pos)
		var root := Node3D.new()
		root.position = Vector3(pos.x, _terrain_h(pos.x, pos.z), pos.z)
		add_child(root)
		var model: Node3D = scene.instantiate()
		model.scale = Vector3.ONE * float(sp[1])
		model.rotation.y = PI  # Mint models face +Z; align head to -Z forward
		model.position.y = float(sp[2])
		root.add_child(model)
		var mats: Array = []
		_animal_mats(model, mats)
		var label := Label3D.new()
		label.text = "HP 30"
		label.font_size = 64
		label.pixel_size = 0.01
		label.position = Vector3(0, float(sp[2]) * 2.0 + 1.2, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1, 0.85, 0.6)
		label.outline_size = 8
		root.add_child(label)
		animals.append({"node": root, "model": model, "label": label, "mats": mats, "species": sp[0], "lift": float(sp[2]), "hp": 30.0, "heading": rng.randf() * TAU, "turn_t": rng.randf_range(1.0, 4.0), "phase": rng.randf() * TAU, "state": "alive", "dead_t": 0.0, "respawn_t": 0.0, "flash_t": 0.0})

func _update_xp_hud() -> void:
	if xp_label:
		xp_label.text = "Dragon Lv %d    XP %d/50" % [dragon_level, dragon_xp]
	if xp_bar:
		xp_bar.value = dragon_xp

func _apply_dragon_level() -> void:
	if dragon:
		dragon.scale = Vector3.ONE * (1.0 + 0.08 * float(dragon_level - 1))
	if knight:
		# Rider grows a little too (+2%/level, capped +20%) so seat proportions hold
		knight.scale = Vector3.ONE * minf(1.0 + 0.02 * float(dragon_level - 1), 1.2)

func _gain_xp(amount: int) -> void:
	dragon_xp += amount
	while dragon_xp >= 50:
		dragon_xp -= 50
		dragon_level += 1
		level_flash_t = 1.2
		_apply_dragon_level()
		toast.text = "LEVEL UP! Dragon Lv %d - bigger, stronger breath!" % dragon_level
	_update_xp_hud()

func _respawn_animal(a: Dictionary) -> void:
	var pos := Vector3.ZERO
	for attempt in 40:
		var ang := randf() * TAU
		var r := randf_range(35.0, 122.0)
		pos = Vector3(cos(ang) * r, 0, sin(ang) * r)
		if dragon == null or pos.distance_to(dragon.position) > 45.0:
			break
	var root: Node3D = a.node
	root.position = Vector3(pos.x, _terrain_h(pos.x, pos.z), pos.z)
	root.rotation = Vector3.ZERO
	root.visible = true
	a.hp = 30.0
	a.state = "alive"
	a.flash_t = 0.0
	(a.label as Label3D).text = "HP 30"
	for m in a.mats:
		(m as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		(m as StandardMaterial3D).albedo_color.a = 1.0
		(m as StandardMaterial3D).emission = Color.BLACK

func _update_animals(delta: float, firing: bool) -> void:
	animal_t += delta
	if level_flash_t > 0.0 and dragon:
		level_flash_t -= delta
		var pulse := 1.0 + 0.16 * maxf(sin(level_flash_t * 9.0), 0.0)
		dragon.scale = Vector3.ONE * (1.0 + 0.08 * float(dragon_level - 1)) * pulse
		if level_flash_t <= 0.0:
			_apply_dragon_level()
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	for a in animals:
		var root: Node3D = a.node
		if a.state == "dead":
			a.dead_t = float(a.dead_t) + delta
			var dt: float = a.dead_t
			root.rotation.z = minf(dt * 3.2, 1.45)  # fall over
			if dt > 1.1:
				var alpha := clampf(1.0 - (dt - 1.1) / 1.1, 0.0, 1.0)
				for m in a.mats:
					(m as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					(m as StandardMaterial3D).albedo_color.a = alpha
			if dt > 2.3:
				root.visible = false
				a.state = "waiting"
				a.respawn_t = 6.0
			continue
		if a.state == "waiting":
			a.respawn_t = float(a.respawn_t) - delta
			if float(a.respawn_t) <= 0.0:
				_respawn_animal(a)
			continue
		# breath damage: cone in front of dragon, ~28 units, aimed slightly down
		var hit := false
		if firing and dragon:
			var origin: Vector3 = dragon.position + Vector3(0, 3.0, 0) + fwd * 6.0
			var to_a: Vector3 = root.position + Vector3(0, 1.5, 0) - origin
			var aim := (fwd + Vector3.DOWN * clampf(pitch + 0.15, -0.1, 1.1)).normalized()  # aim where the camera looks
			if to_a.length() < 28.0 and to_a.length() > 0.1 and aim.dot(to_a.normalized()) > 0.84:
				hit = true
				var dps := 18.0 + 6.0 * float(dragon_level - 1)
				a.hp = float(a.hp) - dps * delta
				a.flash_t = 0.16
				(a.label as Label3D).text = "HP %d" % maxi(int(ceil(float(a.hp))), 0)
				if float(a.hp) <= 0.0:
					a.state = "dead"
					a.dead_t = 0.0
					(a.label as Label3D).text = ""
					toast.text = "+10 XP"
					_gain_xp(10)
					continue
		# hit flash / shake
		if float(a.flash_t) > 0.0:
			a.flash_t = float(a.flash_t) - delta
			for m in a.mats:
				(m as StandardMaterial3D).emission = Color(1.0, 0.28, 0.08)
			root.rotation.z = sin(animal_t * 55.0 + float(a.phase)) * 0.14
		else:
			for m in a.mats:
				(m as StandardMaterial3D).emission = Color.BLACK
			root.rotation.z = lerpf(root.rotation.z, 0.0, delta * 8.0)
		# wander / flee
		var flee_from := Vector3.INF
		if dragon and root.position.distance_to(dragon.position) < 30.0:
			flee_from = dragon.position
		elif knight and root.position.distance_to(knight.position) < 13.0:
			flee_from = knight.position
		var speed := 1.7
		if flee_from != Vector3.INF or hit:
			var away: Vector3 = root.position - (dragon.position if dragon and hit else flee_from)
			a.heading = atan2(-away.x, -away.z)
			speed = 9.0 if a.species == "rabbit" else 7.0
		else:
			a.turn_t = float(a.turn_t) - delta
			if float(a.turn_t) <= 0.0:
				a.turn_t = randf_range(2.0, 5.0)
				a.heading = float(a.heading) + randf_range(-1.3, 1.3)
			if sin(animal_t * 0.35 + float(a.phase)) < -0.55:
				speed = 0.0  # graze pause
		var dir := Vector3(-sin(float(a.heading)), 0, -cos(float(a.heading)))
		var flat := Vector2(root.position.x, root.position.z)
		if flat.length() > 128.0:
			a.heading = atan2(flat.x, flat.y)  # turn back toward centre
			dir = Vector3(-sin(float(a.heading)), 0, -cos(float(a.heading)))
		root.position += dir * speed * delta
		root.position.y = _terrain_h(root.position.x, root.position.z)
		root.rotation.y = lerpf(root.rotation.y, float(a.heading), delta * 5.0)
		var model: Node3D = a.model
		model.position.y = float(a.lift) + (absf(sin(animal_t * (7.0 if speed > 3.0 else 3.5) + float(a.phase))) * 0.16 if speed > 0.0 else 0.0)


func _place_camera(target: Vector3, offset: Vector3) -> void:
	# Chase camera with a raycast so it pulls in instead of clipping scenery.
	camera_rig.position = Vector3.ZERO
	var desired := target + offset
	var query := PhysicsRayQueryParameters3D.create(target, desired)
	var exclude: Array[RID] = []
	if knight:
		exclude.append(knight.get_rid())
	query.exclude = exclude
	# Direct space state is only accessible during physics processing;
	# _ready() (title-screen camera) skips the collision ray.
	var hit := {}
	if Engine.is_in_physics_frame():
		hit = get_world_3d().direct_space_state.intersect_ray(query)
	var pos := desired
	if not hit.is_empty():
		pos = target + (hit.position - target) * 0.92
		if pos.distance_to(target) < 2.0:
			pos = target + offset.normalized() * 2.0
	camera.global_position = pos
	camera.look_at(target)

func _physics_process(delta: float) -> void:
	if paused:
		return
	if show_fps and fps_label:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	var want_fire: bool = riding and Input.is_action_pressed("breath")
	if breath_overheated and breath_heat <= 0.3:
		breath_overheated = false
	var firing: bool = want_fire and not breath_overheated
	if firing:
		breath_heat = minf(breath_heat + delta / 4.0, 1.0)  # ~4s of continuous breath
		if breath_heat >= 1.0:
			breath_overheated = true
			firing = false
			toast.text = "Breath overheated — let it cool"
	else:
		breath_heat = maxf(breath_heat - delta / 2.5, 0.0)
	if heat_bar:
		heat_bar.value = breath_heat * 100.0
	for layer in breath_layers:
		layer.emitting = firing
	if breath_light:
		breath_light.light_energy = randf_range(1.4, 2.0) if firing else 0.0
	_update_animals(delta, firing)
	_update_slice(delta, firing)
	_update_companion(delta)
	if saddle and dragon_skel and seat_bone >= 0:
		var bt: Transform3D = dragon_skel.global_transform * dragon_skel.get_bone_global_pose(seat_bone)
		var fwd := Vector3(-sin(dragon.rotation.y), 0, -cos(dragon.rotation.y))
		saddle.position = bt.origin + Vector3(0, -0.1, 0) + fwd * -1.6
		saddle.rotation.y = dragon.rotation.y
	if riding and dragon:
		_fly(delta)
		return
	var interact_text := _interact_prompt()
	if interact_text != "":
		prompt.text = interact_text
	elif dragon == null:
		var e := _nearest_egg()
		prompt.text = ("Press E to hatch the " + egg_names[e.type]) if not e.is_empty() else ""
	elif knight.position.distance_to(dragon.position) < 11.0:
		prompt.text = "Press E to mount · 1 Follow · 2 Stay · 3 Call"
	else:
		prompt.text = ""
	var drive := Input.get_axis("move_back", "move_forward")
	var turn := Input.get_axis("turn_right", "turn_left")
	yaw += turn * delta * 2.2
	var run := 13.0 if Input.is_action_pressed("run_descend") else 7.0
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	knight.velocity.x = forward.x * drive * run
	knight.velocity.z = forward.z * drive * run
	if knight.is_on_floor() or knight.position.y <= _terrain_h(knight.position.x, knight.position.z) + 0.35:
		velocity_y = 0.0
		if Input.is_action_pressed("jump_ascend"):
			velocity_y = 13.0
	else:
		velocity_y -= 26.0 * delta
	knight.velocity.y = velocity_y
	knight.rotation.y = yaw
	knight.move_and_slide()
	var th := _terrain_h(knight.position.x, knight.position.z)
	if knight.position.y < th + 0.2 and knight.velocity.y <= 0.0:
		knight.position.y = th + 0.2
	if dragon and not riding:
		var dd: Vector3 = knight.position - dragon.position
		dd.y = 0
		if dd.length() < 4.0 and dd.length() > 0.01:
			knight.position = dragon.position + dd.normalized() * 4.0 + Vector3(0, knight.position.y - dragon.position.y, 0)
	var want := "Idle"
	if abs(drive) > 0.1:
		want = "Run" if Input.is_action_pressed("run_descend") else "Walk"
	if want != knight_state:
		knight_state = want
		_play(knight_anim, want)
	# Keep the knight on the island
	var flat := Vector2(knight.position.x, knight.position.z)
	if flat.length() > ISLAND_RADIUS * 0.96:
		flat = flat.normalized() * ISLAND_RADIUS * 0.96
		knight.position.x = flat.x
		knight.position.z = flat.y
	# Chase camera
	var back := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 14.0
	_place_camera(knight.position + Vector3(0, 3.4, 0), back + Vector3(0, 2, 0))


func _fly(delta: float) -> void:
	prompt.text = ""
	if dragon_anim and not dragon_anim.current_animation.to_lower().contains("fly"):
		_play(dragon_anim, "fly", 1.4)
	var drive := Input.get_axis("move_back", "move_forward")
	yaw += Input.get_axis("turn_right", "turn_left") * delta * 1.8
	var lift := Input.get_axis("run_descend", "jump_ascend")
	if landing:
		var ground_y := _terrain_h(dragon.position.x, dragon.position.z) + 0.2
		dragon.position.y = maxf(dragon.position.y - 18.0 * delta, ground_y)
		if dragon.position.y <= ground_y + 0.01:
			_dismount()
			return
	if Input.is_action_pressed("roll") and roll_t < 0.0 and not landing:
		roll_t = 0.0
	var speed := 42.0 if Input.is_action_pressed("boost") else 24.0
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	if roll_t >= 0.0:
		roll_t += delta / 0.9
		if roll_t >= 1.0:
			roll_t = -1.0
			dragon.rotation.z = 0.0
			camera.fov = 62.0
			if dragon_anim: dragon_anim.speed_scale = 1.4
		else:
			var e: float = roll_t * roll_t * (3.0 - 2.0 * roll_t)
			dragon.rotation.z = TAU * e
			var side := Vector3(cos(yaw), 0, -sin(yaw))
			dragon.position += (forward * 58.0 + side * sin(TAU * e) * 7.0 + Vector3.UP * cos(TAU * e) * 3.0) * delta
			camera.fov = 62.0 + 14.0 * sin(PI * roll_t)
			if dragon_anim: dragon_anim.speed_scale = 2.2
	dragon.position += forward * drive * speed * delta
	if not landing:
		dragon.position.y = max(dragon.position.y + lift * 16.0 * delta, _terrain_h(dragon.position.x, dragon.position.z) + 0.2)
	dragon.rotation.y = yaw
	# Soft storm-wall boundary: you can circle the island, not leave the world.
	var flat := Vector2(dragon.position.x, dragon.position.z)
	var max_r := ISLAND_RADIUS + 45.0
	if flat.length() > max_r:
		flat = flat.normalized() * max_r
		dragon.position.x = flat.x
		dragon.position.z = flat.y
		if not boundary_warned:
			boundary_warned = true
			toast.text = "The storm wall pushes you back — turn around"
	elif flat.length() < ISLAND_RADIUS:
		boundary_warned = false
	for c in colliders:
		if dragon.position.y < c.h:
			var d: Vector3 = dragon.position - c.pos
			d.y = 0
			var min_d: float = c.r + 3.0
			if d.length() < min_d and d.length() > 0.01:
				dragon.position = c.pos + d.normalized() * min_d + Vector3(0, dragon.position.y, 0)
	if dragon_skel and seat_bone >= 0:
		var bone_t: Transform3D = dragon_skel.global_transform * dragon_skel.get_bone_global_pose(seat_bone)
		# Seat rises with growth: body thickens above spine bone, so offset
		# becomes less negative (was -1.35*scale, pushing rider INTO dragon).
		var growth: float = 1.0 + 0.08 * float(dragon_level - 1)
		var seat_y: float = -1.35 + 0.6 * (growth - 1.0)
		knight.position = bone_t.origin + Vector3(0, seat_y, 0) + forward * (-0.3 * growth)
	else:
		knight.position = dragon.position + Vector3(0, 2.8, 0) + forward * 1.2
	knight.rotation.y = yaw
	knight.velocity = Vector3.ZERO
	var back := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 22.0
	_place_camera(dragon.position + Vector3(0, 4.5, 0), back + Vector3(0, 3, 0))

# Grass adapted from gameidea.org "3D Grass Shader with Distortion & Wind"
# https://gameidea.org/2023/12/03/3d-grass-shader-with-distortion-wind/
func _build_grass_blades() -> void:
	# Toon Grass (CC0) by Francisco Cidade - fcidade.itch.io/toon-grass-godot-shader-free
	# Field follows camera; shader samples analytic terrain height, clears egg podiums.
	var tg = load("res://grass/toon_grass.gd").new()
	tg.radius = [95.0, 130.0, 155.0][quality]  # Low/Medium/High grass reach
	tg.fade_width = [30.0, 40.0, 45.0][quality]
	tg.spacing = [0.85, 0.65, 0.55][quality]  # wider spacing = fewer blades
	tg.segments = 3  # fewer tris/blade offsets ~196k blades
	tg.taper = 0.65
	grass_mat = load("res://grass/toon_grass_material.tres").duplicate()
	grass_mat.set_shader_parameter("blade_height", 2.2)  # waist-high, BOTW
	grass_mat.set_shader_parameter("height_variation", 0.45)
	grass_mat.set_shader_parameter("blade_width", 0.21)
	grass_mat.set_shader_parameter("blade_curve", 0.4)
	grass_mat.set_shader_parameter("face_camera", 0.6)
	grass_mat.set_shader_parameter("base_color", GRASS_BASE)
	grass_mat.set_shader_parameter("tip_color", GRASS_TIP)
	grass_mat.set_shader_parameter("patch_color", Color(0.62, 0.95, 0.35, 0.22))
	grass_mat.set_shader_parameter("gust_color", Color(0.9, 1.0, 0.6))
	grass_mat.set_shader_parameter("band_softness", 0.9)
	grass_mat.set_shader_parameter("bands", 6)
	grass_mat.set_shader_parameter("root_shade", 0.1)
	grass_mat.set_shader_parameter("gradient_power", 1.7)
	grass_mat.set_shader_parameter("color_variation", 0.25)
	grass_mat.set_shader_parameter("normal_up", 0.45)
	grass_mat.set_shader_parameter("light_wrap", 0.15)
	grass_mat.set_shader_parameter("shadow_color", Color(0.62, 0.72, 0.62))
	grass_mat.set_shader_parameter("translucency", 0.85)
	grass_mat.set_shader_parameter("tip_highlight", 0.35)
	grass_mat.set_shader_parameter("gust_tint", 0.2)
	grass_mat.set_shader_parameter("wind_strength", 0.18)
	grass_mat.set_shader_parameter("gust_strength", 0.45)
	grass_mat.set_shader_parameter("sway", 0.07)
	tg.material = grass_mat
	add_child(tg)

func _tint_clump(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si)
			if m is StandardMaterial3D:
				var dup := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = Color(0.95, 1.15, 0.65)  # pull model green toward GRASS_BASE/TIP palette
				mi.set_surface_override_material(si, dup)
	for c in node.get_children():
		_tint_clump(c)

func _build_grass_clumps() -> void:
	# ~300 textured clumps as foreground detail, spaced, on terrain
	var placed: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var made := 0
	var tries := 0
	while made < 300 and tries < 6000:
		tries += 1
		var a := rng.randf() * TAU
		var r := 16.0 + sqrt(rng.randf()) * 118.0
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var ok := true
		for o in placed:
			if p.distance_to(o) < 7.0:
				ok = false
				break
		if not ok:
			continue
		placed.append(p)
		var tall := made % 2 == 1
		var path := "res://models/R_tall-wild-grass-clump.glb" if tall else "res://models/R_green-grass-clump.glb"
		var sc := rng.randf_range(1.6, 2.6) if tall else rng.randf_range(1.8, 3.0)
		var lift := sc * 0.9 if tall else sc * 0.5
		var m := _place_model(path, p, rng.randf() * TAU, sc, Vector3.ZERO, lift)
		if m:
			_tint_clump(m)
		made += 1

func _tint_bush(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si)
			if m is StandardMaterial3D:
				var dup := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = Color(0.62, 0.82, 0.55)
				mi.set_surface_override_material(si, dup)
	for c in node.get_children():
		_tint_bush(c)

func _build_distant_mountains() -> void:
	# Huge hazy ground/sea disc: mountain bases and the island underside
	# intersect it, so from high flight nothing floats / no bottom points show.
	var disc := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 3000.0
	dcyl.bottom_radius = 3000.0
	dcyl.height = 2.0
	dcyl.radial_segments = 64
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.42, 0.6, 0.56)  # hazy blue-green, fog blends the rest
	dm.roughness = 1.0
	dcyl.material = dm
	disc.mesh = dcyl
	disc.position = Vector3(0, -41.0, 0)  # top surface at y = -40
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var scenes := [load("res://models/R_mountain.glb"), load("res://models/R_mountain-peak.glb")]
	for i in 18:
		var a := TAU * float(i) / 18.0 + rng.randf_range(-0.1, 0.1)
		var dist := rng.randf_range(700.0, 1000.0)
		# Taller than before so peaks stay at the same height (50-140)
		# while bases sink to -250, well below the disc at -40.
		var h := rng.randf_range(300.0, 390.0)
		var peak := i % 2 == 1
		var m: Node3D = scenes[1 if peak else 0].instantiate()
		var sc := h / (1.59 if peak else 0.992)
		m.scale = Vector3(sc * rng.randf_range(0.9, 1.3), sc, sc * rng.randf_range(0.9, 1.3))
		m.position = Vector3(cos(a) * dist, (h * 0.5 - 250.0) if peak else -250.0, sin(a) * dist)
		m.rotation.y = rng.randf() * TAU
		_tint_mountain(m)
		add_child(m)


func _tint_mountain(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_active_material(i)
			if mat is StandardMaterial3D:
				var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.albedo_color = dup.albedo_color * Color(0.55, 0.68, 0.88)  # blue-grey mountains
				dup.roughness = 1.0
				mi.set_surface_override_material(i, dup)
	for ch in node.get_children():
		_tint_mountain(ch)

# --- Sprint 3: slice systems (objectives, save, companion, turrets, menus) ---

func _emissive_mat(color: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m

func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 52)
	b.add_theme_font_size_override("font_size", 26)
	return b

func _build_slice() -> void:
	# Sky Anchor (repair on foot)
	var anchor := Node3D.new()
	anchor.position = Vector3(anchor_pos.x, _terrain_h(anchor_pos.x, anchor_pos.z), anchor_pos.z)
	add_child(anchor)
	_cylinder(anchor, 3.2, 1.2, Vector3(0, 0.6, 0), Color(0.45, 0.47, 0.5))
	for i in 3:
		var a := TAU * float(i) / 3.0
		_box(anchor, Vector3(0.8, 5.5, 0.8), Vector3(cos(a) * 2.2, 2.75, sin(a) * 2.2), Color(0.4, 0.42, 0.46), -a)
	var crystal := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(1.7, 2.6, 1.7)
	anchor_crystal_mat = _emissive_mat(Color(0.35, 0.4, 0.45), 0.15)
	cbox.material = anchor_crystal_mat
	crystal.mesh = cbox
	crystal.position = Vector3(0, 4.6, 0)
	crystal.rotation_degrees = Vector3(0, 45, 0)
	anchor.add_child(crystal)
	anchor_light = OmniLight3D.new()
	anchor_light.position = Vector3(0, 5.5, 0)
	anchor_light.light_color = Color(0.4, 0.85, 1.0)
	anchor_light.omni_range = 30.0
	anchor_light.light_energy = 0.0
	anchor.add_child(anchor_light)
	anchor_beam = MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.35
	beam_mesh.bottom_radius = 0.6
	beam_mesh.height = 42.0
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color = Color(0.45, 0.9, 1.0, 0.28)
	beam_mesh.material = beam_mat
	anchor_beam.mesh = beam_mesh
	anchor_beam.position = Vector3(0, 25, 0)
	anchor_beam.visible = false
	anchor.add_child(anchor_beam)
	colliders.append({"pos": anchor_pos, "r": 3.4, "h": 6.0})
	# Covenant restraint machine (disable on foot)
	var machine := Node3D.new()
	machine.position = Vector3(machine_pos.x, _terrain_h(machine_pos.x, machine_pos.z), machine_pos.z)
	add_child(machine)
	_box(machine, Vector3(7, 2, 7), Vector3(0, 1, 0), Color(0.22, 0.2, 0.24))
	_box(machine, Vector3(4.5, 4.5, 4.5), Vector3(0, 4.2, 0), Color(0.3, 0.27, 0.33))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(machine, Vector3(0.7, 8, 0.7), Vector3(sx * 3.4, 4, sz * 3.4), Color(0.18, 0.17, 0.2))
	var mcrystal := MeshInstance3D.new()
	var mbox := BoxMesh.new()
	mbox.size = Vector3(1.5, 2.2, 1.5)
	machine_crystal_mat = _emissive_mat(Color(1.0, 0.25, 0.18), 1.4)
	mbox.material = machine_crystal_mat
	mcrystal.mesh = mbox
	mcrystal.position = Vector3(0, 7.6, 0)
	mcrystal.rotation_degrees = Vector3(0, 45, 0)
	machine.add_child(mcrystal)
	colliders.append({"pos": machine_pos, "r": 4.6, "h": 8.0})
	# Escape ring
	ring_node = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 8.0
	torus.outer_radius = 9.0
	torus.material = _emissive_mat(Color(0.45, 0.95, 1.0), 1.6)
	ring_node.mesh = torus
	ring_node.position = ring_pos
	ring_node.rotation_degrees = Vector3(90, 0, 0)
	add_child(ring_node)
	# Covenant turrets
	var turret_positions := [Vector3(70, 0, -60), Vector3(-75, 0, 35), Vector3(45, 0, 85)]
	for i in turret_positions.size():
		_build_turret(i, turret_positions[i])
	# Objective marker
	objective_marker = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.8
	sphere.height = 1.6
	sphere.material = _emissive_mat(Color(1.0, 0.85, 0.25), 2.0)
	objective_marker.mesh = sphere
	objective_marker.visible = false
	add_child(objective_marker)

func _build_turret(id: int, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = Vector3(pos.x, _terrain_h(pos.x, pos.z), pos.z)
	add_child(root)
	_cylinder(root, 2.4, 3.2, Vector3(0, 1.6, 0), Color(0.25, 0.24, 0.28))
	_box(root, Vector3(1.6, 2.2, 1.6), Vector3(0, 4.0, 0), Color(0.32, 0.3, 0.36))
	var head := Node3D.new()
	head.position = Vector3(0, 5.6, 0)
	root.add_child(head)
	_box(head, Vector3(2.6, 1.5, 3.4), Vector3.ZERO, Color(0.38, 0.34, 0.42))
	var barrel := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.26
	bcyl.bottom_radius = 0.34
	bcyl.height = 3.4
	bcyl.material = _mat(Color(0.15, 0.14, 0.17))
	barrel.mesh = bcyl
	barrel.position = Vector3(0, 0, -3.0)
	barrel.rotation_degrees = Vector3(90, 0, 0)
	head.add_child(barrel)
	var core := MeshInstance3D.new()
	var csphere := SphereMesh.new()
	csphere.radius = 0.62
	csphere.height = 1.24
	var core_mat := _emissive_mat(Color(1.0, 0.3, 0.15), 1.2)
	csphere.material = core_mat
	core.mesh = csphere
	core.position = Vector3(0, 1.05, 0)
	head.add_child(core)
	var label := Label3D.new()
	label.text = "Turret HP 60"
	label.font_size = 64
	label.pixel_size = 0.01
	label.position = Vector3(0, 8.2, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1, 0.6, 0.5)
	label.outline_size = 8
	root.add_child(label)
	colliders.append({"pos": pos, "r": 3.0, "h": 7.0})
	turrets.append({"id": id, "node": root, "head": head, "core_mat": core_mat,
		"label": label, "hp": 60.0, "alive": true, "fire_t": 1.5 + float(id) * 0.7})

func _build_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	title_overlay = ColorRect.new()
	title_overlay.color = Color(0.02, 0.05, 0.1, 0.84)
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(title_overlay)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-260, -240)
	box.size = Vector2(520, 480)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	title_overlay.add_child(box)
	var title := Label.new()
	title.text = "RIFTWINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	box.add_child(title)
	var sub := Label.new()
	sub.text = "The Broken Anchor — vertical slice"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 24)
	box.add_child(sub)
	var new_btn := _make_button("New Game")
	new_btn.pressed.connect(_on_new_game)
	box.add_child(new_btn)
	continue_button = _make_button("Continue")
	continue_button.disabled = not FileAccess.file_exists("user://save.json")
	continue_button.pressed.connect(_on_continue)
	box.add_child(continue_button)
	var quit_btn := _make_button("Quit")
	quit_btn.pressed.connect(_on_quit)
	box.add_child(quit_btn)
	var controls := Label.new()
	controls.text = "WASD move · E interact/mount · LMB breath · 1/2/3 Veyra commands\nF2 quality · F3 FPS · Esc pause"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 18)
	box.add_child(controls)

func _on_new_game() -> void:
	var dir := DirAccess.open("user://")
	if dir and dir.file_exists("save.json"):
		dir.remove("save.json")
	_start_game()

func _on_continue() -> void:
	if _load_game():
		_start_game()
	else:
		toast.text = "No save found — start a New Game"

func _on_resume_pressed() -> void:
	_set_paused(false)

func _on_save_pressed() -> void:
	_save_game()
	toast.text = "Saved"

func _on_quit() -> void:
	if started:
		_save_game()
	get_tree().quit()

func _start_game() -> void:
	started = true
	title_overlay.visible = false
	paused = false
	get_tree().paused = false
	mouse_captured = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_objective_hud()
	_update_hp_hud()
	toast.text = OBJECTIVES[objective_index] if objective_index < OBJECTIVES.size() else "Free roam"

func _update_hp_hud() -> void:
	if hp_label:
		hp_label.text = "Skykeeper HP %d    Veyra HP %d" % [maxi(int(ceil(player_hp)), 0), maxi(int(ceil(dragon_hp)), 0)]

func _damage(amount: float, to_dragon: bool) -> void:
	if to_dragon and dragon:
		dragon_hp = maxf(dragon_hp - amount, 0.0)
	else:
		player_hp = maxf(player_hp - amount, 0.0)
	_update_hp_hud()
	if player_hp <= 0.0 or dragon_hp <= 0.0:
		_respawn()

func _respawn() -> void:
	toast.text = "You fall back to the last checkpoint..."
	player_hp = 100.0
	dragon_hp = 100.0
	breath_heat = 0.0
	breath_overheated = false
	riding = false
	landing = false
	_reset_pose()
	knight_state = "Idle"
	_play(knight_anim, "Idle")
	knight.position = checkpoint
	velocity_y = 0.0
	if dragon:
		_play(dragon_anim, "idle")
		dragon.position = checkpoint + Vector3(9, 0, 0)
		dragon.position.y = _terrain_h(dragon.position.x, dragon.position.z) + 0.2
		companion_mode = "stay"
	_update_hp_hud()

func _objective_target() -> Vector3:
	match objective_index:
		0:
			return anchor_pos + Vector3(0, 8, 0)
		1:
			var e := _nearest_egg()
			return (e.pos + Vector3(0, 8, 0)) if not e.is_empty() else Vector3(0, 9, 0)
		2:
			return dragon.position + Vector3(0, 8, 0) if dragon else Vector3(0, 9, 0)
		3:
			for t in turrets:
				if t.alive:
					return (t.node as Node3D).position + Vector3(0, 10, 0)
			return machine_pos + Vector3(0, 10, 0)
		4:
			return machine_pos + Vector3(0, 11, 0)
		5:
			return ring_pos
	return Vector3.ZERO

func _update_objective_hud() -> void:
	if objective_label:
		objective_label.text = ("Objective: " + OBJECTIVES[objective_index]) if objective_index < OBJECTIVES.size() else "Slice complete — free roam (Esc > Save/Quit)"

func _advance_objective() -> void:
	objective_index += 1
	var ground := dragon.position if (riding and dragon) else knight.position
	checkpoint = Vector3(ground.x, _terrain_h(ground.x, ground.z) + 1.2, ground.z)
	if objective_index >= OBJECTIVES.size():
		toast.text = "SLICE COMPLETE — you and Veyra escaped the Covenant!"
	else:
		toast.text = "Objective complete! Next: " + OBJECTIVES[objective_index]
	_update_objective_hud()
	_save_game()

func _objective_done() -> bool:
	match objective_index:
		0:
			return anchor_repaired
		1:
			return dragon != null
		2:
			return riding and dragon != null and dragon.position.y > _terrain_h(dragon.position.x, dragon.position.z) + 18.0
		3:
			for t in turrets:
				if t.alive:
					return false
			return true
		4:
			return machine_disabled
		5:
			return riding and dragon != null and dragon.position.distance_to(ring_pos) < 12.0
	return false

func _interact_prompt() -> String:
	if riding:
		return ""
	if not anchor_repaired and knight.position.distance_to(anchor_pos) < 9.0:
		return "Hold E to repair the Sky Anchor (%d%%)" % int(anchor_progress * 100.0)
	if not machine_disabled and knight.position.distance_to(machine_pos) < 10.0:
		return "Hold E to disable the restraint machine (%d%%)" % int(machine_progress * 100.0)
	return ""

func _apply_anchor_state() -> void:
	if anchor_crystal_mat:
		anchor_crystal_mat.albedo_color = Color(0.4, 0.9, 1.0)
		anchor_crystal_mat.emission = Color(0.4, 0.9, 1.0)
		anchor_crystal_mat.emission_energy_multiplier = 1.8
	if anchor_light:
		anchor_light.light_energy = 1.6
	if anchor_beam:
		anchor_beam.visible = true

func _apply_machine_state() -> void:
	if machine_crystal_mat:
		machine_crystal_mat.albedo_color = Color(0.3, 0.3, 0.32)
		machine_crystal_mat.emission = Color(0.3, 0.3, 0.32)
		machine_crystal_mat.emission_energy_multiplier = 0.05

func _set_companion(mode: String) -> void:
	if dragon == null:
		toast.text = "Hatch your dragon first"
		return
	companion_mode = mode
	toast.text = {"follow": "Veyra: Follow", "stay": "Veyra: Stay", "call": "Veyra: Coming to you"}[mode]

func _call_dragon() -> void:
	if dragon == null:
		toast.text = "Hatch your dragon first"
		return
	if riding:
		return
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * 9.0
	call_target = knight.position + side
	var flat := Vector2(call_target.x, call_target.z)
	if flat.length() > ISLAND_RADIUS * 0.92:
		flat = flat.normalized() * ISLAND_RADIUS * 0.92
		call_target.x = flat.x
		call_target.z = flat.y
	call_target.y = _terrain_h(call_target.x, call_target.z) + 0.2
	_set_companion("call")

func _update_companion(delta: float) -> void:
	if dragon == null or riding:
		return
	if companion_mode == "stay":
		var ground_y := _terrain_h(dragon.position.x, dragon.position.z) + 0.2
		if dragon.position.y > ground_y + 0.05:
			dragon.position.y = maxf(dragon.position.y - 10.0 * delta, ground_y)
		return
	var target := knight.position if companion_mode == "follow" else call_target
	var to_target: Vector3 = target - dragon.position
	to_target.y = 0
	var dist := to_target.length()
	var stop_dist := 11.0 if companion_mode == "follow" else 1.5
	if dist <= stop_dist:
		if companion_mode == "call":
			companion_mode = "stay"
			toast.text = "Veyra has landed beside you"
			_play(dragon_anim, "idle")
		return
	var dir := to_target.normalized()
	var speed := clampf(dist * 1.1, 9.0, 30.0) if companion_mode == "follow" else 34.0
	dragon.position += dir * speed * delta
	var desired_y: float
	if companion_mode == "call" and dist > 18.0:
		desired_y = maxf(_terrain_h(dragon.position.x, dragon.position.z) + 10.0, call_target.y + 8.0)
	elif companion_mode == "follow" and dist > 32.0:
		desired_y = _terrain_h(dragon.position.x, dragon.position.z) + 9.0
	else:
		desired_y = _terrain_h(dragon.position.x, dragon.position.z) + 0.2
	dragon.position.y = lerpf(dragon.position.y, desired_y, clampf(delta * 2.2, 0.0, 1.0))
	dragon.rotation.y = lerp_angle(dragon.rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 4.0, 0.0, 1.0))
	if dragon_anim and not dragon_anim.current_animation.to_lower().contains("fly"):
		_play(dragon_anim, "fly", 1.2)

func _spawn_projectile(from: Vector3, target: Vector3) -> void:
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.38
	sphere.height = 0.76
	sphere.material = _emissive_mat(Color(1.0, 0.45, 0.15), 2.4)
	node.mesh = sphere
	node.position = from
	add_child(node)
	var vel := (target - from).normalized() * 38.0
	projectiles.append({"node": node, "vel": vel, "life": 4.0})

func _update_turrets(delta: float, firing: bool) -> void:
	var target_pos := (dragon.position + Vector3(0, 3, 0)) if (riding and dragon) else (knight.position + Vector3(0, 2, 0))
	for t in turrets:
		if not t.alive:
			continue
		var root: Node3D = t.node
		var head: Node3D = t.head
		# Breath damage (same cone rules as animals)
		if firing and dragon:
			var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
			var origin: Vector3 = dragon.position + Vector3(0, 3.0, 0) + fwd * 6.0
			var to_t: Vector3 = root.position + Vector3(0, 5, 0) - origin
			var aim := (fwd + Vector3.DOWN * clampf(pitch + 0.15, -0.1, 1.1)).normalized()
			if to_t.length() < 32.0 and to_t.length() > 0.1 and aim.dot(to_t.normalized()) > 0.82:
				t.hp = float(t.hp) - (22.0 + 6.0 * float(dragon_level - 1)) * delta
				(t.label as Label3D).text = "Turret HP %d" % maxi(int(ceil(float(t.hp))), 0)
				if float(t.hp) <= 0.0:
					t.alive = false
					root.rotation.z = 0.55
					(t.label as Label3D).text = "DESTROYED"
					(t.core_mat as StandardMaterial3D).emission_energy_multiplier = 0.05
					toast.text = "Turret destroyed!"
					_save_game()
					continue
		var dist := root.position.distance_to(target_pos)
		if dist < 80.0:
			head.look_at(target_pos, Vector3.UP)
			t.fire_t = float(t.fire_t) - delta
			# Telegraph: core flares in the last 0.6s before firing
			(t.core_mat as StandardMaterial3D).emission_energy_multiplier = 3.2 if float(t.fire_t) < 0.6 else 1.2
			if float(t.fire_t) <= 0.0:
				t.fire_t = 2.4
				_spawn_projectile(head.global_position + Vector3(0, 0.4, 0), target_pos)
	# Projectiles
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: MeshInstance3D = p.node
		node.position += (p.vel as Vector3) * delta
		p.life = float(p.life) - delta
		var hit := false
		if riding and dragon and node.position.distance_to(dragon.position + Vector3(0, 3, 0)) < 4.6:
			_damage(9.0, true)
			hit = true
		elif not riding and node.position.distance_to(knight.position + Vector3(0, 2, 0)) < 2.4:
			_damage(9.0, false)
			hit = true
		if hit or float(p.life) <= 0.0 or node.position.y < _terrain_h(node.position.x, node.position.z):
			node.queue_free()
			projectiles.remove_at(i)

func _update_slice(delta: float, firing: bool) -> void:
	# Hold-E interactables
	if not riding and Input.is_action_pressed("interact"):
		if not anchor_repaired and knight.position.distance_to(anchor_pos) < 9.0:
			anchor_progress = minf(anchor_progress + delta / 3.0, 1.0)
			if anchor_progress >= 1.0:
				anchor_repaired = true
				_apply_anchor_state()
				toast.text = "Sky Anchor repaired — the route hums with stormlight"
				_save_game()
		elif not machine_disabled and knight.position.distance_to(machine_pos) < 10.0:
			machine_progress = minf(machine_progress + delta / 3.0, 1.0)
			if machine_progress >= 1.0:
				machine_disabled = true
				_apply_machine_state()
				toast.text = "Restraint machine disabled — the way is open"
				_save_game()
	_update_turrets(delta, firing)
	if ring_node:
		ring_node.rotation.z += delta * 0.4
	while objective_index < OBJECTIVES.size() and _objective_done():
		_advance_objective()
	if objective_marker:
		objective_marker.visible = objective_index < OBJECTIVES.size()
		if objective_marker.visible:
			objective_marker.position = _objective_target() + Vector3(0, sin(Time.get_ticks_msec() * 0.004) * 0.8, 0)
			var pulse := 1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
			objective_marker.scale = Vector3.ONE * pulse

func _vec_to_arr(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _arr_to_vec(a: Variant, fallback: Vector3) -> Vector3:
	if a is Array and a.size() == 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback

func _save_game() -> void:
	if not started:
		return
	var destroyed: Array = []
	for t in turrets:
		if not t.alive:
			destroyed.append(int(t.id))
	var data := {
		"version": 1,
		"objective_index": objective_index,
		"dragon_type": dragon_type,
		"dragon_level": dragon_level,
		"dragon_xp": dragon_xp,
		"anchor_repaired": anchor_repaired,
		"machine_disabled": machine_disabled,
		"turrets_destroyed": destroyed,
		"checkpoint": _vec_to_arr(checkpoint),
		"knight_pos": _vec_to_arr(knight.position),
		"dragon_pos": _vec_to_arr(dragon.position) if dragon else [],
	}
	var file := FileAccess.open("user://save.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func _load_game() -> bool:
	if not FileAccess.file_exists("user://save.json"):
		return false
	var file := FileAccess.open("user://save.json", FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not (data is Dictionary):
		return false
	objective_index = clampi(int(data.get("objective_index", 0)), 0, OBJECTIVES.size())
	dragon_level = maxi(int(data.get("dragon_level", 1)), 1)
	dragon_xp = clampi(int(data.get("dragon_xp", 0)), 0, 49)
	anchor_repaired = bool(data.get("anchor_repaired", false))
	anchor_progress = 1.0 if anchor_repaired else 0.0
	if anchor_repaired:
		_apply_anchor_state()
	machine_disabled = bool(data.get("machine_disabled", false))
	machine_progress = 1.0 if machine_disabled else 0.0
	if machine_disabled:
		_apply_machine_state()
	var destroyed: Array = data.get("turrets_destroyed", [])
	for t in turrets:
		if destroyed.has(int(t.id)) or destroyed.has(float(t.id)):
			t.alive = false
			t.hp = 0.0
			(t.node as Node3D).rotation.z = 0.55
			(t.label as Label3D).text = "DESTROYED"
			(t.core_mat as StandardMaterial3D).emission_energy_multiplier = 0.05
	checkpoint = _arr_to_vec(data.get("checkpoint"), checkpoint)
	knight.position = _arr_to_vec(data.get("knight_pos"), checkpoint)
	var saved_type := int(data.get("dragon_type", -1))
	if saved_type >= 0 and dragon == null:
		for egg in eggs:
			egg.node.visible = false
		_spawn_dragon(saved_type, _arr_to_vec(data.get("dragon_pos"), checkpoint + Vector3(9, 0.2, 0)))
	_apply_dragon_level()
	_update_xp_hud()
	_update_objective_hud()
	_update_hp_hud()
	return true
