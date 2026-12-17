#pragma header
uniform float iNumber;
uniform bool iMirror;
// Tamano de la vista de la camara en pixeles de la textura del filtro (0: toda la textura). OpenFL agranda esa textura
// un 25 % en cuanto la camara ocupa un poco mas (al girarse) y no la vuelve a encoger: sin esto las pantallas salen
// mas grandes que la vista y con franjas negras entre ellas.
uniform vec2 iView;

void main() {
    vec2 frac = vec2(1.0);
    if (iView.x > 0.0 && iView.y > 0.0) frac = min(iView / openfl_TextureSize, vec2(1.0));
    vec2 uv = openfl_TextureCoordv / frac;
    vec2 scaledUV = uv * iNumber;
    vec2 finalUV;

    if (iMirror) {
        finalUV.x = (mod(floor(scaledUV.x), 2.0) == 1.0) ? 1.0 - fract(scaledUV.x) : fract(scaledUV.x);
        finalUV.y = (mod(floor(scaledUV.y), 2.0) == 1.0) ? 1.0 - fract(scaledUV.y) : fract(scaledUV.y);
    } else {
        finalUV = fract(scaledUV);
    }

    gl_FragColor = flixel_texture2D(bitmap, finalUV * frac);
}
