shader_type sky;

uniform vec3 zenith_color : source_color =
	vec3(0.003, 0.007, 0.022);

uniform vec3 horizon_color : source_color =
	vec3(0.012, 0.065, 0.12);

uniform vec3 lower_sky_color : source_color =
	vec3(0.001, 0.003, 0.01);

uniform vec3 horizon_glow_color : source_color =
	vec3(0.0, 0.35, 0.75);

uniform float horizon_glow_strength :
	hint_range(0.0, 3.0) = 0.55;

uniform float horizon_glow_width :
	hint_range(1.0, 20.0) = 7.0;

uniform vec3 nebula_color : source_color =
	vec3(0.0, 0.18, 0.35);

uniform vec3 secondary_nebula_color : source_color =
	vec3(0.12, 0.02, 0.28);

uniform float nebula_strength :
	hint_range(0.0, 2.0) = 0.3;

uniform float nebula_scale :
	hint_range(0.5, 12.0) = 3.5;

uniform float nebula_softness :
	hint_range(0.05, 1.0) = 0.55;

uniform vec3 star_color : source_color =
	vec3(0.55, 0.88, 1.0);

uniform vec3 bright_star_color : source_color =
	vec3(0.85, 0.95, 1.0);

uniform float star_density :
	hint_range(0.9, 0.9999) = 0.995;

uniform float star_brightness :
	hint_range(0.0, 10.0) = 3.0;

uniform float star_scale :
	hint_range(50.0, 800.0) = 320.0;


float hash_3d(vec3 position) {
	position = fract(position * 0.1031);
	position += dot(
		position,
		position.yzx + 33.33
	);

	return fract(
		(position.x + position.y)
		* position.z
	);
}


vec2 hash_2d(vec2 position) {
	vec3 hashed_position = fract(
		vec3(position.xyx)
		* vec3(0.1031, 0.1030, 0.0973)
	);

	hashed_position += dot(
		hashed_position,
		hashed_position.yzx + 33.33
	);

	return fract(
		(hashed_position.xx + hashed_position.yz)
		* hashed_position.zy
	);
}


float value_noise_3d(vec3 position) {
	vec3 cell = floor(position);
	vec3 local_position = fract(position);

	local_position = (
		local_position
		* local_position
		* (3.0 - 2.0 * local_position)
	);

	float corner_000 = hash_3d(
		cell + vec3(0.0, 0.0, 0.0)
	);

	float corner_100 = hash_3d(
		cell + vec3(1.0, 0.0, 0.0)
	);

	float corner_010 = hash_3d(
		cell + vec3(0.0, 1.0, 0.0)
	);

	float corner_110 = hash_3d(
		cell + vec3(1.0, 1.0, 0.0)
	);

	float corner_001 = hash_3d(
		cell + vec3(0.0, 0.0, 1.0)
	);

	float corner_101 = hash_3d(
		cell + vec3(1.0, 0.0, 1.0)
	);

	float corner_011 = hash_3d(
		cell + vec3(0.0, 1.0, 1.0)
	);

	float corner_111 = hash_3d(
		cell + vec3(1.0, 1.0, 1.0)
	);

	float bottom_front = mix(
		corner_000,
		corner_100,
		local_position.x
	);

	float bottom_back = mix(
		corner_001,
		corner_101,
		local_position.x
	);

	float top_front = mix(
		corner_010,
		corner_110,
		local_position.x
	);

	float top_back = mix(
		corner_011,
		corner_111,
		local_position.x
	);

	float bottom = mix(
		bottom_front,
		bottom_back,
		local_position.z
	);

	float top = mix(
		top_front,
		top_back,
		local_position.z
	);

	return mix(
		bottom,
		top,
		local_position.y
	);
}


