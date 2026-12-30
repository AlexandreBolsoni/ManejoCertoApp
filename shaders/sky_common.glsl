// Funcoes comuns as duas passagens do ceu volumetrico (clouds.frag e
// sky_scene.frag). Portado do canvas "Novo ceu do ManejoCerto".
// ATENCAO: a ordem dos uniforms e o contrato com `sky_scene_painter.dart`.

uniform vec2 uRes;      // 0-1
uniform float uT;       // 2  segundos
uniform float uEl;      // 3  elevacao do sol (negativa a noite)
uniform float uHaze;    // 4
uniform float uCov;     // 5  cobertura de nuvens
uniform float uThick;   // 6  espessura da camada
uniform float uStorm;   // 7
uniform float uDusk;    // 8  cor de nascer/por do sol
uniform vec2 uSunUV;    // 9-10  (y = 1 no topo)
uniform vec2 uDrift;    // 11-12 deslocamento pelo vento
uniform vec3 uSunDir;   // 13-15

// O olhar aponta para cima: a base da tela fica perto do horizonte.
vec3 viewRay(vec2 uv) {
  float a = uRes.x / uRes.y;
  return normalize(vec3((uv.x - .5) * a * 1.5, .09 + uv.y * .74, 1.));
}

float hg(float mu, float g) {
  float g2 = g * g;
  return (1. - g2) / (12.566 * pow(1. + g2 - 2. * g * mu, 1.5));
}

// Cor da luz do sol depois de atravessar o ar (avermelha perto do horizonte)
vec3 sunLight() {
  float am = 1. / (max(uEl, 0.) + .07);
  vec3 day = vec3(1., .96, .90) * exp(-vec3(.035, .10, .24) * (am - 1.) * .62) *
             smoothstep(-.10, .06, uEl) * 3.4 *
             mix(vec3(1.), vec3(1.12, .70, .40), uDusk * .8);
  vec3 moon = vec3(.42, .56, .86) * .20 * (1. - smoothstep(-.14, -.02, uEl));
  return day + moon;
}

// Ceu: dispersao de Rayleigh (azul) + Mie (halo), em luz linear HDR
vec3 skyColor(vec3 rd) {
  float mu = dot(rd, uSunDir), day = smoothstep(-.16, .12, uEl);
  vec3 bR = vec3(.058, .135, .331) * 1.25, bM = vec3(.035 + .25 * uHaze);
  float mv = 1. / (rd.y + .13);
  vec3 tot = bR + bM, ex = 1. - exp(-tot * mv);
  vec3 ins = (bR * .0597 * (1. + mu * mu) * 6.2 +
              bM * min(hg(mu, .80), 1.6) * .22) / tot * ex;
  vec3 c = sunLight() * ins * vec3(.22, .29, .40) * day * mix(1., .66, uDusk);
  c += vec3(.09, .19, .42) * (1. - exp(-bR * mv * 1.6)) * day * .30;
  float low = exp(-rd.y * 3.4);
  c += vec3(1., .33, .07) * exp(-rd.y * 4.2) * uDusk * 1.25 *
       (.35 + .65 * smoothstep(.55, 1., mu));
  c += vec3(.30, .13, .36) * exp(-rd.y * 1.6) * uDusk * .13;
  c += mix(vec3(.0055, .0105, .026), vec3(.014, .022, .044), low) * (1. - day);
  float g = dot(c, vec3(.25, .6, .15));
  return mix(c, vec3(g) * vec3(.90, .98, 1.10) * mix(1., .62, uStorm),
             smoothstep(.55, .95, uCov) * .82);
}
