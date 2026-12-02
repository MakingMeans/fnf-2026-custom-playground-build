#pragma header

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

float drawParticles(vec2 uv, float time) {
    float layers = 0.0;
    for (float i = 1.0; i <= 4.0; i++) {
        vec2 st = uv * (3.5 + i * 1.2);
        
        st.y -= time * (0.25 + i * 0.08); 
        st.x += sin(time * 0.6 + i * 1.5) * 0.3; 
        
        vec2 ipos = floor(st);
        vec2 fpos = fract(st);
        vec2 h = hash(ipos);
        
        vec2 offset = 0.5 + 0.35 * vec2(sin(time * 1.2 + h.x * 6.28), cos(time * 1.5 + h.y * 6.28));
        float dist = length(fpos - offset);
        
        float size = 0.025 * (0.5 + 0.5 * sin(time * 5.0 + h.x * 12.0)); 
        
        float glow = size / (dist + 0.002);
        glow = pow(glow, 1.6) * 0.2;
        
        layers += smoothstep(0.01, 0.9, glow) * (1.0 / i);
    }
    return layers;
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    float time = iTime;
    
    vec3 basePink = vec3(1.0, 0.176, 0.72);
    vec3 scarletRed = vec3(1.0, 0.0, 0.18); 
    vec3 darkSky = vec3(0.07, 0.0, 0.11);    
    
    vec3 sky = mix(darkSky, basePink * 0.2, smoothstep(-0.6, 0.6, -uv.y));
    
    vec2 moonPos = vec2(0.35, 0.22);
    float moonDist = length(uv - moonPos);
    float moonRadius = 0.16;
    float moonMask = smoothstep(moonRadius, moonRadius - 0.004, moonDist);
    
    vec2 moonUV = (uv - moonPos) / moonRadius;
    moonUV = moonUV * 0.5 + 0.5;
    float moonSphereDepth = sqrt(max(0.0, 1.0 - dot(moonUV - 0.5, moonUV - 0.5) * 4.0));
    
    float surfaceText = moonSurfaceNoise(moonUV * 4.0);
    float craters = moonSurfaceNoise(moonUV * 25.0);
    
    float terminator = smoothstep(0.4, 0.6, moonUV.x);
    float sphericalShading = moonSphereDepth;
    
    vec3 deepScarlet = scarletRed * 0.15;
    vec3 surfaceColor = mix(deepScarlet, vec3(1.0, 0.6, 0.75), surfaceText);
    surfaceColor = mix(surfaceColor, vec3(0.0, 0.0, 0.0), craters * 0.2);
    
    vec3 complexMoonBody = surfaceColor * sphericalShading;
    complexMoonBody = mix(complexMoonBody * 0.1, complexMoonBody, terminator);
    vec3 finalMoon = complexMoonBody * moonMask;
    
    float moonGlowFar = exp(-moonDist * 4.0);
    float moonGlowClose = exp(-moonDist * 14.0) * 2.5;
    vec3 moonAura = mix(basePink, scarletRed, 0.4) * moonGlowFar * 0.8 + vec3(1.0, 0.3, 0.6) * moonGlowClose * 0.3;
    
    vec2 cloudUV1 = uv * 1.6 + vec2(time * 0.04, sin(time * 0.08) * 0.03);
    float mistLayer1 = fbm(cloudUV1);
    
    vec2 cloudUV2 = uv * 2.5 - vec2(time * 0.15, -time * 0.05);
    float mistLayer2 = fbm(cloudUV2 + mistLayer1 * 0.4);
    
    float mistDensity = smoothstep(0.35, 0.75, (mistLayer1 + mistLayer2) * 0.5);
    
    vec3 mistColor = mix(darkSky * 0.2, mix(basePink, scarletRed, 0.5), mistDensity);
    mistColor += basePink * smoothstep(0.45, 0.65, mistDensity) * 0.35;

    vec2 screenUV = fragCoord / iResolution.xy;
    float vignette = screenUV.x * screenUV.y * (1.0 - screenUV.x) * (1.0 - screenUV.y);
    vignette = clamp(pow(16.0 * vignette, 0.45), 0.0, 1.0);

    vec3 finalScene = mix(sky, mistColor, mistDensity * 0.75);
    
    mat2 rot45 = mat2(0.707, 0.707, -0.707, 0.707);
    vec2 halftoneUV = rot45 * uv * 38.0; 
    
    halftoneUV += vec2(time * 0.02, cos(time * 0.015) * 0.02); 
    
    float dotDist = length(fract(halftoneUV) - 0.5);

    float dotSize = 0.33 * smoothstep(0.1, 0.9, (1.0 - vignette) + mistDensity * 0.3);
    float halftonePattern = smoothstep(dotSize, dotSize - 0.08, dotDist);
    
    vec3 popArtDotColor = basePink * 0.35;
    finalScene = mix(finalScene, finalScene + popArtDotColor, halftonePattern * 0.4);

    finalScene += finalMoon + moonAura;
    
    float particles = drawParticles(uv, time);
    vec3 pColor = mix(basePink, vec3(1.0, 0.9, 0.95), 0.5);
    finalScene += particles * pColor * 1.6;
    
    finalScene *= mix(0.35, 1.0, vignette);
    finalScene = smoothstep(-0.02, 1.02, finalScene);
    finalScene = pow(finalScene, vec3(0.92));
    
    fragColor = vec4(finalScene, texture(iChannel0, fragCoord / iResolution.xy).a);
}

void main() {
	mainImage(gl_FragColor, openfl_TextureCoordv*openfl_TextureSize);
}