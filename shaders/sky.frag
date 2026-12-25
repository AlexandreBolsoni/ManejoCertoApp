#version 460 core
#include <flutter/runtime_effect.glsl>

// Manejo Certo dynamic sky shader (ported from WebGLSkyCanvas.tsx GLSL ES 1.00).
// Float slot layout:
//  0-1:   uResolution (vec2)
//  2:     uTime
//  3:     uOctaves (3.0 or 5.0)
//  4:     uWindSpeed
//  5-7:   uSkyTop (vec3)
//  8-10:  uSkyMid (vec3)
// 11-13:  uSkyLow (vec3)
// 14-16:  uHorizonGlow (vec3)
// 17-19:  uCloudLit (vec3)
// 20-22:  uCloudShadow (vec3)
// 23-25:  uSunColor (vec3)
// 26-27:  uSunPos (vec2, UV com y=1 topo)
// 28:     uSunIntensity
// 29:     uRayStrength
// 30:     uHorizonStrength
// 31:     uCloudCoverage
// 32:     uCloudDensity
// 33:     uCloudScale
// 34:     uFogAmount
// 35:     uSilverLining
// 36:     uStormMood
// 37:     uLightningFlash
// 38-39:  uLightningPos (vec2, UV com y=0 topo)
// 40-42:  uLightningTint (vec3, cor do clarao por fase solar)
// 43-44:  uParallax (vec2, deslocamento normalizado -1..1 de inclinacao/scroll — OS-2.7)

uniform vec2 uResolution;
uniform float uTime;
uniform float uOctaves;
uniform float uWindSpeed;

uniform vec3 uSkyTop;
uniform vec3 uSkyMid;
uniform vec3 uSkyLow;
uniform vec3 uHorizonGlow;
uniform vec3 uCloudLit;
uniform vec3 uCloudShadow;
uniform vec3 uSunColor;

uniform vec2 uSunPos;
uniform float uSunIntensity;
uniform float uRayStrength;
uniform float uHorizonStrength;
uniform float uCloudCoverage;
uniform float uCloudDensity;
uniform float uCloudScale;
uniform float uFogAmount;
uniform float uSilverLining;
uniform float uStormMood;

uniform float uLightningFlash;
uniform vec2 uLightningPos;
uniform vec3 uLightningTint;
uniform vec2 uParallax;

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);

  float a = hash21(i);
  float b = hash21(i + vec2(1.0, 0.0));
  float c = hash21(i + vec2(0.0, 1.0));
  float d = hash21(i + vec2(1.0, 1.0));

  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
  mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
  float sum = 0.0;
  float amp = 0.52;
  for (int i = 0; i < 5; i++) {
    if (float(i) >= uOctaves) {
      break;
    }
    sum += amp * valueNoise(p);
    p = rot * p * 2.04 + vec2(17.1, 31.7);
    amp *= 0.5;
  }
  return sum;
}

