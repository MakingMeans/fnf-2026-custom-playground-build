#pragma header

uniform bool darken;
uniform float a;

void main() {
	// Get the texture to apply to.
	vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);

    if (darken && color.r < 0.9) {
        color.r *= 0.6;
        color.g *= 0.5;
        color.b *= 0.5;
    }

    if (color.a > 0.0)
        color.a = a;

  	// Return the value.
	gl_FragColor = color;
}