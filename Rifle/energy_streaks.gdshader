shader_type spatial;

render_mode blend_add, unshaded, depth_draw_never, cull_disabled;

uniform vec4 inner_color : source_color =
	vec4(0.75, 1.0, 1.0, 1.0);

uniform vec4 outer_color : source_color =
	vec4(0.0, 0.35, 1.0, 1.0);

uniform float emission_strength = 7.0;

varying float particle_lifetime;

void vertex() {
	particle_lifetime = INSTANCE_CUSTOM.y;

	float lifetime_scale =
		sin(particle_lifetime * 3.14159265);

	VERTEX *= mix(
		0.35,
		1.0,
		lifetime_scale
	);
}

void fragment() {
	vec2 centred_uv = UV * 2.0 - 1.0;

	float horizontal_distance =
		abs(centred_uv.x);

	float vertical_distance =
		abs(centred_uv.y);

	float tapered_width =
		mix(
			0.7,
			0.08,
			vertical_distance
		);

	float streak_shape =
		1.0 - smoothstep(
			tapered_width * 0.25,
			tapered_width,
			horizontal_distance
		);

	float end_fade =
		1.0 - smoothstep(
			0.45,
			1.0,
			vertical_distance
		);

	float centre_glow =
		1.0 - smoothstep(
			0.0,
			0.5,
			horizontal_distance
		);

	float lifetime_fade =
		1.0 - particle_lifetime;

	float alpha =
		streak_shape
		* end_fade
		* lifetime_fade;

	vec3 final_color = mix(
		outer_color.rgb,
		inner_color.rgb,
		centre_glow
	);

	ALBEDO = final_color;
	EMISSION = final_color * emission_strength;
	ALPHA = alpha;
}