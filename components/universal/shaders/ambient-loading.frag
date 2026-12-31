#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 uResolution;
    vec4 uColorA;
    vec4 uColorB;
    vec4 uColorBg;
    vec4 uSparkleColor;
    vec4 uSparkleCoreColor;
    float uAuraScale;
    float uAuraOpacity;
    float uSparkleAmount;
    float uSparkleSize;
    float uIntensity;
    float uTime;
};

const float TAU = 6.2831853;
// Lattice period of the time axis: the clouds pass through this many noise
// cells per loop, and wrapping the hash makes the loop seamless.
const float PERIOD_Z = 16.0;

float hash13(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float hash12(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

vec3 gradient(vec3 cell) {
    cell.z = mod(cell.z, PERIOD_Z);
    float a = hash13(cell) * TAU;
    float z = hash13(cell + 17.31) * 2.0 - 1.0;
    float r = sqrt(1.0 - z * z);
    return vec3(r * cos(a), r * sin(a), z);
}

// Three-dimensional gradient noise, periodic along z. Moving through z
// reshapes the clouds instead of sliding a fixed pattern across the screen.
float noise(vec3 p) {
    vec3 cell = floor(p);
    vec3 f = fract(p);
    vec3 w = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    float n000 = dot(gradient(cell), f);
    float n100 = dot(gradient(cell + vec3(1, 0, 0)), f - vec3(1, 0, 0));
    float n010 = dot(gradient(cell + vec3(0, 1, 0)), f - vec3(0, 1, 0));
    float n110 = dot(gradient(cell + vec3(1, 1, 0)), f - vec3(1, 1, 0));
    float n001 = dot(gradient(cell + vec3(0, 0, 1)), f - vec3(0, 0, 1));
    float n101 = dot(gradient(cell + vec3(1, 0, 1)), f - vec3(1, 0, 1));
    float n011 = dot(gradient(cell + vec3(0, 1, 1)), f - vec3(0, 1, 1));
    float n111 = dot(gradient(cell + vec3(1, 1, 1)), f - vec3(1, 1, 1));
    return mix(mix(mix(n000, n100, w.x), mix(n010, n110, w.x), w.y),
               mix(mix(n001, n101, w.x), mix(n011, n111, w.x), w.y), w.z);
}

// Layered Perlin noise. Every octave shares the same z, so fine detail
// evolves at the pace of the broad clouds instead of churning like smoke.
// Rotating each octave hides the lattice axes.
float fbm(vec3 p, int octaves) {
    const mat2 turn = mat2(0.80, 0.60, -0.60, 0.80);
    float sum = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < octaves; ++i) {
        sum += noise(p) * amplitude;
        p = vec3(turn * p.xy * 2.0 + vec2(1.7, 9.2), p.z + 3.1);
        amplitude *= 0.5;
    }
    return sum;
}

// Sparse points of light on a jittered grid. Each point swells and fades on
// its own phase; integer rates keep the 2pi loop seamless. Returns the halo
// in x and the core in y, so the core can stay light on light surfaces.
vec2 sparkles(vec2 px, float t) {
    float spacing = max(uSparkleSize * 9.0, 1.0);
    vec2 g = px / spacing;
    vec2 cell = floor(g);
    vec2 result = vec2(0.0);
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            vec2 c = cell + vec2(x, y);
            float seed = hash12(c);
            if (seed > 0.45)
                continue;
            vec2 centre = c + 0.5 + (vec2(hash12(c + 3.7), hash12(c + 9.1)) - 0.5) * 0.9;
            float rate = floor(1.0 + hash12(c + 5.3) * 2.0);
            float twinkle = pow(max(0.0, sin(t * rate + hash12(c + 7.9) * TAU)), 6.0);
            float d = length(g - centre) * spacing / max(uSparkleSize * (0.4 + 0.6 * twinkle), 0.5);
            float core = exp(-d * d * 1.8);
            float halo = exp(-d * 0.7) * 0.7;
            result = max(result, vec2(halo, core) * twinkle);
        }
    }
    return result;
}

void main() {
    vec2 uv = qt_TexCoord0;
    // Preserve circular cloud proportions on both portrait and landscape surfaces.
    vec2 centered = (uv - 0.5) * uResolution / min(uResolution.x, uResolution.y);
    vec2 orbit = vec2(cos(uTime), sin(uTime));
    float z = uTime / TAU * PERIOD_Z;
    vec3 p = vec3(centered * uAuraScale + orbit * 0.2, z);

    // Two soft octaves of Perlin noise: round patches that reshape in place.
    float n = clamp(fbm(p, 2) * 0.9 + 0.5, 0.0, 1.0);
    float colorField = fbm(vec3(centered * uAuraScale * 0.3 + vec2(3.8, 9.1), z * 0.1 + 7.0), 1);
    vec4 veil = mix(uColorA, uColorB, smoothstep(-0.3, 0.3, colorField));

    // The noise sets how thick a translucent veil lies over whatever is
    // behind: thick, milky patches beside thin ones the background shows
    // through. Below full intensity the patches thin out from the edges, so
    // the field blooms in from its thickest patches and dissolves into them.
    float k = clamp(uIntensity, 0.0, 1.0);
    float thickness = mix(0.35, 1.0, smoothstep(0.2, 0.8, n));
    float bloom = smoothstep(0.0, 0.35, n + k * 1.35 - 1.0);
    float alpha = uAuraOpacity * thickness * bloom;
    vec4 color = mix(uColorBg, veil, alpha);

    vec2 sparkle = sparkles(uv * uResolution, uTime * 6.0)
        * smoothstep(0.5, 0.9, n) * uSparkleAmount * k;
    color = mix(color, uSparkleColor, clamp(sparkle.x, 0.0, 1.0) * uSparkleColor.a);
    color = mix(color, uSparkleCoreColor, clamp(sparkle.y, 0.0, 1.0) * uSparkleCoreColor.a);
    fragColor = color * qt_Opacity;
}
