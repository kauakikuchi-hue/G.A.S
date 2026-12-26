shader_type spatial;
render_mode cull_back;

// Parede e objetos do bunker. O que fica entre a câmera e o agente some em pontilhado.
// Um lugar por jogador; só os `agent_count` primeiros valem.
uniform vec3 agent_pos[5];
uniform int agent_count = 0;
uniform vec3 to_camera = vec3(0.579, 0.574, 0.579);
uniform vec4 color : source_color = vec4(0.45, 0.45, 0.47, 1.0);
uniform vec4 top_color : source_color = vec4(0.6, 0.6, 0.62, 1.0);
uniform vec4 band_color : source_color = vec4(0.2, 0.3, 0.35, 1.0);
uniform vec4 flesh_color : source_color = vec4(0.3, 0.13, 0.12, 1.0);
uniform float grime = 0.2;
uniform float flesh = 0.0;
// 1 = objeto com textura do Kenney, puxada para a cor do andar.
uniform float textured = 0.0;
uniform sampler2D colormap : source_color, filter_nearest;
uniform sampler2D noise : repeat_enable;
// Material de verdade: cinza médio = não muda a cor do andar.
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D top_skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D flesh_skin : source_color, repeat_enable, filter_linear_mipmap;
uniform float skin_size = 3.0;
uniform float cut_radius = 2.6;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float hide = 0.0;
	for (int i = 0; i < agent_count; i++) {
		vec3 rel = world_pos - (agent_pos[i] + vec3(0.0, 0.7, 0.0));
		float ahead = dot(rel, to_camera);
		float off = length(rel - to_camera * ahead);
		hide = max(hide, step(0.9, ahead) * smoothstep(cut_radius, cut_radius * 0.6, off));
	}
	hide *= step(0.35, world_pos.y);
	vec2 cell = mod(floor(FRAGCOORD.xy), 4.0);
	float dither = fract((cell.x * 5.0 + cell.y * 7.0 + cell.x * cell.y * 3.0) / 16.0);
	if (hide * 0.92 > dither) {
		discard;
	}
	vec2 flat_uv = abs(world_normal.y) > 0.5
		? world_pos.xz
		: vec2(world_pos.x + world_pos.z, world_pos.y * 1.6);
	float n = texture(noise, flat_uv * 0.13).r;
	float fine = texture(noise, flat_uv * 0.55).r;
	vec3 base = color.rgb;
	if (textured > 0.5) {
		vec3 raw = texture(colormap, UV).rgb;
		float grey = dot(raw, vec3(0.3, 0.55, 0.15));
		base = mix(color.rgb * (0.45 + grey * 0.9), band_color.rgb, step(0.25, raw.r - raw.b) * 0.8);
	} else {
		base = mix(base, top_color.rgb, step(0.5, world_normal.y));
		float band = step(0.62, world_pos.y) * step(world_pos.y, 0.8);
		base = mix(base, band_color.rgb, band * step(world_normal.y, 0.5));
		vec2 side = vec2(world_pos.x + world_pos.z, -world_pos.y) / skin_size;
		float worn = world_normal.y > 0.5
			? texture(top_skin, world_pos.xz / 4.0).r
			: texture(skin, side).r;
		base *= worn * 2.0;
	}
	float low = 1.0 - clamp(world_pos.y, 0.0, 1.0);
	float dirt = smoothstep(0.75 - grime, 0.95 - grime * 0.6, n * 0.7 + fine * 0.3 + low * 0.15);
	base *= 1.0 - dirt * 0.45;
	// A carne sobe do rodapé e quase não chega ao topo; a borda segue o músculo e suja em volta.
	vec3 meat = texture(flesh_skin, flat_uv / vec2(3.4, 5.4)).rgb;
	float mass = textureLod(noise, flat_uv * 0.075, 2.0).r + dot(meat, vec3(0.5));
	mass += world_normal.y > 0.5 ? -0.16 : low * 0.34 - 0.1;
	float line = 1.1 - flesh * 0.62;
	float grown = step(0.01, flesh) * smoothstep(line, line + 0.05, mass);
	base *= 1.0 - step(0.01, flesh) * smoothstep(line - 0.2, line, mass) * 0.55;
	base = mix(base, meat * flesh_color.rgb * mix(1.6, 3.6, smoothstep(line, line + 0.3, mass)), grown);
	ALBEDO = base;
	ROUGHNESS = mix(0.9, 0.35, grown);
	SPECULAR = 0.3;
}
