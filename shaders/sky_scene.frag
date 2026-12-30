#version 460 core
// Passagem 2: ceu, astros, composicao das nuvens, feixes, neblina, chuva,
// gotas no vidro, relampago e cor final.
#include <flutter/runtime_effect.glsl>
precision highp float;
#include <sky_common.glsl>

uniform vec2 uCRes;      // 16-17 tamanho da imagem de nuvens
uniform float uCMix;     // 18 transicao entre as duas ultimas imagens
uniform float uRain;     // 19
uniform float uTilt;     // 20
uniform float uFog;      // 21
uniform float uNight;    // 22
uniform float uExpo;     // 23
uniform float uDrops;    // 24
uniform vec4 uFlash;     // 25-28 x, y, intensidade, raio visivel
uniform vec3 uFlashTint; // 29-31
uniform vec3 uMoonDir;   // 32-34 de onde a lua recebe luz (fase real)
uniform vec2 uParallax;  // 35-36
uniform float uVeil;     // 37 veu sob telas com texto fora de cartoes
uniform vec3 uVeilColor; // 38-40
uniform float uTextY;    // 41 altura (0-1) onde termina o texto do topo
uniform sampler2D uCloudA;
uniform sampler2D uCloudB;
uniform sampler2D uNoise;

out vec4 fragColor;

float h1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * .1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}
float n2(vec2 x) {
  vec2 i = floor(x), f = x - i;
  f = f * f * (3. - 2. * f);
  return texture(uNoise, (mod(i, 256.) + f + 1.5) / 258.).r;
}
float fbm(vec2 p) {
  return n2(p) * .55 + n2(p * 2.1 + 3.7) * .28 + n2(p * 4.3 + 9.1) * .17;
}

// A primeira linha da imagem de nuvens e branca e a ultima e preta. Lendo essa
// marca, o shader descobre se o motor grafico guardou a imagem invertida.
vec2 cloudUV(vec2 uv, float up) {
  uv += uParallax * vec2(.012, .006);
  vec2 m = 2. / uCRes;
  uv = clamp(uv, m, 1. - m);
  return vec2(uv.x, mix(uv.y, 1. - uv.y, up));
}
vec4 decode(vec4 s) {
  vec3 c = s.rgb / max(s.a, .002);
  return vec4(c * c * 6. * s.a, s.a);
}
vec4 cloudTap(vec2 uv, float up) {
  vec2 p = cloudUV(uv, up);
  return mix(decode(texture(uCloudA, p)), decode(texture(uCloudB, p)), uCMix);
}
vec4 cloud(vec2 uv, float up) {  // 4 amostras suavizam a ampliacao
  vec2 e = .62 / uCRes;
  return (cloudTap(uv + e * vec2(1., .4), up) +
          cloudTap(uv + e * vec2(-1., -.4), up) +
          cloudTap(uv + e * vec2(-.4, 1.), up) +
          cloudTap(uv + e * vec2(.4, -1.), up)) * .25;
}

// Gota no vidro: a altura vira normal, e a normal desvia o olhar (refracao)
vec3 drops(vec2 uv, float a) {
  vec2 n = vec2(0.);
  float m = 0.;
  for (int l = 0; l < 2; l++) {
    float fl = float(l);
    float s = mix(13., 24., fl);
    vec2 g = vec2(uv.x * a, uv.y) * s;
    float col = floor(g.x);
    g.y += (1. - fl) * uT * (.10 + .35 * h1(vec2(col, 3.)));
    vec2 id = floor(g), f = g - id - .5;
    float r = h1(id + fl * 17.);
    if (r <= uDrops * mix(.34, .5, fl)) {
      vec2 c = (vec2(h1(id + 4.1), h1(id + 8.7)) - .5) * .5;
      vec2 d = (f - c) * vec2(1., .80);
      float R = .10 + .17 * h1(id + 2.2), q = length(d) / R;
      float ph = fract(uT * .05 + r * 9.);
      float life = mix(1., smoothstep(0., .1, ph) * (1. - smoothstep(.5, 1., ph)), fl);
      if (q < 1.) {
        n += d / R * q * life;
        m = max(m, (1. - smoothstep(.72, 1., q)) * life);
      }
    }
  }
  return vec3(n, m);
}

float streaks(vec2 p, float sc, float sp, float den, float seed) {
  p.x += p.y * uTilt;
  p *= vec2(sc, sc * .085);
  float c = floor(p.x), r = h1(vec2(c, seed));
  float y = p.y + uT * sp * (.85 + .3 * r) + r * 17.;
  vec2 id = vec2(c, floor(y));
  if (h1(id + seed) > den) return 0.;
  float fy = fract(y), x = abs(fract(p.x) - .5 - (h1(id + 5.) - .5) * .6);
  float L = .22 + .4 * h1(id + 9.);
  return (1. - smoothstep(0., .055, x)) * smoothstep(0., .02, fy) *
         (1. - smoothstep(0., L, fy)) * (.5 + .5 * h1(id + 2.));
}

