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
    for (int i = 0; i < 4; ++i) {
        v += a * noise(p);
        p = rot * p * 2.2 + shift;
        a *= 0.5;
    }
    return v * 0.5 + 0.5;
}

float luma(vec3 color) {
    return dot(color, vec3(0.299, 0.587, 0.114));
}

float map(vec3 p) {
    float floorD = p.y + 1.0;
    float ceilingD = 1.4 - p.y;
    
    float zSpacing = 4.0;
    float zRep = mod(p.z, zSpacing) - zSpacing * 0.5;
    
    float pillarD = length(vec2(abs(p.x) - 1.8, zRep)) - 0.25;
    
    float wallBase = 2.1 - abs(p.x);
    float wallPanel = wallBase - 0.15 * step(0.4, abs(zRep)) * step(-0.6, p.y) * step(p.y, 0.8);
    
    float d = min(floorD, ceilingD);
    d = min(d, pillarD);
    d = min(d, wallPanel);
    
    return d;
}

vec3 getNormal(vec3 p) {
    vec2 e = vec2(0.001, 0.0);
    return normalize(vec3(
        map(p + e.xyy) - map(p - e.xyy),
        map(p + e.yxy) - map(p - e.yxy),
        map(p + e.yyx) - map(p - e.yyx)
    ));
}

vec3 getFlandreColor(float h) {
    if (h < 0.25) return vec3(1.0, 0.176, 0.72); 
    if (h < 0.50) return vec3(1.0, 0.05, 0.15);  
    if (h < 0.75) return vec3(1.0, 0.82, 0.0);  
    return vec3(0.0, 0.90, 1.0);                
}