float fractal_noise_3d(vec3 position) {
	float result = 0.0;
	float amplitude = 0.5;
	float total_amplitude = 0.0;

	for (int index = 0; index < 5; index++) {
		result += (
			value_noise_3d(position)
			* amplitude
		);

		total_amplitude += amplitude;

		position = (
			position * 2.03
			+ vec3(7.4, 13.1, 5.7)
		);

		amplitude *= 0.5;
	}

	return result / total_amplitude;
}


float star_projection(
	vec2 coordinates,
	float grid_scale
) {
	vec2 grid_position =
		coordinates * grid_scale;

	vec2 cell = floor(grid_position);
	vec2 position_in_cell = fract(grid_position);

	vec2 random_position = hash_2d(
		cell + vec2(4.7, 9.2)
	);

	float random_brightness = hash_3d(
		vec3(cell, 17.3)
	);

	float existence = step(
		star_density,
		random_brightness
	);

	float distance_to_star = length(
		position_in_cell - random_position
	);

	float size_random = hash_3d(
		vec3(cell, 31.7)
	);

	float star_size = mix(
		0.025,
		0.12,
		pow(size_random, 10.0)
	);

	float star_shape = (
		1.0
		- smoothstep(
			star_size * 0.25,
			star_size,
			distance_to_star
		)
	);

	return (
		star_shape
		* existence
		* mix(0.5, 1.4, size_random)
	);
}


float spherical_stars(vec2 sky_coordinates) {
	vec2 star_coordinates = vec2(
		sky_coordinates.x * 2.0,
		sky_coordinates.y
	);

	return star_projection(
		star_coordinates,
		star_scale
	);
}


void sky() {
	vec3 direction = normalize(EYEDIR);

	float upper_gradient = smoothstep(
		-0.05,
		0.8,
		direction.y
	);

	float lower_gradient = smoothstep(
		0.1,
		-0.7,
		direction.y
	);

	vec3 final_color = mix(
		horizon_color,
		zenith_color,
		upper_gradient
	);

	final_color = mix(
		final_color,
		lower_sky_color,
		lower_gradient
	);

	float horizon_glow = exp(
		-abs(direction.y)
		* horizon_glow_width
	);

	final_color += (
		horizon_glow_color
		* horizon_glow
		* horizon_glow_strength
	);

	vec3 nebula_position = (
		direction
		* nebula_scale
	);

	float large_nebula = fractal_noise_3d(
		nebula_position
		+ vec3(4.1, 8.3, 2.7)
	);

	float small_nebula = fractal_noise_3d(
		nebula_position * 2.1
		+ vec3(12.7, 3.6, 9.2)
	);

	float nebula_noise = (
		large_nebula * 0.72
		+ small_nebula * 0.28
	);

	float nebula_lower_edge = (
		0.5
		- nebula_softness * 0.3
	);

	float nebula_upper_edge = (
		0.5
		+ nebula_softness * 0.45
	);

	float nebula_mask = smoothstep(
		nebula_lower_edge,
		nebula_upper_edge,
		nebula_noise
	);

	float nebula_height_mask = smoothstep(
		-0.3,
		0.3,
		direction.y
	);

	float nebula_variation = fractal_noise_3d(
		direction * 5.0
		+ vec3(18.2, 7.1, 13.6)
	);

	vec3 mixed_nebula_color = mix(
		nebula_color,
		secondary_nebula_color,
		smoothstep(
			0.35,
			0.7,
			nebula_variation
		)
	);

	final_color += (
		mixed_nebula_color
		* nebula_mask
		* nebula_height_mask
		* nebula_strength
	);

	float stars = spherical_stars(SKY_COORDS);

	float bright_star_mask = smoothstep(
		0.65,
		1.2,
		stars
	);

	vec3 final_star_color = mix(
		star_color,
		bright_star_color,
		bright_star_mask
	);

	float star_visibility = smoothstep(
		-0.4,
		0.15,
		direction.y
	);

	final_color += (
		final_star_color
		* stars
		* star_brightness
		* star_visibility
	);

	COLOR = final_color;
}