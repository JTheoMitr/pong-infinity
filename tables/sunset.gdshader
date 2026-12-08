
shader_type canvas_item;
render_mode unshaded;

uniform float cycle_duration : hint_range(20.0, 180.0, 1.0) = 60.0;
uniform float cloud_speed : hint_range(0.0, 0.1, 0.001) = 0.015;
uniform float cloud_opacity : hint_range(0.0, 1.0) = 0.35;

// Sun and moon settings.
uniform float celestial_x : hint_range(0.0, 1.0) = 0.5;
uniform float celestial_highest_y : hint_range(0.0, 1.0) = 0.25;
uniform float celestial_horizon_y : hint_range(1.0, 2.0) = 1.28;

uniform float sun_radius : hint_range(0.01, 0.9) = 0.26;
uniform float moon_radius : hint_range(0.01, 0.9) = 0.26;

uniform vec4 sun_color : source_color = vec4(0.90, 0.30, 0.22, 1.0);
uniform vec4 moon_color : source_color = vec4(0.82, 0.87, 1.0, 1.0);

uniform vec4 day_top : source_color = vec4(0.13, 0.16, 0.08, 1.0);
uniform vec4 day_bottom : source_color = vec4(0.34, 0.38, 0.23, 1.0);

uniform vec4 sunset_top : source_color = vec4(0.40, 0.26, 0.65, 1.0);
uniform vec4 sunset_bottom : source_color = vec4(0.98, 0.43, 0.55, 1.0);

uniform vec4 night_top : source_color = vec4(0.035, 0.018, 0.12, 1.0);
uniform vec4 night_bottom : source_color = vec4(0.19, 0.08, 0.32, 1.0);

// ==========================================
// MOON SURFACE SETTINGS
// ==========================================

uniform vec4 moon_crater_color : source_color = vec4(0.38, 0.43, 0.58, 1.0);

uniform float moon_crater_intensity : hint_range(0.0, 1.0) = 0.20;
uniform float moon_crater_scale : hint_range(0.2, 2.0) = 1.0;
uniform float moon_crater_rim_strength : hint_range(0.0, 1.0) = 0.15;

// ==========================================
// SUN SURFACE SETTINGS
// ==========================================

uniform vec4 sun_wave_color : source_color = vec4(0.55, 0.08, 0.12, 1.0);
uniform float sun_wave_count : hint_range(1.0, 20.0, 1.0) = 8.0;
uniform float sun_wave_speed : hint_range(0.0, 3.0, 0.05) = 0.4;
uniform float sun_wave_intensity : hint_range(0.0, 1.0) = 0.30;
uniform float sun_wave_distortion : hint_range(0.0, 0.15, 0.005) = 0.025;
uniform float sun_wave_width : hint_range(0.01, 0.5) = 0.22;


float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 345.45));
    p += dot(p, p + 34.345);
    return fract(p.x * p.y);
}

float noise2d(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    f = f * f * (3.0 - 2.0 * f);

    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));

    return mix(
        mix(a, b, f.x),
        mix(c, d, f.x),
        f.y
    );
}

float clouds(vec2 uv, float time) {
    // Drift across the screen in UV coordinates.
    // 0.01 = 1% of screen width per second.
    vec2 moving_uv = uv;
    moving_uv.x += time * cloud_speed;

    vec2 p = moving_uv * vec2(4.0, 6.0);

    // Warp coordinates to hide the underlying noise grid.
    vec2 warp = vec2(
        noise2d(p * 0.45 + vec2(12.7, 4.3)),
        noise2d(p * 0.45 + vec2(3.1, 19.8))
    );

    p += (warp - 0.5) * 1.8;

    float n = noise2d(p) * 0.50;
    n += noise2d(p * 2.03 + 7.3) * 0.30;
    n += noise2d(p * 4.07 + 13.1) * 0.20;

    return smoothstep(0.62, 0.76, n);
}

// ==========================================
// INDIVIDUAL MOON CRATER
// ==========================================

vec3 draw_moon_crater(
    vec2 p,
    vec2 center,
    float radius,
    vec3 surface
) {
    radius *= moon_crater_scale;

    vec2 offset = p - center;
    float d = length(offset);

    // Skip pixels outside the crater.
    if (d > radius * 1.15) {
        return surface;
    }

    // Soft, darker crater interior.
    float interior = 1.0 - smoothstep(
        radius * 0.78,
        radius,
        d
    );

    surface = mix(
        surface,
        moon_crater_color.rgb,
        interior * moon_crater_intensity
    );

    // Soft rim around the crater.
    float rim = 1.0 - smoothstep(
        radius * 0.04,
        radius * 0.14,
        abs(d - radius)
    );

    // Directional lighting creates subtle depth.
    vec2 light_direction = normalize(
        vec2(-0.6, -0.8)
    );

    vec2 normal_direction =
        offset / max(d, 0.0001);

    float lighting = dot(
        normal_direction,
        light_direction
    );

    float highlight = max(lighting, 0.0);
    float shadow = max(-lighting, 0.0);

    surface = mix(
        surface,
        vec3(1.0),
        rim * highlight * moon_crater_rim_strength
    );

    surface = mix(
        surface,
        moon_crater_color.rgb,
        rim * shadow * moon_crater_rim_strength
    );

    return surface;
}

// ==========================================
// MOON SURFACE
// ==========================================

