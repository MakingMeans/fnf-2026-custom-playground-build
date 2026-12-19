#pragma header
// Fondo de los menus de Hakurei II (shaders/hakurei_menu.frag de su mod, sin cambios): luna, niebla y petalos.
// Lo usa el Freeplay (states/FreeplayState.hx) desde el 18/12/2026.
#define iResolution vec3(openfl_TextureSize, 0.)
uniform float iTime;
#define iChannel0 bitmap
#define texture flixel_texture2D

vec2 hash(vec2 p) {
    p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
    return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(dot(hash(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0)),
                   dot(hash(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
               mix(dot(hash(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
                   dot(hash(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    vec2 shift = vec2(100.0);
    mat2 rot = mat2(cos(0.5), sin(0.5), -sin(0.5), cos(0.5));
    for (int i = 0; i < 5; ++i) {
        v += a * noise(p);
        p = rot * p * 2.2 + shift;
        a *= 0.5;
    }
    return v * 0.5 + 0.5;
}

float moonSurfaceNoise(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    vec2 shift = vec2(150.0);
    mat2 rot = mat2(cos(0.3), sin(0.3), -sin(0.3), cos(0.3));
    for (int i = 0; i < 7; ++i) {
        v += a * noise(p);
        p = rot * p * 2.5 + shift;
        a *= 0.5;
    }
    return v * 0.5 + 0.5;
}

float drawSakura(vec2 uv, float time) {
    float layers = 0.0;
    for (float i = 1.0; i <= 4.0; i++) {
        vec2 st = uv * (3.0 + i * 1.2);
        
        st.y += time * (0.15 + i * 0.05); 
        st.x += sin(time * 0.7 + i * 1.5) * 0.3; 
        
        vec2 ipos = floor(st);
        vec2 fpos = fract(st);
        vec2 h = hash(ipos);
        
        vec2 offset = 0.5 + 0.3 * vec2(sin(time * 1.1 + h.x * 6.28), cos(time * 1.3 + h.y * 6.28));
        vec2 p = fpos - offset;
        
        float angle = time * 1.5 + h.x * 6.28;
        mat2 rMat = mat2(cos(angle), sin(angle), -sin(angle), cos(angle));
        vec2 pRot = rMat * p;
        
        float dist = length(pRot * vec2(1.0, 1.6));
        float size = 0.035 * (0.6 + 0.4 * sin(time * 2.5 + h.y * 10.0));
        
        float particle = smoothstep(size, size * 0.2, dist);
        
        float glow = exp(-dist * 22.0) * 0.45;
        
        vec2 border = smoothstep(vec2(0.0), vec2(0.2), fpos) * smoothstep(vec2(1.0), vec2(0.8), fpos);
        float edgeFade = border.x * border.y;
        
        layers += (particle + glow) * edgeFade * (1.0 / i);
    }
    return layers;
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    float time = iTime;
    
    vec3 mainPink   = vec3(1.0, 0.129, 0.702);  
    vec3 scarletRed = vec3(0.92, 0.05, 0.18);  
    vec3 darkSky    = vec3(0.04, 0.005, 0.08);  
    vec3 moonGlowC  = vec3(1.0, 0.35, 0.75);   
    
    vec3 sky = mix(darkSky, mainPink * 0.25, smoothstep(-0.6, 0.6, -uv.y));
    
    vec2 moonPos = vec2(0.28, 0.18);
    float moonDist = length(uv - moonPos);
    float moonRadius = 0.18;
    float moonMask = smoothstep(moonRadius, moonRadius - 0.003, moonDist);
    
    vec2 moonUV = (uv - moonPos) / moonRadius;
    moonUV = moonUV * 0.5 + 0.5;
    float moonSphereDepth = sqrt(max(0.0, 1.0 - dot(moonUV - 0.5, moonUV - 0.5) * 4.0));
    
    float surfaceText = moonSurfaceNoise(moonUV * 4.5);
    float craters = moonSurfaceNoise(moonUV * 22.0);
    
    float terminator = smoothstep(0.35, 0.65, moonUV.x + moonUV.y * 0.2);
    
    vec3 deepScarlet = scarletRed * 0.2;
    vec3 surfaceColor = mix(deepScarlet, mainPink * 0.85, surfaceText);
    surfaceColor = mix(surfaceColor, vec3(0.02, 0.0, 0.04), craters * 0.25);
    
    vec3 complexMoonBody = surfaceColor * moonSphereDepth;
    complexMoonBody = mix(complexMoonBody * 0.12, complexMoonBody, terminator);
    vec3 finalMoon = complexMoonBody * moonMask;
    
    float moonGlowFar = exp(-moonDist * 3.5);
    float moonGlowClose = exp(-moonDist * 12.0) * 2.2;
    vec3 moonAura = mix(mainPink, scarletRed, 0.45) * moonGlowFar * 0.85 + moonGlowC * moonGlowClose * 0.4;
    
    vec2 cloudUV1 = uv * 1.5 + vec2(time * 0.03, sin(time * 0.07) * 0.02);
    float mistLayer1 = fbm(cloudUV1);
    
    vec2 cloudUV2 = uv * 2.4 - vec2(time * 0.12, -time * 0.04);
    float mistLayer2 = fbm(cloudUV2 + mistLayer1 * 0.35);
    
    float mistDensity = smoothstep(0.32, 0.78, (mistLayer1 + mistLayer2) * 0.5);
    vec3 mistColor = mix(darkSky * 0.3, mix(mainPink, scarletRed, 0.55), mistDensity);
    mistColor += mainPink * smoothstep(0.4, 0.7, mistDensity) * 0.4;
    
    float mountainDist3 = uv.y + 0.18 - noise(vec2(uv.x * 2.5, 0.0)) * 0.18 - fbm(vec2(uv.x * 5.0, 1.2)) * 0.08;
    float mountMask3 = smoothstep(0.005, 0.0, mountainDist3);
    vec3 mountColor3 = mix(darkSky * 1.5, mainPink * 0.12, 0.5);
    
    float mountainDist2 = uv.y + 0.28 - fbm(vec2(uv.x * 3.2, 4.1)) * 0.22;
    float mountMask2 = smoothstep(0.005, 0.0, mountainDist2);
    vec3 mountColor2 = mix(darkSky * 0.8, scarletRed * 0.1, 0.6);
    
    float mountainDist1 = uv.y + 0.40 - noise(vec2(uv.x * 1.8, 8.5)) * 0.08;
    float mountMask1 = smoothstep(0.004, 0.0, mountainDist1);
    vec3 mountColor1 = darkSky * 0.4;
    
    vec3 sceneLandscape = sky;
    sceneLandscape = mix(sceneLandscape, mountColor3, mountMask3 * 0.85);
    sceneLandscape = mix(sceneLandscape, mountColor2, mountMask2 * 0.92);
    sceneLandscape = mix(sceneLandscape, mountColor1, mountMask1);
    
    vec3 finalScene = mix(sceneLandscape, mistColor, mistDensity * 0.65);
    finalScene += finalMoon + moonAura;

    vec2 screenUV = fragCoord / iResolution.xy;
    float vignette = screenUV.x * screenUV.y * (1.0 - screenUV.x) * (1.0 - screenUV.y);
    vignette = clamp(pow(16.0 * vignette, 0.45), 0.0, 1.0);

    mat2 rot45 = mat2(0.707, 0.707, -0.707, 0.707);
    vec2 halftoneUV = rot45 * uv * 42.0; 
    halftoneUV += vec2(time * 0.015, cos(time * 0.01) * 0.015); 
    
    float dotDist = length(fract(halftoneUV) - 0.5);
    float dotSize = 0.35 * smoothstep(0.05, 0.95, (1.0 - vignette) + mistDensity * 0.25);
    float halftonePattern = smoothstep(dotSize, dotSize - 0.08, dotDist);
    
    vec3 popArtDotColor = mainPink * 0.38;
    finalScene = mix(finalScene, finalScene + popArtDotColor, halftonePattern * 0.35);

    float particles = drawSakura(uv, time);
    vec3 pColor = mix(mainPink, vec3(1.0, 0.85, 0.95), 0.6);
    finalScene += particles * pColor * 1.5;

    finalScene *= mix(0.3, 1.0, vignette);
    finalScene = smoothstep(-0.02, 1.02, finalScene);
    finalScene = pow(finalScene, vec3(0.92));
    
    fragColor = vec4(finalScene, texture(iChannel0, fragCoord / iResolution.xy).a);
}

void main() {
	mainImage(gl_FragColor, openfl_TextureCoordv*openfl_TextureSize);
}