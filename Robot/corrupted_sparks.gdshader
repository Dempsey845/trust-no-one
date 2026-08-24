shader_type spatial;

render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(
	1.0,
	0.65,
	0.55,
	1.0
);

uniform vec4 glow_color : source_color = vec4(
	1.0,
	0.0,
	0.0,
	1.0
);

uniform float mesh_height = 2.5;
uniform float zigzag_strength = 0.3;
uniform float zigzag_segments = 8.0;
uniform float zigzag_speed = 18.0;
uniform float emission_strength = 14.0;
uniform float flicker_speed = 30.0;
uniform float pulse_strength = 0.25;


float random_value(float value) {
	return fract(
		sin(value * 91.3458) * 47453.5453
	);
}


float smooth_random(
	float point_index,
	float seed
) {
	float animation_position = TIME * zigzag_speed;
	float current_frame = floor(animation_position);
	float frame_progress = fract(animation_position);

	frame_progress = smoothstep(
		0.0,
		1.0,
		frame_progress
	);

	float current_value = random_value(
		point_index
		+ current_frame * 17.31
		+ seed
	);

	float next_value = random_value(
		point_index
		+ (current_frame + 1.0) * 17.31
		+ seed
	);

	return mix(
		current_value,
		next_value,
		frame_progress
	);
}


vec2 get_zigzag_offset(
	float normalized_height,
	float seed
) {
	float segment_position = (
		normalized_height * zigzag_segments
	);

	float segment_index = floor(segment_position);
	float segment_progress = fract(segment_position);

	vec2 first_offset = vec2(
		smooth_random(
			segment_index,
			seed + 7.13
		),
		smooth_random(
			segment_index,
			seed + 31.71
		)
	);

	vec2 second_offset = vec2(
		smooth_random(
			segment_index + 1.0,
			seed + 7.13
		),
		smooth_random(
			segment_index + 1.0,
			seed + 31.71
		)
	);

	first_offset = first_offset * 2.0 - 1.0;
	second_offset = second_offset * 2.0 - 1.0;

	return mix(
		first_offset,
		second_offset,
		segment_progress
	) * zigzag_strength;
}


void vertex() {
	float normalized_height = clamp(
		(VERTEX.y / mesh_height) + 0.5,
		0.0,
		1.0
	);

	// Gives particles slightly different bolt shapes.
	float instance_seed = (
		INSTANCE_CUSTOM.x * 73.17
		+ INSTANCE_CUSTOM.y * 41.93
		+ INSTANCE_CUSTOM.z * 19.37
	);

	vec2 zigzag_offset = get_zigzag_offset(
		normalized_height,
		instance_seed
	);

	VERTEX.x += zigzag_offset.x;
	VERTEX.z += zigzag_offset.y;

	float pulse = 1.0 + sin(
		TIME * flicker_speed
		+ normalized_height * 16.0
		+ instance_seed
	) * pulse_strength;

	VERTEX.xz *= pulse;
}


void fragment() {
	float rapid_flicker = random_value(
		floor(TIME * flicker_speed)
	);

	rapid_flicker = mix(
		0.65,
		1.0,
		rapid_flicker
	);

	float fresnel = pow(
		1.0 - max(
			dot(
				normalize(NORMAL),
				normalize(VIEW)
			),
			0.0
		),
		1.5
	);

	vec3 final_color = mix(
		core_color.rgb,
		glow_color.rgb,
		fresnel
	);

	ALBEDO = final_color;

	EMISSION = final_color * (
		emission_strength
		* rapid_flicker
		* mix(1.0, 1.5, fresnel)
	);
}