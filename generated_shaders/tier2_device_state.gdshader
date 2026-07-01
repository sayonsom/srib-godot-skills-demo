// tier2_device_state.gdshader
// SRIB Tier 2 — State overlay shader for SmartThings device meshes.
//
// Built by srib-view across three tickets, in order:
//   SRIB-001  on/off warm glow   -> emissive_value, on_color, off_color, emissive_gain
//   SRIB-005  breathing pulse     -> pulse_phase, pulse_gain
//   SRIB-006  water leak alert    -> alert_phase, alert_color
//
// This shader is a pure renderer of state. It computes NOTHING about *when* to
// glow, pulse, or flash — every animated uniform is driven each frame by the
// model layer (scripts/model/device_visual_model.gd) via the integration layer
// (scripts/integration/device_shader_controller.gd -> set_shader_parameter).
//
// Mobile GPU rules honoured (Android GLES3 / Vulkan Mobile):
//   - mediump on the scalar state floats (cheap ALU, plenty of range for 0..1)
//   - no `discard`, no dynamic loops, no dynamic array indexing
//   - all blending done with `mix` (single-instruction on Mali/Adreno)

shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// --- SRIB-001: on/off warm glow -------------------------------------------
uniform vec4 on_color : source_color = vec4(1.0, 0.86, 0.62, 1.0);   // warm white
uniform vec4 off_color : source_color = vec4(0.18, 0.18, 0.20, 1.0); // dim grey
uniform mediump float emissive_value : hint_range(0.0, 1.0) = 0.0;   // eased on/off (SRIB-002)
uniform mediump float emissive_gain : hint_range(0.0, 5.0) = 2.0;    // glow brightness at value 1

// --- SRIB-005: breathing pulse for active devices -------------------------
uniform mediump float pulse_phase : hint_range(0.0, 1.0) = 0.0;      // sine phase (SRIB-004)
uniform mediump float pulse_gain : hint_range(0.0, 3.0) = 0.6;       // pulse contribution

// --- SRIB-006: water leak alert -------------------------------------------
uniform mediump float alert_phase : hint_range(0.0, 1.0) = 0.0;      // urgent flash (SRIB-007)
uniform vec4 alert_color : source_color = vec4(1.0, 0.15, 0.10, 1.0); // emergency red

// --- surface tuning (Tier 1-ish base look so the mesh reads as a fixture) --
uniform mediump float base_roughness : hint_range(0.0, 1.0) = 0.55;
uniform mediump float base_metallic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// SRIB-001 — base on/off appearance.
	vec3 albedo = mix(off_color.rgb, on_color.rgb, emissive_value);
	vec3 emission = on_color.rgb * emissive_value * emissive_gain;

	// SRIB-005 — breathing pulse, gated by emissive_value so an OFF device
	// never breathes (pulse only modulates a lit fixture).
	emission += on_color.rgb * emissive_value * (pulse_phase * pulse_gain);

	// SRIB-006 — leak alert overrides everything, and must be visible even when
	// the fixture power is OFF (a leak matters regardless of on/off state).
	albedo = mix(albedo, alert_color.rgb, alert_phase);
	emission = mix(emission, alert_color.rgb * 3.0, alert_phase);

	ALBEDO = albedo;
	EMISSION = emission;
	ROUGHNESS = base_roughness;
	METALLIC = base_metallic;
}
