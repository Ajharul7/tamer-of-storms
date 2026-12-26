shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D main_tex : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool main_is_noise = false;
uniform bool solid_surface = false;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform vec4 secondary_color : source_color = vec4(1.0);
uniform float intensity = 1.0;
uniform float lifetime = 1.0;
uniform float soft_particle_fade = 0.0;
uniform sampler2D emission_curve : hint_default_black;
uniform int facing = 0; // camera, velocity, floor, mesh or ribbon
uniform float stretch_factor = 0.0;
uniform vec3 mesh_scale = vec3(1.0);
uniform vec3 mesh_rotation = vec3(0.0); // radians
varying vec2 timing; // normalized life, age in seconds
varying float frame_offset;
varying vec3 axis_x;
varying vec3 axis_y;

// Older versions without renderer defines use the same depth-free fallback.
#ifdef CURRENT_RENDERER
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
#define RF_DEPTH
#endif
#endif
#ifdef RF_DEPTH
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
#endif

vec4 tinted_sample(vec4 texel, vec4 tint, bool fresnel) {
    if (!main_is_noise) { return texel * tint; }
    if (solid_surface) { return vec4(tint.rgb * mix(0.76, 1.10, texel.r), tint.a); }
    if (fresnel) { return vec4(tint.rgb * mix(0.75, 1.08, texel.r), tint.a * texel.a); }
    return vec4(tint.rgb * mix(0.45, 1.0, texel.r), tint.a * texel.a * smoothstep(0.06, 0.84, texel.r));
}

vec3 particle_light(vec3 base, vec3 tint, vec3 normal, vec3 view, mat3 world_to_view, float emission) {
    if (facing != 3) { return base * (1.0 + emission); }
    vec3 n = normalize(normal);
    vec3 key = normalize(world_to_view * vec3(-0.55, 0.75, 0.45));
    float ndl = clamp(dot(n, key) * 0.55 + 0.45, 0.0, 1.0);
    if (!solid_surface) { return base * (0.65 + 0.35 * ndl + emission); }
    vec3 fill = normalize(world_to_view * vec3(0.75, 0.25, -0.6));
    float ndv = clamp(abs(dot(n, view)), 0.0, 1.0);
    float spec = pow(max(dot(n, normalize(key + view)), 0.0), 32.0) * 0.32;
    float rim = pow(1.0 - ndv, 3.0) * 0.16;
    float albedo_lum = max(base.r, max(base.g, base.b));
    float spec_mask = smoothstep(0.03, 0.16, albedo_lum);
    return base * (vec3(0.24, 0.21, 0.31) + vec3(1.06, 0.99, 0.92) * ndl * 0.85 +
                   vec3(0.45, 0.56, 0.75) * max(dot(n, fill), 0.0) * 0.35 + emission) +
           (vec3(1.0, 0.97, 0.94) * spec + tint * rim) * spec_mask;
}

void vertex() {
    timing = vec2(clamp(INSTANCE_CUSTOM.y / max(INSTANCE_CUSTOM.w, 0.001), 0.0, 1.0),
                  INSTANCE_CUSTOM.y * lifetime);
    frame_offset = INSTANCE_CUSTOM.z;
    axis_x = normalize(INV_VIEW_MATRIX[0].xyz);
    axis_y = normalize(INV_VIEW_MATRIX[1].xyz);
    if (facing < 2) {
        vec2 scale_xy = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
        vec2 along = vec2(-sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x));
        if (facing == 1) {
            vec2 velocity_axis = (VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xy;
            if (length(velocity_axis) > 0.0001) { along = normalize(velocity_axis); }
            scale_xy.y *= 1.0 + stretch_factor;
        }
        vec2 across = vec2(along.y, -along.x);
        vec3 x = axis_x * across.x + axis_y * across.y;
        vec3 y = axis_x * along.x + axis_y * along.y;
        axis_x = x; axis_y = y;
        MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * scale_xy.x, 0.0),
            vec4(y * scale_xy.y, 0.0), vec4(cross(x,y), 0.0), MODEL_MATRIX[3]);
    } else if (facing == 2) {
        VERTEX = vec3(VERTEX.x, 0.0, -VERTEX.y);
        NORMAL = vec3(0.0, 1.0, 0.0);
    } else if (facing == 3) {
        vec3 c = cos(mesh_rotation), s = sin(mesh_rotation);
        mat3 rot = mat3(vec3(c.y*c.z, c.y*s.z, -s.y),
            vec3(s.x*s.y*c.z-c.x*s.z, s.x*s.y*s.z+c.x*c.z, s.x*c.y),
            vec3(c.x*s.y*c.z+s.x*s.z, c.x*s.y*s.z-s.x*c.z, c.x*c.y));
        VERTEX = rot * (VERTEX * mesh_scale);
        NORMAL = normalize(rot * (NORMAL / max(abs(mesh_scale), vec3(0.001))));
        axis_x = normalize(MODEL_MATRIX[0].xyz);
        axis_y = normalize(MODEL_MATRIX[1].xyz);
    }
}

