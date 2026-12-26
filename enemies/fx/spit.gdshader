shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://systems/combat/fx/glow.gdshaderinc"

// Bola de gosma no ar: treme, tem miolo claro e casca escura, e deixa gotas atrás.
instance uniform float age = 0.0;

void vertex() {
	float lump = texture(noise, VERTEX.xz * 0.9 + vec2(age * 0.9, seed)).r - 0.5;
	lump += texture(noise, VERTEX.yx * 1.4 - vec2(seed, age * 1.3)).r - 0.5;
	VERTEX += NORMAL * lump * 0.22;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float skin = texture(noise, UV * vec2(0.5, 0.3) + vec2(age * 0.25, seed)).r;
	ALBEDO = heat(facing * facing * 0.62 + (skin - 0.5) * 0.5);
}
