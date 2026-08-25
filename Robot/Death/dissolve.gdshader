shader_type spatial;

render_mode blend_mix, depth_draw_opaque, cull_back;


// Appearance

uniform vec4 albedo_color : source_color = vec4(1.0);

uniform sampler2D albedo_texture :
	source_color,
	filter_linear_mipmap,
	repeat_enable;

uniform float roughness :
	hint_range(0.0, 1.0) = 0.8;

uniform float metallic :
	hint_range(0.0, 1.0) = 0.0;


// Dissolve

instance uniform float dissolve_progress :
	hint_range(0.0, 1.0) = 0.0;

uniform float noise_scale :
	hint_range(0.1, 30.0) = 5.0;

uniform float noise_detail :
	hint_range(0.0, 1.0) = 0.5;

uniform float edge_width :
	hint_range(0.001, 0.3) = 0.08;

uniform vec4 edge_color : source_color =
	vec4(0.0, 0.65, 1.0, 1.0);

uniform float edge_emission_strength :
	hint_range(0.0, 20.0) = 6.0;


varying vec3 local_dissolve_position;


void vertex() {
	local_dissolve_position = VERTEX;
}


// Procedural noise

float random_value(vec3 position) {
	return fract(
		sin(
			dot(
				position,
				vec3(12.9898, 78.233, 45.164)
			)
		) * 43758.5453
	);
}


float value_noise(vec3 position) {
	vec3 cell = floor(position);
	vec3 fraction = fract(position);

	fraction = (
		fraction
		* fraction
		* (3.0 - 2.0 * fraction)
	);

	float corner_000 = random_value(
		cell
	);

	float corner_100 = random_value(
		cell + vec3(1.0, 0.0, 0.0)
	);

	float corner_010 = random_value(
		cell + vec3(0.0, 1.0, 0.0)
	);

	float corner_110 = random_value(
		cell + vec3(1.0, 1.0, 0.0)
	);

	float corner_001 = random_value(
		cell + vec3(0.0, 0.0, 1.0)
	);

	float corner_101 = random_value(
		cell + vec3(1.0, 0.0, 1.0)
	);

	float corner_011 = random_value(
		cell + vec3(0.0, 1.0, 1.0)
	);

	float corner_111 = random_value(
		cell + vec3(1.0, 1.0, 1.0)
	);

	float bottom_0 = mix(
		corner_000,
		corner_100,
		fraction.x
	);

	float bottom_1 = mix(
		corner_010,
		corner_110,
		fraction.x
	);

	float bottom = mix(
		bottom_0,
		bottom_1,
		fraction.y
	);

	float top_0 = mix(
		corner_001,
		corner_101,
		fraction.x
	);

	float top_1 = mix(
		corner_011,
		corner_111,
		fraction.x
	);

	float top = mix(
		top_0,
		top_1,
		fraction.y
	);

	return mix(
		bottom,
		top,
		fraction.z
	);
}


float dissolve_noise(vec3 position) {
	float first_layer = value_noise(
		position * noise_scale
	);

	float second_layer = value_noise(
		position * noise_scale * 2.1
		+ vec3(13.7)
	);

	return mix(
		first_layer,
		(first_layer + second_layer) * 0.5,
		noise_detail
	);
}


void fragment() {
	vec4 texture_color = texture(
		albedo_texture,
		UV
	);

	vec4 final_albedo = (
		albedo_color
		* texture_color
	);

	float noise_value = dissolve_noise(
		local_dissolve_position
	);

	// Extending the threshold range ensures that:
	// 0.0 is completely visible.
	// 1.0 is completely dissolved.

	float threshold = mix(
		-edge_width,
		1.0 + edge_width,
		dissolve_progress
	);

	if (noise_value < threshold) {
		discard;
	}

	float edge_mask = 1.0 - smoothstep(
		threshold,
		threshold + edge_width,
		noise_value
	);

	ALBEDO = mix(
		final_albedo.rgb,
		edge_color.rgb,
		edge_mask
	);

	EMISSION = (
		edge_color.rgb
		* edge_emission_strength
		* edge_mask
	);

	ROUGHNESS = roughness;
	METALLIC = metallic;
}