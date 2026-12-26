extends Node3D

@export var tint_color: Color = Color.WHITE
@export var secondary_color: Color = Color.WHITE
@export var direction: Vector3 = Vector3.UP
@export var spread_scale: float = 1.0
@export var burst_multiplier: float = 1.0
@export var scale_multiplier: float = 1.0
@export var speed_multiplier: float = 1.0
@export var gravity_multiplier: float = 1.0
@export var intensity: float = 1.0
@export var loop_playback: bool = true
@export var emission_rate_multiplier: float = 1.0
@export var duration: float = 1.0
@export var authored_direction: Vector3 = Vector3.UP
var elapsed := 0.0
var first_frame := true
static var ribbon_shaders: Dictionary = {}

# The Compatibility backend in 4.3 also parses shader files opened in the
# editor. Enable GPU skinning only in the rendering device that will use it.
static func ribbon_shader(source: Shader) -> Shader:
    if not ribbon_shaders.has(source):
        var variant := Shader.new()
        variant.code = source.code.replace("render_mode unshaded,", "render_mode unshaded, particle_trails,")
        ribbon_shaders[source] = variant
    return ribbon_shaders[source] as Shader

func _ready() -> void:
    for child in get_children():
        var p := child as GPUParticles3D
        if p != null and p.has_meta("ribbon_mesh") and RenderingServer.get_rendering_device() != null:
            var draw := p.material_override as ShaderMaterial
            draw.shader = ribbon_shader(draw.shader)
            draw.set_shader_parameter("facing", 4)
            p.draw_pass_1 = p.get_meta("ribbon_mesh")
            p.trail_lifetime = clampf(p.lifetime, 0.01, 10.0)
            p.trail_enabled = true
    apply_preset_params()

func set_direction(dir: Vector3) -> void:
    direction = dir.normalized() if not dir.is_zero_approx() else Vector3.UP
    apply_preset_params()

func apply_preset_params() -> void:
    scale = Vector3.ONE * maxf(0.001, scale_multiplier)
    var axis := direction.normalized() if not direction.is_zero_approx() else Vector3.UP
    var turn := Quaternion(authored_direction.normalized(), axis)
    for child in get_children():
        var p := child as GPUParticles3D
        if p == null: continue
        var mat := p.process_material as ParticleProcessMaterial
        var base: Vector3 = p.get_meta("axis")
        mat.direction = turn * base if p.get_meta("inherit_direction") else base
        if mat.emission_shape == ParticleProcessMaterial.EMISSION_SHAPE_RING:
            mat.emission_ring_axis = mat.direction.normalized()
        mat.spread = clampf(float(p.get_meta("spread")) * spread_scale, 0.0, 180.0)
        mat.initial_velocity_min = float(p.get_meta("speed_min")) * speed_multiplier
        mat.initial_velocity_max = float(p.get_meta("speed_max")) * speed_multiplier
        mat.gravity = Vector3.UP * float(p.get_meta("gravity")) * gravity_multiplier
        var color := tint_color
        match p.get_meta("tint_role"):
            "secondary": color = secondary_color
            "mixed": color = tint_color.lerp(secondary_color, 0.5)
            "neutral": color = Color.WHITE
        var shader := p.material_override as ShaderMaterial
        shader.set_shader_parameter("tint_color", color)
        shader.set_shader_parameter("secondary_color", secondary_color)
        shader.set_shader_parameter("intensity", intensity)
        var rate := float(p.get_meta("rate")) * emission_rate_multiplier
        var cap := int(p.get_meta("capacity"))
        var count := clampi(ceili(rate * p.lifetime), 1, cap)
        if p.amount != count: p.amount = count
        p.amount_ratio = clampf(rate * p.lifetime / count, 0.0, 1.0)

# Keep the continuous emitter running while short one-shot batches overlap it.
# Native one-shot emission works on both Compatibility and Forward+.
func _burst(p: GPUParticles3D, count: int) -> void:
    var cap := int(p.get_meta("capacity"))
    var occupied := int(p.get_meta("burst_slots", 0))
    var continuous := ceili(p.amount * p.amount_ratio) if p.emitting else 0
    var n := clampi(roundi(count * burst_multiplier), 0, maxi(0, cap - occupied - continuous))
    if n == 0: return
    p.set_meta("burst_slots", occupied + n)
    var batch := p.duplicate(0) as GPUParticles3D
    batch.emitting = false
    batch.one_shot = true
    batch.amount = n
    batch.amount_ratio = 1.0
    batch.explosiveness = 1.0
    batch.process_material = p.process_material
    batch.material_override = p.material_override
    add_child(batch, false, Node.INTERNAL_MODE_BACK)
    batch.finished.connect(_finish_batch.bind(p, batch, n))
    batch.emitting = true

func _finish_batch(p: GPUParticles3D, batch: GPUParticles3D, count: int) -> void:
    if is_instance_valid(p): p.set_meta("burst_slots", int(p.get_meta("burst_slots", 0)) - count)
    batch.queue_free()

func trigger_burst() -> void:
    for child in get_children():
        var p := child as GPUParticles3D
        if p != null:
            var trig := int(p.get_meta("trigger_count"))
            if trig > 0: _burst(p, trig)

func _window(start: float, stop: float) -> void:
    for child in get_children():
        var p := child as GPUParticles3D
        if p == null: continue
        var times: PackedFloat32Array = p.get_meta("bursts")
        for i in range(0, times.size(), 2):
            if times[i] > start and times[i] <= stop: _burst(p, int(times[i+1]))
        var first := float(p.get_meta("delay"))
        var last := float(p.get_meta("end"))
        var rate := float(p.get_meta("rate")) * emission_rate_multiplier
        var slots := int(p.get_meta("capacity")) - int(p.get_meta("burst_slots", 0))
        p.amount_ratio = clampf(minf(slots, rate * p.lifetime) / p.amount, 0.0, 1.0)
        p.emitting = slots > 0 and rate > 0 and stop >= first and stop < last

func _process(delta: float) -> void:
    var start := -0.001 if first_frame else elapsed
    first_frame = false
    if start >= duration and not loop_playback: return
    elapsed += delta
    while loop_playback and elapsed >= duration:
        _window(start, duration)
        elapsed -= duration
        start = -0.001
    _window(start, minf(elapsed, duration))
