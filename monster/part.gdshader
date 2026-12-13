
shader_type canvas_item;

uniform vec2 parent_part_world_pos;
uniform vec4 parent_part_color;

uniform vec4 part_color;
uniform vec4 modulate;

// Black protection
uniform float black_threshold : hint_range(0.0, 0.3) = 0.70;

varying vec2 vertex_world;
varying vec2 parent_part_vertex_space;

void vertex() {
    vertex_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    parent_part_vertex_space = (inverse(MODEL_MATRIX) * vec4(parent_part_world_pos, 0.0, 1.0)).xy;
}

void fragment() {
    // Get original texture color
    vec4 tex_color = texture(TEXTURE, UV);

    // Check original brightness
    float original_brightness = max(
        max(tex_color.r, tex_color.g),
        tex_color.b
    );

    // Preserve black and near-black pixels
    if (original_brightness <= black_threshold) {
        COLOR = vec4(tex_color.rgb, tex_color.a) * COLOR;
    }
    else {
        float dist = distance(vertex_world, parent_part_world_pos);

        float influence = 140.0;

        if (dist > influence) {
            dist = influence;
        }

        float norm = dist / influence;

        if (parent_part_color.a == 0.0) {
            vec4 base_color = vec4(part_color.xyz, COLOR.a);
            COLOR = vec4(mix(base_color, modulate, modulate.a).xyz, COLOR.a);
        }
        else {
            vec4 base_color = vec4(
                mix(parent_part_color.xyz, part_color.xyz, norm),
                COLOR.a
            );

            COLOR = vec4(
                mix(base_color, modulate, modulate.a).xyz,
                COLOR.a
            );
        }
    }
}