uniform int h_frames = 1;
uniform int v_frames = 1;
uniform float fps = 0.0;
uniform bool sync_to_life = true;
uniform bool loop_frames = true;
uniform bool random_start_frame = false;
vec3 frame_pair() {
    float n = float(h_frames * v_frames);
    float cursor = sync_to_life ? timing.x * (loop_frames ? n : n - 1.0) : timing.y * fps;
    if (random_start_frame) { cursor += floor(frame_offset * n); }
    cursor = loop_frames ? mod(cursor, n) : clamp(cursor, 0.0, n - 1.0);
    float a = floor(cursor);
    return vec3(a, loop_frames ? mod(a + 1.0, n) : min(a + 1.0, n - 1.0), fract(cursor));
}
vec2 atlas_uv(float frame, vec2 uv) {
    vec2 grid = vec2(float(h_frames), float(v_frames));
    vec2 pad = min(vec2(0.49), 0.5 * grid / vec2(textureSize(main_tex, 0)));
    return (vec2(mod(frame, grid.x), floor(frame/grid.x)) + clamp(uv, pad, 1.0-pad)) / grid;
}
vec4 main_frames(vec2 uv, bool scroll) {
    if (h_frames == 1 && v_frames == 1) { return texture(main_tex, uv); }
    vec3 frames = frame_pair();
    vec2 cell_uv = scroll ? fract(uv) : uv;
    return mix(texture(main_tex, atlas_uv(frames.x, cell_uv)), texture(main_tex, atlas_uv(frames.y, cell_uv)), frames.z);
}

uniform bool use_erosion = false;
uniform sampler2D noise_tex : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D erosion_curve : hint_default_black;
uniform float erosion_edge_width = 0.06;
uniform vec4 erosion_edge_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float erosion_edge_intensity = 1.0;
uniform vec2 uv_scroll = vec2(0.0);
uniform vec2 uv_tile = vec2(1.0);
void erode(vec2 uv, inout vec4 pixel) {
    if (use_erosion) {
        float d = texture(noise_tex, uv).r - texture(erosion_curve, vec2(timing.x, 0.5)).r;
        float feather = max(max(erosion_edge_width * 1.25, 0.08), fwidth(d) * 2.0);
        float dissolve = smoothstep(-feather * 0.35, feather, d);
        float rim = smoothstep(-feather * 0.35, 0.02, d) *
                    (1.0 - smoothstep(0.0, max(erosion_edge_width * 1.85, 0.05), d));
        pixel.a *= dissolve;
        pixel.rgb += erosion_edge_color.rgb * erosion_edge_intensity * rim * dissolve;
    }
}

uniform bool use_mvec = false;
uniform sampler2D mvec_tex : repeat_disable, filter_linear;
uniform float flow_strength = 1.0;
void fragment() {
    vec3 frames = frame_pair();
    vec2 flow = vec2(0.0);
    if (use_mvec) {
        flow = (texture(mvec_tex, atlas_uv(frames.x, UV)).rg * 255.0 - 128.0) / 127.0;
        flow *= vec2(0.125, -0.125) * flow_strength;
    }
    vec4 pixel = mix(texture(main_tex, atlas_uv(frames.x, UV - flow * frames.z)),
                     texture(main_tex, atlas_uv(frames.y, UV + flow * (1.0 - frames.z))), frames.z);
    vec4 tint = tint_color * COLOR;
    pixel = tinted_sample(pixel, tint, false);
    pixel.rgb = particle_light(pixel.rgb, tint.rgb, NORMAL, normalize(VIEW), mat3(VIEW_MATRIX),
                               texture(emission_curve, vec2(timing.x, 0.5)).r);
    erode(UV * uv_tile + timing.y * uv_scroll, pixel);

#ifdef RF_DEPTH
    if (soft_particle_fade > 0.0 && facing != 2) {
        float depth = texture(scene_depth, SCREEN_UV).r;
        vec4 scene = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
        pixel.a *= clamp((VERTEX.z - scene.z / scene.w) / soft_particle_fade, 0.0, 1.0);
    }
#endif
    ALBEDO = pixel.rgb * intensity;
    ALPHA = pixel.a;
#ifdef RF_CUTOUT
    ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
}