float seg(vec2 p, vec2 a, vec2 b) {
  vec2 q = p - a, d = b - a;
  return length(q - d * clamp(dot(q, d) / dot(d, d), 0., 1.));
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  frag.y = uRes.y - frag.y;
  vec2 uv = frag / uRes, uv0 = uv;
  float a = uRes.x / uRes.y;
  float up = step(.5, texture(uCloudB, vec2(.5, .5 / uCRes.y)).r);

  vec3 dr = vec3(0.);
  if (uDrops > .01) {
    dr = drops(uv, a);
    uv = clamp(uv - dr.xy * dr.z * .16, 0., 1.);
  }
  vec3 rd = viewRay(uv), L = sunLight(), c = skyColor(rd);
  vec2 sv = (uv - uSunUV) * vec2(a, 1.);
  float sd = length(sv);
  vec4 cl = cloud(uv, up);
  float clear = 1. - cl.a, open = 1. - smoothstep(.6, .95, uCov);

  if (uNight > .01) {  // estrelas e lua
    vec2 sg = vec2(uv.x * a, uv.y) * 62.;
    vec2 id = floor(sg);
    float r = h1(id);
    if (r > .90) {
      vec2 q = fract(sg) - .5 - (vec2(h1(id + 1.), h1(id + 2.)) - .5) * .7;
      float b = pow(h1(id + 3.), 5.);
      c += mix(vec3(.75, .85, 1.), vec3(1., .86, .7), h1(id + 6.)) *
           exp(-dot(q, q) * (170. - 90. * b)) * (.05 + .6 * b) *
           (.8 + .2 * sin(uT * (1. + 3. * r) + r * 50.)) * uNight *
           smoothstep(.35, .8, uv.y);
    }
    float moonVis = smoothstep(.5, .85, uNight);
    float R = .052, q = sd / R;
    if (q < 1.) {  // esfera com normal e relevo
      vec3 N = vec3(sv / R, sqrt(1. - q * q));
      float m = fbm(N.xy * 2.3 + 4.), e = .05, m0 = fbm(N.xy * 7.);
      vec2 b = vec2(fbm(N.xy * 7. + vec2(e, 0.)) - m0,
                    fbm(N.xy * 7. + vec2(0., e)) - m0) / e;
      float li = pow(max(dot(normalize(N - vec3(b * .07, 0.)), uMoonDir), 0.), .62);
      c = mix(c, vec3(.80, .84, .92) * (.50 + .62 * smoothstep(.3, .66, m)) *
                     (li + .012) * .62,
              (1. - smoothstep(.94, 1., q)) * moonVis * clear * clear *
                  exp(-uFog * 1.1));
    }
    c += vec3(.36, .46, .66) * (exp(-sd * 9.) * .10 + exp(-sd * 3.2) * .028) *
         moonVis;
  }
  // Disco solar em HDR
  c += L * (1. - uNight) * open *
       ((1. - smoothstep(.027, .031, sd)) * 12. * exp(-uFog * 2.2) *
            smoothstep(-.05, .0, uEl) +
        exp(-sd * 30.) * .9 + exp(-sd * 8.) * .10) * clear * clear;

  // A exposicao noturna e alta: sem compensar, o clarao apagaria a tela toda.
  float glow = uFlash.z * pow(min(1., .8 / uExpo), .8);

  // Clarao dentro da nuvem, mais forte onde ela e mais clara
  if (uFlash.z > .02) {
    vec2 fd = (uv - uFlash.xy) * vec2(a, 1.);
    float body = dot(cl.rgb, vec3(.3, .59, .11)) / max(cl.a, .02);
    cl.rgb += uFlashTint * glow * cl.a * exp(-dot(fd, fd) * 20.) *
              (.25 + 1.2 * exp(-.25 / max(body, .02))) * 1.5;
  }
  c = c * clear + cl.rgb;

  if (uCov < .93 && uCov > .02) {  // luz volumetrica: feixes entre nuvens
    vec2 st = (uSunUV - uv) / 14.;
    float j = h1(frag), s = 0., w = 1., ws = 0.;
    for (int i = 0; i < 14; i++) {
      s += (1. - texture(uCloudB, cloudUV(uv + st * (float(i) + j), up)).a) * w;
      ws += w;
      w *= .93;
    }
    s /= ws;
    c += L * pow(max(s, 0.), 2.2) * exp(-sd * 2.1) *
         (.012 + .075 * smoothstep(.12, .5, uCov)) *
         (1. - smoothstep(.6, .93, uCov)) * mix(1., .3, uNight);
  } else if (uCov <= .02) {
    c += L * exp(-sd * 2.1) * .012 * mix(1., .3, uNight);
  }

  if (uFog > .01) {
    float f = fbm(vec2(uv.x * a * 1.6 + uDrift.x * .5, uv.y * 3.4)) * .6 +
              fbm(vec2(uv.x * a * 3.2 - uT * .012, uv.y * 6. + uT * .006)) * .4;
    f = smoothstep(.25, .78, f);
    float k = 1. - exp(-uFog * (.55 + 2.6 * exp(-uv.y * 2.2)) * (.25 + 1.7 * f));
    vec3 fc = skyColor(normalize(vec3(rd.x, .22, rd.z))) * .62 +
              L * (.035 + .11 * exp(-sd * 2.6));
    fc *= .72 + .62 * fbm(vec2(uv.x * a * 2.2 + uDrift.x * .8, uv.y * 5.5) + 3.);
    c = mix(c, fc, k);
  }

  if (uFlash.w > .5 && uFlash.z > .05) {  // raio
    vec2 p = vec2(uv.x * a, uv.y);
    p.x += (n2(p.yy * 70.) - .5) * .018 + (n2(p.yy * 190. + 7.) - .5) * .006;
    vec2 q0 = vec2(uFlash.x * a, uFlash.y + .02);
    float d = 9.;
    for (int i = 0; i < 9; i++) {
      float fi = float(i);
      vec2 q1 = q0 + vec2((h1(vec2(fi, uFlash.x * 91.)) - .5) * .085,
                          -.036 - .02 * h1(vec2(fi, 3.)));
      d = min(d, seg(p, q0, q1));
      if (i == 3 || i == 5) {
        float side = sign(h1(vec2(fi, uFlash.x * 37.)) - .5);
        d = min(d, seg(p, q1, q1 + vec2(side * .06, -.055)) + .0012);
      }
      q0 = q1;
    }
    c += uFlashTint * uFlash.z *
         ((1. - smoothstep(.0006, .0032, d)) * 7. + exp(-d * 75.) * .65);
  }

  if (uRain > .01) {  // chuva em 4 distancias, iluminada pelo ceu
    vec2 p = vec2(uv0.x * a, uv0.y);
    vec3 rc = skyColor(normalize(vec3(rd.x, .5, 1.))) * 1.5 + L * .10 +
              vec3(.012) + uFlashTint * glow * .5;
    float r = streaks(p, 95., 3.2, .45 * uRain + .05, 1.) * .16 +
              streaks(p, 56., 3.0, .40 * uRain + .04, 2.) * .27 +
              streaks(p, 31., 2.7, .32 * uRain + .02, 3.) * .42 +
              streaks(p, 15., 2.3, .20 * uRain, 4.) * .50;
    c = mix(c, rc, (1. - smoothstep(.0, .55, uv0.y)) * uRain * .30 *
                       (.6 + .4 * n2(vec2(uv0.x * 3. + uT * .4, uv0.y * 2.))));
    c += rc * r * (1. - dr.z);
  }

  if (dr.z > .01) {  // brilho da gota
    float sp = 1. - smoothstep(.0, .30, length(dr.xy - vec2(-.32, .42)));
    c = c * mix(1., .80 + .45 * dr.y, dr.z * .7) +
        (skyColor(vec3(0., .9, .43)) * 1.4 + L * .10) * sp * dr.z * .8;
  }

  // O ceu fica mais profundo em direcao ao topo, como no ceu real. So as partes
  // claras escurecem, para o texto branco ter contraste sem criar mancha.
  float deep = smoothstep(uTextY - .24, uTextY + .04, uv0.y);
  c *= 1. - .50 * deep * smoothstep(.04, .42, dot(c, vec3(.3, .59, .11)) * uExpo);
  vec2 tp = (uv0 - vec2(.5, .80)) * vec2(1.9, 6.2);
  c *= uExpo * (1. - .46 * exp(-dot(tp, tp)) *
                         smoothstep(.10, .55, dot(c, vec3(.3, .59, .11)) * uExpo));
  // Curva ACES
  c = clamp((c * (2.51 * c + .03)) / (c * (2.43 * c + .59) + .14), 0., 1.);
  c = pow(c, vec3(1. / 2.2));
  // Correcao de cor: sombras frias, luzes quentes, bordas mais fechadas
  float g = dot(c, vec3(.3, .59, .11));
  c = mix(vec3(g), c, 1.10);
  c = mix(c * vec3(.95, 1.0, 1.06), c * vec3(1.02, 1., .975),
          smoothstep(.15, .85, g));
  vec2 vg = (uv0 - vec2(.5, .62)) * vec2(.9, 1.);
  c *= 1. - .20 * dot(vg, vg);
  c = mix(c, uVeilColor, uVeil);
  fragColor = vec4(clamp(c + (h1(frag + fract(uT)) - .5) / 255., 0., 1.), 1.);
}