vec3 drawStageParticles(vec2 uv, float time, vec3 basePink) {
    vec3 particleLayer = vec3(0.0);
    
    for (float i = 1.0; i <= 3.0; i++) {
        vec2 st = uv * (3.0 + i * 1.5);
        
        st.y += time * (0.15 + i * 0.05); 
        st.x += sin(time * 0.4 + i * 3.14) * 0.25; 
        
        vec2 ipos = floor(st);
        vec2 fpos = fract(st);
        vec2 h = hash(ipos);
        
        vec2 offset = 0.5 + 0.3 * vec2(sin(time * 0.5 + h.x * 6.28), cos(time * 0.7 + h.y * 6.28));
        float dist = length(fpos - offset);
        
        float size = 0.035 * (0.5 + 0.5 * sin(time * 2.5 + h.y * 15.0));
        float glow = size / (dist + 0.003);
        glow = pow(glow, 1.5) * 0.18;
        
        vec3 col = getFlandreColor(fract(h.x * 3.45));
        
        particleLayer += smoothstep(0.01, 0.85, glow) * col * 1.5 * (1.0 / i);
    }
    return particleLayer;
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    float time = iTime;
    
    vec3 basePink = vec3(1.0, 0.176, 0.72); 
    vec3 scarletRed = vec3(1.0, 0.05, 0.15); 
    vec3 darkGothic = vec3(0.04, 0.01, 0.07);
    
    vec3 ro = vec3(sin(time * 0.4) * 0.15, 0.12 + cos(time * 0.3) * 0.06, time * 0.8);
    vec3 rd = normalize(vec3(uv.x, uv.y - 0.15, 1.1));
    
    float t = 0.0;
    float maxD = 22.0;
    float h = 0.0;
    vec3 p;
    float crystalGlow = 0.0;
    
    for(int i = 0; i < 75; i++) {
        p = ro + rd * t;
        h = map(p);
        
        float zSpacing = 4.0;
        float zRep = mod(p.z, zSpacing) - zSpacing * 0.5;
        float crystalDist = length(vec3(abs(p.x) - 1.55, p.y - 0.1, zRep)) - 0.02;
        crystalGlow += 0.008 / (crystalDist * crystalDist + 0.012);
        
        if (h < 0.001 || t > maxD) break;
        t += h * 0.85; 
    }
    
    vec3 sceneCol = vec3(0.0);
    
    if (t < maxD) {
        vec3 n = getNormal(p);
        sceneCol = darkGothic;
        
        if (p.y < -0.98) {
            vec2 tileUV = vec2(p.x + p.z, p.x - p.z) * 1.1;
            float grid = min(smoothstep(0.0, 0.08, fract(tileUV.x)), smoothstep(0.0, 0.08, fract(tileUV.y)));
            float check = step(0.5, fract(floor(tileUV.x) * 0.5 + floor(tileUV.y) * 0.5));
            
            vec3 tileCol = mix(vec3(0.06, 0.01, 0.04), vec3(0.02, 0.0, 0.02), check);
            sceneCol = mix(basePink * 1.2, tileCol, grid);
        } 
        else if (p.y > 1.35) {
            float rib = smoothstep(0.04, 0.16, abs(sin(p.x * 2.5) * cos(p.z * 0.8)));
            sceneCol = mix(scarletRed * 0.7, darkGothic * 0.8, rib);
        } 
        else {
            float stoneNoise = noise(p.xz * 5.0) * 0.08 + noise(p.xy * 10.0) * 0.04;
            sceneCol = vec3(0.05 + stoneNoise) * vec3(0.9, 0.6, 1.0); 
            
            float vertLight = smoothstep(0.90, 0.98, cos(p.x * 3.1415));
            sceneCol = mix(sceneCol, basePink, vertLight * 0.35);
        }
        
        vec3 lightPos = ro + vec3(0.0, 0.3, 0.5);
        vec3 l = normalize(lightPos - p);
        float dif = clamp(dot(n, l), 0.0, 1.0);
        float spe = pow(clamp(dot(reflect(-l, n), -rd), 0.0, 1.0), 12.0);
        
        sceneCol *= (dif + 0.15); 
        sceneCol += spe * 0.35 * mix(basePink, vec3(1.0), 0.4); 
        
        float fogDensity = 1.0 - exp(-t * 0.08);
        vec3 fogColor = mix(darkGothic, mix(basePink, scarletRed, 0.55), 0.45);
        sceneCol = mix(sceneCol, fogColor, fogDensity);
    } else {
        sceneCol = mix(darkGothic, mix(basePink, scarletRed, 0.5), 0.35);
    }
    
    vec3 finalCrystalColor = mix(basePink, scarletRed, 0.5 + 0.5 * sin(time));
    sceneCol += finalCrystalColor * crystalGlow * 0.22;
    
    mat2 rot45 = mat2(0.707, 0.707, -0.707, 0.707);
    vec2 halftoneUV = rot45 * uv * 46.0;
    halftoneUV.y -= time * 0.03;
    float dotDist = length(fract(halftoneUV) - 0.5);
    
    float brightness = luma(sceneCol);
    float dotSize = 0.36 * smoothstep(0.45, 0.0, brightness);
    float halftonePattern = smoothstep(dotSize, dotSize - 0.07, dotDist);
    
    sceneCol = mix(sceneCol, sceneCol + basePink * 0.22, halftonePattern * 0.35);
    
    vec3 particles = drawStageParticles(uv, time, basePink);
    sceneCol += particles;

    vec2 screenUV = fragCoord / iResolution.xy;
    float vignette = screenUV.x * screenUV.y * (1.0 - screenUV.x) * (1.0 - screenUV.y);
    vignette = clamp(pow(16.0 * vignette, 0.4), 0.0, 1.0);
    sceneCol *= mix(0.3, 1.0, vignette);
    
    sceneCol = smoothstep(-0.01, 1.01, sceneCol);
    sceneCol = pow(sceneCol, vec3(0.94));
    
    fragColor = vec4(sceneCol, texture(iChannel0, fragCoord / iResolution.xy).a);
}

void main() {
	mainImage(gl_FragColor, openfl_TextureCoordv*openfl_TextureSize);
}