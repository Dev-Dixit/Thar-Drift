shader_type canvas_item;
#include "common.gdshaderinc"
// Flat icons with the same soft edge as the world.
void vertex() {
	VERTEX += edge_dir(UV) * EDGE_PIXELS * pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
}