float cloudField(vec2 p, float t) {
  vec2 drift = vec2(-t * uWindSpeed, t * 0.008);
  vec2 q = p + drift;

  float warpA = valueNoise(q * 0.65 + vec2(t * 0.015, -t * 0.011));
  float warpB = valueNoise(q * 1.15 - vec2(t * 0.012, t * 0.016));
  vec2 warped = q + vec2(warpA - 0.5, warpB - 0.5) * 0.85;

  return fbm(warped);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 res = max(uResolution, vec2(1.0, 1.0));
  // FlutterFragCoord() has y=0 at top; invert so y=1 is sky zenith.
  vec2 uv = vec2(fragCoord.x / res.x, 1.0 - (fragCoord.y / res.y));
  float aspect = res.x / res.y;

  // 1. Gradiente fisico do ceu
  float y = uv.y;
  vec3 sky = mix(uSkyLow, uSkyMid, smoothstep(0.0, 0.56, y));
  sky = mix(sky, uSkyTop, smoothstep(0.42, 1.0, y));

  // 2. Brilho quente do horizonte
  if (uHorizonStrength > 0.005) {
    vec2 hDelta = vec2(
      (uv.x - uSunPos.x) * aspect * 0.62,
      (uv.y - (uSunPos.y - 0.14)) * 1.35
    );
    float hRadial = exp(-dot(hDelta, hDelta) * 2.1);
    float hBand = smoothstep(0.76, 0.08, uv.y) * 0.44;
    // Faixa dramatica baixa sob nuvens de tempestade no amanhecer/entardecer (OS-1)
    float stormHorizonRim = smoothstep(0.42, 0.02, uv.y) * uStormMood * 0.52;
    float hMix = clamp((hRadial * 0.62 + hBand * 0.42 + stormHorizonRim) * uHorizonStrength, 0.0, 0.78);
    sky = mix(sky, uHorizonGlow, hMix);
  }

  // 3. Sol fisico + raios crepusculares (com parallax leve de plano celestial — OS-2.7/2.10)
  vec2 sunPosParallax = uSunPos + uParallax * vec2(0.022, 0.014);
  vec2 sunVec = (uv - sunPosParallax) * vec2(aspect, 1.0);
  float sunDist = length(sunVec);
  float sunAureole = exp(-sunDist * 3.2);
  float sunHalo = exp(-sunDist * 8.2);
  float sunCore = exp(-sunDist * 22.0);

  float crepuscular = 0.0;
  if (uRayStrength > 0.005) {
    // Amostragem periodica continua no circulo unitario (sem atan2 -> zero costura horizontal!)
    vec2 rayDir = normalize(sunVec + vec2(1e-5, 0.0));
    float cA = cos(uTime * 0.022);
    float sA = sin(uTime * 0.022);
    vec2 rotDirA = mat2(cA, -sA, sA, cA) * rayDir;
    vec2 rotDirB = mat2(cA, sA, -sA, cA) * rayDir;
    float rayNoiseA = valueNoise(rotDirA * 2.3 + vec2(1.3, 2.7));
    float rayNoiseB = valueNoise(rotDirB * 4.5 + vec2(4.7, 1.9));
    float rayMask = smoothstep(0.42, 0.86, rayNoiseA * 0.64 + rayNoiseB * 0.36);
    float rayReach = exp(-sunDist * 1.65) * smoothstep(0.04, 0.22, sunDist);
    crepuscular = rayMask * rayReach * uRayStrength;
  }

  float skyClearFactor = clamp(1.0 - uCloudCoverage * 0.72, 0.18, 1.0);
  float sunMixFactor = clamp(
    (sunHalo * 0.44 * (0.45 + 0.55 * skyClearFactor) +
      sunAureole * 0.28 +
      crepuscular * 0.42) * uSunIntensity,
    0.0,
    0.82
  );
  vec3 col = mix(sky, uSunColor, sunMixFactor);
  col += uSunColor * (sunCore * 0.54 * skyClearFactor + crepuscular * 0.12) * uSunIntensity;

  // 4. Nuvens volumetricas em 2 camadas
  if (uCloudDensity > 0.01) {
    float persp = mix(1.55, 0.88, smoothstep(0.08, 0.92, uv.y));
    vec2 cloudUv = vec2((uv.x - 0.5) * aspect * persp, uv.y * 1.32) * uCloudScale;
    vec2 backParallax = uParallax * vec2(0.055, 0.025);
    vec2 mainParallax = uParallax * vec2(0.095, 0.042);

    float backNoise = cloudField(cloudUv * 0.68 + vec2(4.2, 1.8) + backParallax, uTime * 0.55);
    float backThreshold = mix(0.68, 0.24, uCloudCoverage);
    float backMask = smoothstep(backThreshold, backThreshold + 0.34, backNoise);
    float backVertFade = smoothstep(0.06, 0.42, uv.y) * smoothstep(1.05, 0.82, uv.y);
    float backAlpha = backMask * backVertFade * uCloudDensity * 0.52;

    vec3 backColor = mix(uCloudShadow, uCloudLit, 0.68 + 0.22 * sunAureole);
    col = mix(col, backColor, clamp(backAlpha, 0.0, 0.86));

    float mainNoise = cloudField(cloudUv + mainParallax, uTime);
    float mainThreshold = mix(0.66, 0.19, uCloudCoverage);
    float edgeSoftness = mix(0.28, 0.38, uStormMood);
    float mainDensity = smoothstep(mainThreshold, mainThreshold + edgeSoftness, mainNoise);

    float lowFade = smoothstep(0.04, mix(0.38, 0.16, uStormMood), uv.y);
    float topMask = mix(smoothstep(1.04, 0.78, uv.y), 1.0, uStormMood * 0.85);
    float cloudAlpha = mainDensity * lowFade * topMask * uCloudDensity;

    if (cloudAlpha > 0.002) {
      vec2 sunDir = normalize(sunPosParallax - uv + vec2(0.0001));
      float towardSun = cloudField(cloudUv + mainParallax + sunDir * 0.16, uTime);
      float selfShadow = clamp((mainNoise - towardSun) * 2.4 + 0.52, 0.0, 1.0);

      float heightLight = smoothstep(0.18, 0.86, uv.y);
      float litMix = clamp(
        selfShadow * 0.68 + heightLight * 0.24 - mainDensity * uStormMood * 0.26,
        0.05,
        1.0
      );

      vec3 cloudColor = mix(uCloudShadow, uCloudLit, litMix);
      float rim = pow(sunAureole, 1.7) * (1.0 - mainDensity * 0.62) * uSilverLining;
      cloudColor += uSunColor * rim * 0.52;

      if (uLightningFlash > 0.005) {
        vec2 boltUv = vec2(uLightningPos.x, 1.0 - uLightningPos.y);
        vec2 boltDelta = (uv - boltUv) * vec2(aspect, 1.0);
        float boltScatter = exp(-dot(boltDelta, boltDelta) * 4.8);
        float internalGlow = boltScatter * (0.45 + 0.78 * mainDensity) * uLightningFlash;
        cloudColor += uLightningTint * internalGlow * 1.35;
      }

      col = mix(col, cloudColor, clamp(cloudAlpha, 0.0, 0.94));
    }
  }

  // Clarao difuso distante no horizonte para pre-tempestade / descargas (OS-2)
  if (uLightningFlash > 0.005) {
    vec2 boltUv = vec2(uLightningPos.x, 1.0 - uLightningPos.y);
    vec2 distDelta = (uv - boltUv) * vec2(aspect * 0.7, 1.15);
    float horizonFlash = exp(-dot(distDelta, distDelta) * 3.2) * smoothstep(0.88, 0.12, uv.y);
    col += uLightningTint * horizonFlash * uLightningFlash * 0.34;
  }

  // 5. Neblina / bruma horizontal
  if (uFogAmount > 0.01) {
    vec2 mistUv = vec2(uv.x * aspect * 1.4 - uTime * 0.018, uv.y * 2.8);
    float mistA = fbm(mistUv);
    float mistB = fbm(mistUv * 1.7 + vec2(uTime * 0.012, 3.1));
    float mistLayer = smoothstep(0.28, 0.78, mistA * 0.6 + mistB * 0.4);
    float mistMask = (0.35 + 0.65 * smoothstep(0.95, 0.08, uv.y)) * mistLayer * uFogAmount;
    vec3 mistColor = mix(uCloudShadow, uCloudLit, 0.58);
    col = mix(col, mistColor, clamp(mistMask, 0.0, 0.76));
  }

  // Micro-dithering sutil anti-banding
  float dither = (hash21(fragCoord) - 0.5) * (1.0 / 255.0);
  col = clamp(col + dither, 0.0, 1.0);
  fragColor = vec4(col, 1.0);
}