vec3 draw_moon_surface(vec2 p) {

    vec3 surface = moon_color.rgb;

    surface = draw_moon_crater(
        p, vec2(-0.38, -0.40), 0.24, surface
    );

    surface = draw_moon_crater(
        p, vec2(0.35, -0.50), 0.14, surface
    );

    surface = draw_moon_crater(
        p, vec2(0.45, 0.21), 0.28, surface
    );

    surface = draw_moon_crater(
        p, vec2(-0.46, 0.38), 0.16, surface
    );

    surface = draw_moon_crater(
        p, vec2(-0.05, 0.08), 0.11, surface
    );

    surface = draw_moon_crater(
        p, vec2(0.08, 0.66), 0.18, surface
    );

    surface = draw_moon_crater(
        p, vec2(-0.80, -0.04), 0.10, surface
    );

    surface = draw_moon_crater(
        p, vec2(0.69, -0.21), 0.085, surface
    );

    surface = draw_moon_crater(
        p, vec2(-0.11, -0.74), 0.085, surface
    );

    return surface;
}

// ==========================================
// ANIMATED SUN SURFACE
// ==========================================

vec3 draw_sun_surface(vec2 p, float time) {

    // Convert vertical coordinates to 0–1.
    float vertical_position = p.y * 0.5 + 0.5;

    // Gentle horizontal heat distortion.
    float distortion = sin(
        p.x * 5.0 + time * 0.8
    ) * sun_wave_distortion;

    distortion += sin(
        p.x * 11.0 - time * 0.45
    ) * sun_wave_distortion * 0.35;

    // Repeating bands drifting upward.
    float wave_phase = (
        vertical_position + distortion
    ) * sun_wave_count;

    wave_phase += time * sun_wave_speed;

    float wave = 0.5 + 0.5 * cos(
        wave_phase * 6.2831853
    );

    // Soft heat-wave lines.
    float band = smoothstep(
        1.0 - sun_wave_width,
        1.0,
        wave
    );

    // Gradual variation in band brightness.
    float variation = 0.75 + 0.25 * sin(
        p.y * 8.0 + time * 0.6
    );

    band *= variation;

    // Blend the heat waves into the solar surface.
    vec3 surface = mix(
        sun_color.rgb,
        sun_wave_color.rgb,
        band * sun_wave_intensity
    );

    return surface;
}

void fragment() {
    vec2 uv = UV;

    // 0 = day, 0.5 = night, 1 = day.
    float phase = mod(TIME, cycle_duration) / cycle_duration;
    float transition = 0.5 - 0.5 * cos(phase * 6.2831853);

    vec3 top_color;
    vec3 bottom_color;

    if (transition < 0.5) {
        float t = smoothstep(0.0, 0.5, transition);

        top_color = mix(day_top.rgb, sunset_top.rgb, t);
        bottom_color = mix(day_bottom.rgb, sunset_bottom.rgb, t);
    } else {
        float t = smoothstep(0.5, 1.0, transition);

        top_color = mix(sunset_top.rgb, night_top.rgb, t);
        bottom_color = mix(sunset_bottom.rgb, night_bottom.rgb, t);
    }

    vec3 sky = mix(top_color, bottom_color, uv.y);

    // Clouds drift slowly across the sky.
    float cloud = clouds(uv, TIME);

    vec3 cloud_color = mix(
        vec3(1.0),
        vec3(0.60, 0.43, 0.68),
        transition
    );

    sky = mix(
        sky,
        cloud_color,
        cloud * cloud_opacity
    );
// ==========================================
// SUNRISE, SUNSET, MOONRISE AND MOONSET
// ==========================================

// Opposite celestial phases synchronized
// with the existing day/night cycle.
float sun_altitude = cos(phase * 6.2831853);
float moon_altitude = -sun_altitude;

float travel_distance =
    celestial_horizon_y - celestial_highest_y;

// Calculate independent vertical positions.
float sun_y = celestial_horizon_y
    - sun_altitude * travel_distance;

float moon_y = celestial_horizon_y
    - moon_altitude * travel_distance;

// Both celestial bodies are horizontally centered.
vec2 sun_position = vec2(celestial_x, sun_y);
vec2 moon_position = vec2(celestial_x, moon_y);

// Correct for the table's aspect ratio.
vec2 aspect_correction = vec2(
    1152.0 / 648.0,
    1.0
);

// Sun.
float sun_distance = length(
    (uv - sun_position) * aspect_correction
);

float sun_mask = 1.0 - smoothstep(
    sun_radius,
    sun_radius + 0.008,
    sun_distance
);

// Moon.
float moon_distance = length(
    (uv - moon_position) * aspect_correction
);

float moon_mask = 1.0 - smoothstep(
    moon_radius,
    moon_radius + 0.008,
    moon_distance
);

// Render both celestial bodies.
// ==========================================
// RENDER DETAILED CELESTIAL SURFACES
// ==========================================

// Only calculate solar details inside the sun.
if (sun_mask > 0.0) {

    vec2 sun_local = (
        (uv - sun_position) * aspect_correction
    ) / max(sun_radius, 0.001);

    vec3 sun_surface = draw_sun_surface(
        sun_local,
        TIME
    );

    sky = mix(
        sky,
        sun_surface,
        sun_mask
    );
}

// Only calculate lunar details inside the moon.
if (moon_mask > 0.0) {

    vec2 moon_local = (
        (uv - moon_position) * aspect_correction
    ) / max(moon_radius, 0.001);

    vec3 moon_surface = draw_moon_surface(
        moon_local
    );

    sky = mix(
        sky,
        moon_surface,
        moon_mask
    );
}

COLOR = vec4(sky, 1.0);
}
