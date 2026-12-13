shader_type canvas_item;

// These drawings retain a partly transparent paper wash. Only the dense
// watercolor strokes should cover the board, including pale highlights.
uniform float cutoff;
void fragment() {
	COLOR.a = smoothstep(cutoff, 0.965, COLOR.a);
}
