#version 460 core
// Passagem 1: nuvens volumetricas em baixa resolucao.
// Percorre a camada de nuvens ao longo do olhar e, em cada ponto, mede quanto
// da luz do sol chega ate ali. O clarao do relampago entra na passagem 2.
#include <flutter/runtime_effect.glsl>
precision highp float;
#include <sky_common.glsl>

uniform float uSteps;   // 16 passos ao longo do olhar
uniform float uLight;   // 17 passos em direcao ao sol
uniform sampler2D uNoise;

out vec4 fragColor;

// Ruido 3D a partir de uma textura 2D: uma leitura entrega duas fatias em z.
float n3(vec3 x) {
  vec3 i = floor(x), f = x - i;
  f = f * f * (3. - 2. * f);
  vec2 uv = mod(i.xy + vec2(37., 239.) * i.z, 256.) + f.xy;
  vec2 rg = texture(uNoise, (uv + 1.5) / 258.).rg;
  return mix(rg.x, rg.y, f.z);
}

const float H0 = 1.;

float density(vec3 p, float fine) {
  float h = (p.y - H0) / uThick;
  if (h < 0. || h > 1.) return 0.;
  vec3 q = vec3(p.x + uDrift.x, p.y, p.z + uDrift.y) * 1.5;
  float w = n3(q * vec3(1.05, .55, 1.05) + 7.3);  // onde ha nuvem
  vec3 r = q * vec3(2.5, 2.9, 2.5);
  r.xz += w * .5;
  float f = n3(r) * .56 + n3(r * 2.03 + vec3(3.1, uT * .010, 1.7)) * .27;
  if (fine > .5) {
    f += n3(r * 4.1 + vec3(9.2, uT * .022, 4.4)) * .13 +
         n3(r * 8.4 + vec3(1., uT * .04, 8.)) * .075;
  } else {
    f += .1;
  }
  float top = mix(.42, 1., clamp(w * 1.25 - .1 + uStorm * .4, 0., 1.));
  float shape = smoothstep(0., .10, h) * (1. - smoothstep(top * .45, top, h));
  float thr = .86 - .56 * uCov - .36 * smoothstep(.6, .88, uCov);
  float d = f * .66 + w * .42 - thr - (1. - shape) * .42;
  return clamp(d * mix(5.2, 3.2, uStorm), 0., 1.) * shape;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  frag.y = uRes.y - frag.y;
  vec2 uv = frag / uRes;
  if (uCov < .03) {
    fragColor = vec4(0.);
    return;
  }
  vec3 rd = viewRay(uv);
  float t0 = H0 / rd.y;
  float t1 = min((H0 + uThick) / rd.y, t0 + uThick * 3.2);
  float ds = (t1 - t0) / uSteps;
  // Ruido de intercalacao: troca faixas visiveis por granulacao fina
  float j = fract(52.9829189 * fract(dot(frag, vec2(.06711056, .00583715))));
  float mu = dot(rd, uSunDir), T = 1.;
  vec3 L = sunLight(), acc = vec3(0.);
  // Sob nuvem fechada, a luz perde a cor
  L = mix(L, vec3(dot(L, vec3(.3, .59, .11))) * vec3(.84, .95, 1.10),
          smoothstep(.62, .9, uCov) * .85);
  vec3 zen = skyColor(normalize(vec3(.05, .95, .3))), back = skyColor(rd);
  float ph = .55 + min(hg(mu, .62) * 12.566 * .24, 1.9);
  float sig = mix(5.5, 8.5, uStorm);
  for (int i = 0; i < 28; i++) {
    if (float(i) >= uSteps || T < .02) break;
    float tt = t0 + (float(i) + j) * ds;
    vec3 p = rd * tt;
    float d = density(p, 1.);
    if (d > .004) {
      // Com menos amostras os passos crescem, para a luz atravessar a mesma
      // distancia e a sombra da nuvem ficar igual em todos os niveis.
      bool few = uLight < 3.;
      float od = 0., sl = few ? .14 : .055;
      for (int k = 0; k < 4; k++) {
        if (float(k) >= uLight) break;
        od += density(p + uSunDir * sl, 0.) * sl * .9;
        sl *= few ? 4. : 1.85;
      }
      od *= sig * 2.3;
      // Beer-Lambert + aproximacao de espalhamento multiplo
      float lit = exp(-od) * ph + .34 * exp(-od * .24) + .10 * exp(-od * .06);
      lit *= mix(1., 1. - exp(-d * 7. - .45), .65);  // miolo denso, borda viva
      float h = (p.y - H0) / uThick;
      float ao = mix(.30, 1., smoothstep(0., .8, h)) * mix(1., .62, d);
      vec3 S = L * lit * .33 + (zen * 1.15 + back * .35) * ao;
      S *= mix(1., .40, uStorm * (1. - h * .5));
      S = mix(S, back, 1. - exp(-tt * tt * .0125));  // perspectiva aerea
      float a = exp(-d * sig * ds);
      acc += T * (1. - a) * S;
      T *= a;
    }
  }
  // Ondulacao da base carregada
  vec3 q = rd * t0 * 1.9 + vec3(uDrift.x, uT * .012, uDrift.y) * 2.3;
  q.xz += (vec2(n3(q * .8 + 1.3), n3(q * .8 + 8.1)) - .5) * .55;
  float und = n3(q) * .50 + n3(q * 2.1 + 5.) * .27 + n3(q * 4.3 + 2.) * .15 +
              n3(q * 8.9 + 4.) * .08;
  acc *= mix(1., .42 + 1.16 * smoothstep(.20, .80, und),
             smoothstep(.6, .85, uCov) * .9);
  float al = (1. - T) * exp(-t0 * t0 * .004);
  if (al < .003) {
    fragColor = vec4(0.);
    return;
  }
  // HDR comprimido em 8 bits. O Flutter trata a imagem como alfa
  // pre-multiplicado, por isso a cor nunca passa do proprio alfa.
  vec3 hdr = acc / max(1. - T, .003);
  vec3 enc = sqrt(clamp(hdr / 6., 0., 1.)) * al + (j - .5) / 255.;
  fragColor = vec4(clamp(enc, vec3(0.), vec3(al)), al);
}
