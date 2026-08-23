shader_type spatial;

render_mode blend_add, unshaded, depth_draw_never, cull_disabled;

uniform vec4 centre_color : source_color =
	vec4(0.85, 1.0, 1.0, 1.0);

uniform vec4 edge_color : source_color =
	vec4(0.0, 0.45, 1.0, 1.0);

uniform float emission_strength = 12.0;

varying float particle_lifetime;

void vertex() {
	particle_lifetime = INSTANCE_CUSTOM.y;

	float pulse =
		sin(particle_lifetime * 3.14159265);

	VERTEX *= mix(
		0.45,
		1.3,
		pulse
	);
}

void fragment() {
	vec2 centred_uv = UV * 2.0 - 1.0;
	float distance_from_centre = length(centred_uv);

	float outer_circle =
		1.0 - smoothstep(
			0.25,
			1.0,
			distance_from_centre
		);

	float bright_centre =
		1.0 - smoothstep(
			0.0,
			0.4,
			distance_from_centre
		);

	float lifetime_fade =
		pow(
			1.0 - particle_lifetime,
			1.5
		);

	vec3 final_color = mix(
		edge_color.rgb,
		centre_color.rgb,
		bright_centre
	);

	ALBEDO = final_color;
	EMISSION = final_color * emission_strength;
	ALPHA = outer_circle * lifetime_fade;
}