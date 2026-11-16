# Návod: tráva „Svědci bez významu“ (louka s cestou, diorama look)

> Text pro jinou Claude session. Vlož ho celý. Obsahuje popis techniky, přesné parametry a kompletní funkční kód (three.js r128, jeden HTML soubor). Kód je ověřený, že se vykreslí bez chyb.

## Úkol pro tebe (Claude)

Vytvoř trávu přesně touto technikou. Nejdřív zprovozni kompletní ukázku níže beze změn (zkopíruj ji 1:1 do .html a ověř, že běží), teprve pak ji napoj na svou scénu. Neměň čísla, pokud o to uživatel výslovně nepožádá: vzhled stojí právě na nich. Pokud cílíš na Godot 4, použij sekci „Převod do Godotu 4“ na konci, ale hodnoty ber z kódu.

## Jak ta tráva funguje (shrnutí)

1. **Trsy, ne jednotlivá stébla.** Jedna geometrie = trs 6–9 stébel. Každé stéblo má 3 segmenty + špičku (7 vrcholů), šířka 3–4,6 cm u kořene a zužuje se (`W*(1-h^1.6*0.85)`), výška 30–60 cm × škála, je vyklenuté dopředu (`z = H*(lean*h + bend*h²)`, lean 0,12–0,57, bend 0,25–0,8). Stébla jsou rozházená v kruhu o poloměru 12 cm. Jsou 3 varianty trsu (`bladeGeo(3,7,1)`, `bladeGeo(17,9,0.85)`, `bladeGeo(29,6,1.2)`).
2. **Atribut `aH`** (výška 0–1 podél stébla) řídí vítr, barevný přechod i šlapání. Normály míří šikmo nahoru (měkké nasvícení), `faceDirection = 1.0`, aby obě strany stébla svítily stejně (DoubleSide bez tmavého rubu).
3. **InstancedMesh** pro každou variantu, s náhodnou rotací, škálou (šířka ×0,9–1,2) a **barvou instance** podle suchosti: `srgb(104+46*dry, 136+2*dry, 62+6*dry)` ± šum. Materiál je `MeshStandardMaterial` (roughness 0,82, vertexColors) upravený přes `onBeforeCompile`, takže tráva dostává normální světlo, stíny a mlhu.
4. **Barevný gradient ve fragmentu:** kořen tmavý a chladný `×(0.52,0.62,0.40)`, špička světlá a teplá `×(1.12,1.14,0.84)` podle `smoothstep(0,1,vH)`; k tomu jemná „průsvitnost“ přes emisi `diffuse*(0.55,0.5,0.18)*vH²*0.20`.
5. **Vítr ve vertex shaderu** (posun roste s `aH²`): dvě sinusovky (1,7 a 2,9 Hz-ish, amplituda 0,06 a 0,03) s fází podle pozice + **poryvy** jako putující vlna `max(sin(t*0.5 - x*0.08 + z*0.04),0)²` × 0,16 + stálý náklon 0,02. Posun hlavně v X, v Z × 0,35.
6. **Šlapání:** pro až 3 postavy uniform `uChar[i] = (x, z, poloměr 0.65)`; stébla v okruhu se odtlačí od postavy (×0,42) a sklopí dolů (×0,14), s falloffem `(1-smoothstep(0,r,dist))²`.
7. **Jeden sdílený šum pro zem i trávu** (`patch(x,z)`: `dry`, `h`, `dens`, `fl`). Zem je namalovaná texturou 5 px/m ze stejného šumu, takže pod suchou trávou je suchá zem a v řídkých místech prosvítá hlína. To je hlavní důvod, proč tráva „sedí“ v terénu.
8. **Hustota:** úseky po 10 m podél cesty, 22 kandidátů na m², přijetí `rnd() > dens*0.8`. Hustota: 0 do 0,9 m od osy cesty, lineárně na plnou do 3,2 m; násobí se `patch.dens`; tráva u cesty je nižší (×0,4 → 1). Těsně u kamery (lat > 9 m) řídne do nuly, v dálce (lat < −12 m) na 35 %. Kytky (3 druhy: bílá, žlutá, fialová) jen tam, kde `patch.fl`, pravděpodobnost `fl*0.2`, u cesty ×0,4.
9. **Výkon:** `frustumCulled=false`, ale viditelné jsou jen úseky ±24 m od kamery (`updateMeadow`). Pixel ratio max 1,5.
10. **Přechod do cesty** (shader země, ne tráva): distance field cesty (6 texelů/m, vzdálenost/7 m v kanálu R) + dlaždicový šum hlíny (R zrnitost, G skvrny, B kamínky). Hranice se vlní šumem (`wob`), **jádro** = písčitá hlína `(0.40,0.32,0.21)–(0.47,0.39,0.27)` s kamínky, k okraji vlhčí a tmavší `×(0.82,0.78,0.70)`; **lem** do 2,7 m = tráva promíchaná s hlínou `grass*(0.78,0.66,0.5)` ve skvrnách; v cestě občasné flíčky trávy.
11. **Světlo:** HemisphereLight `0xfff1dc / 0x7d8c4a`, 0,72; slunce DirectionalLight `0xffcf9e`, 1,7, nízko a zboku (−13, +15, +9 vůči cíli), stíny PCFSoft 2048, radius 4, bias −0,0006. Pozadí `0xc9b39a`, mlha `0xcbb8a2` 36–130 m. `outputEncoding = sRGB`.
12. **Kamera a tilt-shift (diorama):** Perspective FOV 37°, 6,6 m nad a 9,6 m před cílem (pohled zhruba 35° dolů). Post-process: vodorovný ostrý pás (`focus 0.5`, `band 0.17`), mimo něj 24-tap bokeh rozmazání (`strength 1.5`, max 14 px), vinětace 0,45. Ve vsi („Do hospody“) je `focus 0.44`, `band 0.25`, `strength 1.2`.

## Varianta pro kopec (ukázka „Do hospody“)

Stejný kód, jen: tráva sedí na výšce terénu `d.position.set(x, th(x,z), z)`, hustota kandidátů 17/m² místo 22, pás `LAT0=-34`, v dálce `max(.3, 1-(-lat-12)/16)`, a tráva se vyhýbá domům: `if(occ(x,z,-.2)) continue;` plus `dens *= sm(.3, 2.6, yardD(x,z))` (ke dvorkům řídne). Zem pod dvorky se maluje do hlíny `[132,106,74]` v pásu 3 m. Světlo: Hemisphere `0xc4d0e4 / 0x8a7a55`, 1,2; slunce `0xffc28a`, 2,1; obloha `0xd7c3aa`.

## Volitelně: stopy v cestě

V původních ukázkách se při došlapu (kost chodidla klesne pod 30 % rozsahu výšky) razí do canvasu otisk boty (pata + špička jako elipsy, 24 px/m) ve 3 kanálech: R = otisk, G/B = otisk posunutý ke slunci / od slunce. Shader země pak dělá `c *= 1 - 0.34*p*w; c *= 1 + (G-B)*0.55*w`, kde `w` je jádro cesty + 55 % lemu. Do ukázky níže to není zahrnuté, aby byla krátká.

## Kompletní kód (ověřený)

Ulož jako `trava.html` a otevři v prohlížeči (potřebuje přístup na cdnjs). Čísla sekcí v komentářích odpovídají bodům výše.

```html
<!doctype html>
<html lang="cs"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Louka a cesta</title>
<style>html,body{margin:0;height:100%;background:#c9b39a}canvas{display:block;width:100%;height:100%}</style></head>
<body><canvas id="cv"></canvas>
<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>
<script>
(function(){
const cv=document.getElementById('cv'), V3=THREE.Vector3;
const renderer=new THREE.WebGLRenderer({canvas:cv,antialias:false});
renderer.shadowMap.enabled=true; renderer.shadowMap.type=THREE.PCFSoftShadowMap; renderer.outputEncoding=THREE.sRGBEncoding;
const scene=new THREE.Scene(); scene.background=new THREE.Color(0xc9b39a); scene.fog=new THREE.Fog(0xcbb8a2,36,130);
const camera=new THREE.PerspectiveCamera(37,16/10,0.5,300);
let rs=7; const rnd=()=>{ rs=(rs*16807)%2147483647; return rs/2147483647; };

// ===== 1) CESTA: křivka v rovině XZ
const curve=new THREE.CatmullRomCurve3([[-14,0],[10,-5],[34,4],[58,-6],[84,3],[108,-5],[132,2],[156,-3]].map(p=>new V3(p[0],0,p[1])));
const L=curve.getLength();
const posAt=s=>curve.getPointAt(Math.max(0,Math.min(1,s/L)));
const tanAt=s=>curve.getTangentAt(Math.max(0,Math.min(1,s/L)));
function nearNormal(s){ const t=tanAt(s); const n=new V3(t.z,0,-t.x); if(n.z<0) n.negate(); return n.normalize(); } // míří ke kameře (+z)

// ===== 2) SVĚTLO: teplé nízké slunce + hemisféra, měkké stíny
scene.add(new THREE.HemisphereLight(0xfff1dc,0x7d8c4a,0.72));
const sun=new THREE.DirectionalLight(0xffcf9e,1.7); sun.castShadow=true; sun.shadow.mapSize.set(2048,2048);
Object.assign(sun.shadow.camera,{left:-24,right:24,top:24,bottom:-24,near:1,far:70}); sun.shadow.bias=-0.0006; sun.shadow.radius=4; scene.add(sun); scene.add(sun.target);

// ===== 3) SDÍLENÝ ŠUM: stejné pole maluje zem i řídí trávu -> tráva splývá s podkladem
function h2(x,y){ const s=Math.sin(x*127.1+y*311.7)*43758.5453; return s-Math.floor(s); }
function vn(x,y){ const ix=Math.floor(x),iy=Math.floor(y),fx=x-ix,fy=y-iy,u=fx*fx*(3-2*fx),v=fy*fy*(3-2*fy);
  return (h2(ix,iy)*(1-u)+h2(ix+1,iy)*u)*(1-v)+(h2(ix,iy+1)*(1-u)+h2(ix+1,iy+1)*u)*v; }
function fbm(x,y){ return vn(x,y)*.55+vn(x*2.1+7,y*2.1+3)*.3+vn(x*4.3+1,y*4.3+9)*.15; }
const sm=(a,b,x)=>{ const t=Math.max(0,Math.min(1,(x-a)/(b-a))); return t*t*(3-2*t); };
// dry = suchá žlutavá místa, h = výška trsů, dens = hustota (řídká místa = holá hlína), fl = kde rostou kytky
function patch(x,z){ const a=fbm(x/10,z/10); return {dry:sm(.5,.74,a), h:.72+.62*fbm(x/6+20,z/6), dens:.18+.82*sm(.18,.34,fbm(x/7+50,z/7+9)), fl:sm(.48,.62,fbm(x/8+90,z/8+40))}; }
const GX0=-40,GX1=200,GZ0=-62,GZ1=34;
const gcol=(dry,bare,n)=>{ const lush=[74,102,44],mid=[92,116,52],dr=[140,132,74],soil=[112,92,64];
  return [0,1,2].map(i=>{ let v=lush[i]+(dr[i]-lush[i])*dry; v+=(mid[i]-v)*.25; v+=(soil[i]-v)*(1-bare)*.7; return v*(0.9+n*.2); }); };

// ===== 4) ZEM: namalovaná textura 5 px/m ze stejného šumu
let groundMat;
(function(){
  const PPM=5, W=(GX1-GX0)*PPM, H=(GZ1-GZ0)*PPM, c=document.createElement('canvas'); c.width=W; c.height=H; const g=c.getContext('2d'), img=g.createImageData(W,H);
  for(let j=0;j<H;j++) for(let i=0;i<W;i++){ const x=GX0+(i+.5)/PPM, z=GZ0+(j+.5)/PPM, p=patch(x,z), n=h2(i*.7,j*1.3), col=gcol(p.dry,sm(0,.7,p.dens*1.4),n), o=(j*W+i)*4;
    img.data[o]=col[0]; img.data[o+1]=col[1]; img.data[o+2]=col[2]; img.data[o+3]=255; }
  g.putImageData(img,0,0);
  const t=new THREE.CanvasTexture(c); t.encoding=THREE.sRGBEncoding; t.anisotropy=4;
  const base=new THREE.Mesh(new THREE.PlaneGeometry(700,500),new THREE.MeshStandardMaterial({color:0x5a6a38,roughness:1})); base.rotation.x=-Math.PI/2; base.position.set(70,-.03,-20); base.receiveShadow=true; scene.add(base);
  groundMat=new THREE.MeshStandardMaterial({map:t,roughness:1});
  const gr=new THREE.Mesh(new THREE.PlaneGeometry(GX1-GX0,GZ1-GZ0),groundMat); gr.rotation.x=-Math.PI/2; gr.position.set((GX0+GX1)/2,0,(GZ0+GZ1)/2); gr.receiveShadow=true; scene.add(gr);
})();

// ===== 5) DISTANCE FIELD cesty: R = vzdálenost od osy cesty / 7 m, 6 texelů na metr
const PF=6;
const pathTex=(function(){
  const W=Math.round((GX1-GX0)*PF), Hh=Math.round((GZ1-GZ0)*PF), pts=[];
  for(let s=-50;s<=L+50;s+=1){ const sc=Math.max(0,Math.min(L,s)), p=posAt(sc), ex=s<0?s:(s>L?s-L:0); pts.push([p.x+ex,p.z]); }
  const c=document.createElement('canvas'); c.width=W; c.height=Hh; const g=c.getContext('2d'), img=g.createImageData(W,Hh), n=pts.length;
  function seg(px,pz,a,b){ const dx=b[0]-a[0], dz=b[1]-a[1], t=Math.max(0,Math.min(1,((px-a[0])*dx+(pz-a[1])*dz)/(dx*dx+dz*dz))); return Math.hypot(px-a[0]-dx*t,pz-a[1]-dz*t); }
  for(let i=0;i<W;i++){ const x=GX0+(i+.5)/PF; let lo=0,hi=n-1; while(hi-lo>1){ const m=(lo+hi)>>1; if(pts[m][0]<x) lo=m; else hi=m; } const k0=Math.max(0,lo-10), k1=Math.min(n-2,lo+10);
    for(let j=0;j<Hh;j++){ const z=GZ0+(j+.5)/PF; let d=99; for(let k=k0;k<=k1;k++){ const q=seg(x,z,pts[k],pts[k+1]); if(q<d) d=q; }
      const o=(j*W+i)*4; img.data[o]=Math.min(255,d/7*255); img.data[o+3]=255; } }
  g.putImageData(img,0,0); const t=new THREE.CanvasTexture(c); t.minFilter=THREE.LinearFilter; t.generateMipmaps=false; return t;
})();
// dlaždicový šum hlíny: R = jemný zrnitý, G = měkké skvrny, B = řídké kamínky
const dirtTex=(function(){
  const S=256, c=document.createElement('canvas'); c.width=c.height=S; const g=c.getContext('2d'), img=g.createImageData(S,S);
  const hh=(x,y,P,sd)=>{ x=((x%P)+P)%P; y=((y%P)+P)%P; const s=Math.sin(x*127.1+y*311.7+sd*17.3)*43758.5453; return s-Math.floor(s); };
  const vp=(x,y,P,sd)=>{ const ix=Math.floor(x),iy=Math.floor(y),fx=x-ix,fy=y-iy,u=fx*fx*(3-2*fx),v=fy*fy*(3-2*fy);
    return (hh(ix,iy,P,sd)*(1-u)+hh(ix+1,iy,P,sd)*u)*(1-v)+(hh(ix,iy+1,P,sd)*(1-u)+hh(ix+1,iy+1,P,sd)*u)*v; };
  for(let j=0;j<S;j++) for(let i=0;i<S;i++){ const o=(j*S+i)*4;
    const r=hh(i,j,S,1)*.6+vp(i/3,j/3,S/3,2)*.4;
    const gg=vp(i/32,j/32,8,3)*.5+vp(i/16,j/16,16,4)*.3+vp(i/8,j/8,32,5)*.2;
    const pb=Math.pow(vp(i/5,j/5,S/5,6),5)*3.2+(hh(i,j,S,7)>.985?.5:0);
    img.data[o]=r*255; img.data[o+1]=gg*255; img.data[o+2]=Math.min(1,pb)*255; img.data[o+3]=255; }
  g.putImageData(img,0,0); const t=new THREE.CanvasTexture(c); t.wrapS=t.wrapT=THREE.RepeatWrapping; t.anisotropy=4; return t;
})();
// ===== 6) SHADER ZEMĚ: jádro cesty (písek), lem (hlína prosvítající trávou), vlhčí okraj, kamínky, flíčky trávy v cestě
(function(){
  const U={uPath:{value:pathTex},uDirt:{value:dirtTex},uGrid:{value:new THREE.Vector4(GX0,GZ0,GX1-GX0,GZ1-GZ0)}};
  groundMat.onBeforeCompile=sh=>{ Object.assign(sh.uniforms,U);
    sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vW;').replace('#include <begin_vertex>','#include <begin_vertex>\nvW=(modelMatrix*vec4(position,1.0)).xyz;');
    sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vW;\nuniform sampler2D uPath,uDirt;\nuniform vec4 uGrid;')
      .replace('#include <map_fragment>',`#include <map_fragment>
      {
        vec2 puv=vec2((vW.x-uGrid.x)/uGrid.z,1.-(vW.z-uGrid.y)/uGrid.w);
        float d=texture2D(uPath,puv).r*7.0;
        vec3 n1=texture2D(uDirt,vW.xz*.09).rgb, n2=texture2D(uDirt,vW.xz*.31+.37).rgb, n3=texture2D(uDirt,vW.xz*1.3+.11).rgb, n4=texture2D(uDirt,vW.xz*3.9+.53).rgb;
        float wob=(n1.g-.5)*1.15+(n2.g-.5)*.55;
        float e=d+wob;
        float core=1.-smoothstep(.62,1.28,e);
        float fringe=1.-smoothstep(.95,2.7,e+(n2.r-.5)*.8);
        vec3 grass=diffuseColor.rgb;
        vec3 sand=mix(vec3(.40,.32,.21),vec3(.47,.39,.27),n1.g)*(.9+.2*n3.r);
        sand=mix(sand,sand*.68,smoothstep(.6,.95,n3.b)*.55); sand*=.9+.22*n4.r; sand=mix(sand,sand*1.35,smoothstep(.93,.99,n4.b)*.8);
        sand=mix(sand,sand*vec3(.82,.78,.70),smoothstep(.1,1.,e)*.8);
        vec3 soil=grass*vec3(.78,.66,.5);
        float specks=smoothstep(.45,.85,n2.r*.6+n3.r*.4);
        vec3 c=mix(grass,soil,fringe*(.28+.4*specks));
        c=mix(c,sand,core*(.75+.25*smoothstep(.2,.9,n2.g)));
        c=mix(c,grass*.95,core*smoothstep(.82,.97,n3.r*.55+n1.r*.45)*.5);
        diffuseColor.rgb=c;
      }`); };
  groundMat.customProgramCacheKey=()=>'ground-path'; groundMat.needsUpdate=true;
})();

// ===== 7) MATERIÁL TRÁVY: MeshStandardMaterial + onBeforeCompile (vítr, poryvy, šlapání, tmavé kořeny, světlé špičky, lehká "translucence")
const GU={uTime:{value:0},uWind:{value:1},uChar:{value:[new V3(1e5,1e5,.6),new V3(1e5,1e5,.6),new V3(1e5,1e5,.6)]}}; // uChar: (x, z, poloměr) postav
function grassMat(){
  const m=new THREE.MeshStandardMaterial({vertexColors:true,side:THREE.DoubleSide,roughness:.82,metalness:0});
  m.onBeforeCompile=sh=>{ Object.assign(sh.uniforms,GU);
    sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nattribute float aH;\nvarying float vH;\nuniform float uTime,uWind;\nuniform vec3 uChar[3];')
      .replace('#include <begin_vertex>','#include <begin_vertex>\nvH=aH;')
      .replace('#include <project_vertex>',`
      vec4 wp=vec4(transformed,1.0);
      #ifdef USE_INSTANCING
        wp=instanceMatrix*wp;
      #endif
      float hh=aH*aH;
      float ph=wp.x*.31+wp.z*.23;
      float gust=sin(uTime*.5-wp.x*.08+wp.z*.04); gust=max(gust,0.); gust*=gust;
      float sw=sin(uTime*1.7+ph)*.06+sin(uTime*2.9+ph*2.3+1.3)*.03+gust*uWind*.16+uWind*.02;
      wp.x+=sw*hh*1.0; wp.z+=sw*hh*.35+sin(uTime*2.1+ph*1.7)*.015*hh;
      for(int i=0;i<3;i++){ vec2 d=wp.xz-uChar[i].xy; float dist=length(d); float f=1.-smoothstep(0.,uChar[i].z,dist); f*=f;
        wp.xz+=d/(dist+.001)*f*.42*hh; wp.y-=f*.14*hh; }
      vec4 mvPosition=modelViewMatrix*wp;
      gl_Position=projectionMatrix*mvPosition;`);
    sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nvarying float vH;')
      .replace('#include <color_fragment>','#include <color_fragment>\n{ float gg=vH>.97?.92:smoothstep(0.,1.,vH); diffuseColor.rgb*=mix(vec3(.52,.62,.40),vec3(1.12,1.14,.84),gg); }')
      .replace('#include <normal_fragment_begin>',THREE.ShaderChunk.normal_fragment_begin.replace('float faceDirection = gl_FrontFacing ? 1.0 : - 1.0;','float faceDirection = 1.0;'))
      .replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\ntotalEmissiveRadiance+=diffuseColor.rgb*vec3(.55,.5,.18)*(vH>.97?0.:vH*vH)*.20;'); };
  m.customProgramCacheKey=()=>'meadow';
  return m;
}
const grassM=grassMat();
// ===== 8) GEOMETRIE TRSU: nb stébel, každé 3 segmenty, zužující se, zahnuté (lean + bend), atribut aH = výška 0..1
function bladeGeo(seed,nb,Hs){
  let q=seed; const r=()=>{ q=(q*16807)%2147483647; return q/2147483647; };
  const pos=[],nor=[],aH=[],col=[],idx=[]; let base=0; const SEG=3;
  for(let b=0;b<nb;b++){
    const ang=r()*6.283, rad=Math.sqrt(r())*.12, cx=Math.cos(ang)*rad, cz=Math.sin(ang)*rad;
    const yaw=ang+(r()-.5)*2.2, cy=Math.cos(yaw), sy=Math.sin(yaw);
    const H=(.30+r()*.30)*Hs, W=.030+r()*.016, lean=.12+r()*.45, bend=.25+r()*.55, shade=.88+r()*.24;
    const place=(lx,ly,lz)=>[cx+lx*cy+lz*sy, ly, cz-lx*sy+lz*cy];
    const rotN=(nx,ny,nz)=>{ const v=[nx*cy+nz*sy, ny, -nx*sy+nz*cy]; const l=Math.hypot(...v); return v.map(a=>a/l); };
    for(let k=0;k<=SEG;k++){ const h=k/SEG, y=H*h, z=H*(lean*h+bend*h*h), w=k<SEG?W*(1-Math.pow(h,1.6)*.85)*.5:0;
      const sides=k<SEG?[-1,1]:[0];
      for(const s of sides){ pos.push(...place(s*w,y,z)); nor.push(...rotN(s*.5,.55+.55*h,.55*(1-h*.4))); aH.push(h); col.push(shade,shade,shade); } }
    const rows=[]; let o=base; for(let k=0;k<SEG;k++){ rows.push(o); o+=2; } const tip=o;
    for(let k=0;k<SEG-1;k++){ const a=rows[k],c=rows[k+1]; idx.push(a,a+1,c, a+1,c+1,c); }
    { const a=rows[SEG-1]; idx.push(a,a+1,tip); }
    base=tip+1;
  }
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3)); g.setAttribute('normal',new THREE.Float32BufferAttribute(nor,3));
  g.setAttribute('aH',new THREE.Float32BufferAttribute(aH,1)); g.setAttribute('color',new THREE.Float32BufferAttribute(col,3)); g.setIndex(idx); return g;
}
// kytka: stonek ze 3 segmentů + plochý 7cípý květ (aH=1 -> shader ho netónuje)
function flowerGeo(seed,petal,centre,Hh){
  let q=seed; const r=()=>{ q=(q*16807)%2147483647; return q/2147483647; };
  const pos=[],nor=[],aH=[],col=[],idx=[];
  const H=Hh*(.9+r()*.2), lean=.12+r()*.2, bend=.2, SEG=3;
  const P=(h)=>[0,H*h,H*(lean*h+bend*h*h)];
  for(let k=0;k<=SEG;k++){ const h=k/SEG*.94, p=P(h); for(const s of [-1,1]){ pos.push(s*.006,p[1],p[2]); nor.push(s*.4,.6,.7); aH.push(h*.92); col.push(.34,.55,.22); } }
  for(let k=0;k<SEG;k++){ const a=k*2; idx.push(a,a+1,a+2,a+1,a+3,a+2); }
  const top=P(.94), hb=pos.length/3, RN=7, tilt=.75;
  pos.push(top[0],top[1]+.008,top[2]+.008); nor.push(0,1,.3); aH.push(1); col.push(...centre);
  for(let i=0;i<RN;i++){ const a=i/RN*6.283, rr=.07, x=Math.cos(a)*rr, zz=Math.sin(a)*rr;
    pos.push(top[0]+x, top[1]+zz*Math.sin(tilt)*.6, top[2]+zz*Math.cos(tilt)*.9); nor.push(0,1,.5); aH.push(1); col.push(...petal); }
  for(let i=0;i<RN;i++) idx.push(hb,hb+1+i,hb+1+(i+1)%RN);
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3)); g.setAttribute('normal',new THREE.Float32BufferAttribute(nor,3));
  g.setAttribute('aH',new THREE.Float32BufferAttribute(aH,1)); g.setAttribute('color',new THREE.Float32BufferAttribute(col,3)); g.setIndex(idx); return g;
}
const TUFTS=[bladeGeo(3,7,1),bladeGeo(17,9,.85),bladeGeo(29,6,1.2)];
const FLOW=[flowerGeo(5,[.95,.95,.9],[.95,.75,.2],.5),flowerGeo(9,[.95,.78,.15],[.8,.5,.1],.42),flowerGeo(13,[.55,.4,.8],[.9,.85,.5],.5)];
const srgb=(r,g,b)=>new THREE.Color(r/255,g/255,b/255).convertSRGBToLinear();

// ===== 9) ROZMÍSTĚNÍ: úseky po 10 m podél cesty, 22 kandidátů/m², hustota z patch() + vzdálenosti od cesty, InstancedMesh na variantu
const meadow=[]; const CHS=10, LAT0=-19, LAT1=14;
(function(){
  const nCh=Math.ceil(L/CHS)+2, d=new THREE.Object3D(), c=new THREE.Color();
  for(let k=-1;k<nCh;k++){
    const grp=new THREE.Group(), per=[[],[],[]], fl=[[],[],[]], s0=k*CHS, cand=Math.round(CHS*(LAT1-LAT0)*22);
    for(let i=0;i<cand;i++){
      const s=s0+rnd()*CHS, lat=LAT0+rnd()*(LAT1-LAT0), sc=Math.max(0,Math.min(L,s)), p=posAt(sc), nn=nearNormal(sc), ext=s<0?s:(s>L?s-L:0);
      const x=p.x+nn.x*lat+ext, z=p.z+nn.z*lat, al=Math.abs(lat);
      let dens=al<.9?0:Math.min(1,(al-.9)/2.3);              // holá cesta do 0.9 m, plná hustota od 3.2 m
      const pt=patch(x,z); dens*=pt.dens;
      if(lat>9) dens*=Math.max(0,1-(lat-9)/4.5);              // řídne těsně před kamerou
      if(lat<-12) dens*=Math.max(.35,1-(-lat-12)/8);          // v dálce řidší (šetří výkon)
      if(rnd()>dens*.8) continue;
      const hs=pt.h*(.8+rnd()*.45)*(al<3.2?.4+.6*(al-.9)/2.3:1); // u cesty nižší, sešlapané
      per[Math.floor(rnd()*3)].push([x,z,hs,rnd()*6.283,pt.dry,rnd()]);
      if(pt.fl>.01 && rnd()<pt.fl*.2*(al<3?.4:1)) fl[Math.floor(rnd()*3)].push([x+(rnd()-.5)*.4,z+(rnd()-.5)*.4,.85+rnd()*.4,rnd()*6.283]);
    }
    per.forEach((arr,vi)=>{ if(!arr.length) return; const im=new THREE.InstancedMesh(TUFTS[vi],grassM,arr.length); im.frustumCulled=false; im.receiveShadow=true;
      arr.forEach((t,i)=>{ d.position.set(t[0],0,t[1]); d.rotation.set(0,t[3],0); d.scale.set(t[2]*(.9+t[5]*.3),t[2],t[2]*(.9+t[5]*.3)); d.updateMatrix(); im.setMatrixAt(i,d.matrix);
        const dry=Math.min(1,Math.max(0,t[4]+(t[5]-.5)*.35)); c.copy(srgb(104+46*dry+(t[5]-.5)*20, 136+2*dry+(t[5]-.5)*18, 62+6*dry)); im.setColorAt(i,c); });
      grp.add(im); });
    fl.forEach((arr,vi)=>{ if(!arr.length) return; const im=new THREE.InstancedMesh(FLOW[vi],grassM,arr.length); im.frustumCulled=false; im.receiveShadow=true;
      arr.forEach((t,i)=>{ d.position.set(t[0],0,t[1]); d.rotation.set(0,t[3],0); d.scale.setScalar(t[2]); d.updateMatrix(); im.setMatrixAt(i,d.matrix); im.setColorAt(i,c.setRGB(1,1,1)); }); grp.add(im); });
    const mid=posAt(Math.max(0,Math.min(L,s0+CHS/2))); grp.userData.x=mid.x+(s0+CHS/2<0?s0+CHS/2:0); grp.visible=false; scene.add(grp); meadow.push(grp);
  }
})();
function updateMeadow(cx,t){ GU.uTime.value=t; meadow.forEach(g=>{ g.visible=Math.abs(g.userData.x-cx)<24; }); } // vidět jen úseky ±24 m od kamery

// ===== 10) TILT-SHIFT: render do RT, pak 24-tap bokeh rozmazání mimo vodorovný pás + vinětace
const RT=THREE.WebGLMultisampleRenderTarget||THREE.WebGLRenderTarget; const rt=new RT(16,16);
const postCam=new THREE.OrthographicCamera(-1,1,1,-1,0,1), postScene=new THREE.Scene();
const postMat=new THREE.ShaderMaterial({uniforms:{t:{value:null},res:{value:new THREE.Vector2(1,1)},focus:{value:.5},band:{value:.17},strength:{value:1.5},sat:{value:1.0},vig:{value:.45}},
  vertexShader:'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}',
  fragmentShader:'uniform sampler2D t;uniform vec2 res;uniform float focus,band,strength,sat,vig;varying vec2 vUv;void main(){float d=max(0.,abs(vUv.y-focus)-band);float rad=min(d*strength*60.,14.)*res.y/700.;vec3 c=vec3(0.);for(int i=0;i<24;i++){float a=float(i)*2.39996;float r=sqrt(float(i)/24.)*rad;c+=texture2D(t,vUv+vec2(cos(a),sin(a))*r/res).rgb;}c/=24.;float l=dot(c,vec3(.299,.587,.114));c=mix(vec3(l),c,sat);float vg=smoothstep(1.15,.35,length((vUv-.5)*vec2(1.25,1.)));c*=mix(1.,vg,vig);gl_FragColor=vec4(c,1.);}'});
postScene.add(new THREE.Mesh(new THREE.PlaneGeometry(2,2),postMat));
function resize(){ const w=innerWidth,h=innerHeight,dpr=Math.min(devicePixelRatio||1,1.5); renderer.setPixelRatio(dpr); renderer.setSize(w,h,false); camera.aspect=w/h; camera.updateProjectionMatrix(); rt.setSize(Math.round(w*dpr),Math.round(h*dpr)); postMat.uniforms.res.value.set(w*dpr,h*dpr); }
addEventListener('resize',resize); resize();

// ===== 11) KAMERA: nakloněný pohled shora (6.6 m nad, 9.6 m před cílem), slunce jede s kamerou
let s=6;
function frame(now){
  const t=now/1000; s=(s+0.02)%(L-10);
  const tgt=posAt(s); tgt.y=1.7;
  camera.position.set(tgt.x+Math.sin(t*.12)*.6,tgt.y+6.6,tgt.z+9.6); camera.lookAt(tgt);
  sun.position.set(tgt.x-13,tgt.y+15,tgt.z+9); sun.target.position.copy(tgt); sun.target.updateMatrixWorld();
  // šlapání: sem dej pozice postav, např. GU.uChar.value[0].set(x,z,.65)
  updateMeadow(tgt.x,t);
  renderer.setRenderTarget(rt); renderer.render(scene,camera); postMat.uniforms.t.value=rt.texture; renderer.setRenderTarget(null); renderer.render(postScene,postCam);
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
})();
</script></body></html>
```

## Převod do Godotu 4

- **Trsy:** vygeneruj stejné 3 trsy přes `SurfaceTool`/`ArrayMesh` (stejný algoritmus `bladeGeo`) a `aH` ulož do `UV.y` (nebo `CUSTOM0`). Případně je vymodeluj v Blenderu a výšku dej do UV.
- **Instancování:** `MultiMeshInstance3D` na variantu a úsek 10 m, `use_colors = true`, barvu instance nastav stejnou rovnicí (barvy jsou sRGB 0–255, Godot je chce v sRGB `Color8`, převod do lineáru udělá sám). Úseky mimo ±24 m schovávej, nebo použij `visibility_range_end`.
- **Shader trávy** (`shader_type spatial; render_mode cull_disabled;`):

```glsl
shader_type spatial;
render_mode cull_disabled;
uniform float wind = 1.0;
uniform vec3 chars[3]; // x, z, poloměr; jinak (1e5, 1e5, .6)
varying float vH;
void vertex() {
    vH = UV.y;
    vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float hh = vH * vH, t = TIME, ph = wp.x * .31 + wp.z * .23;
    float gust = max(sin(t * .5 - wp.x * .08 + wp.z * .04), 0.); gust *= gust;
    float sw = sin(t * 1.7 + ph) * .06 + sin(t * 2.9 + ph * 2.3 + 1.3) * .03 + gust * wind * .16 + wind * .02;
    wp.x += sw * hh; wp.z += sw * hh * .35 + sin(t * 2.1 + ph * 1.7) * .015 * hh;
    for (int i = 0; i < 3; i++) {
        vec2 d = wp.xz - chars[i].xy; float dist = length(d);
        float f = 1. - smoothstep(0., chars[i].z, dist); f *= f;
        wp.xz += d / (dist + .001) * f * .42 * hh; wp.y -= f * .14 * hh;
    }
    VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
    float gg = vH > .97 ? .92 : smoothstep(0., 1., vH);
    vec3 c = COLOR.rgb * mix(vec3(.52, .62, .40), vec3(1.12, 1.14, .84), gg);
    ALBEDO = c;
    ROUGHNESS = .82;
    EMISSION = c * vec3(.55, .5, .18) * (vH > .97 ? 0. : vH * vH) * .20;
    if (!FRONT_FACING) NORMAL = -NORMAL; // obě strany svítí stejně
}
```

- **Zem a cesta:** distance field i šum hlíny předpočítej (GDScript `Image` nebo vypeč jednou do PNG) a fragment shader země přepiš 1:1 (`texture2D` → `texture`, `vW` z `MODEL_MATRIX * VERTEX` ve vertex funkci). Barvu trávy pod tím ber z namalované textury podle `patch()`.
- **Světlo:** `DirectionalLight3D` barva `#ffcf9e`, energie ~1,7, stíny zapnuté (soft), `WorldEnvironment` s ambientem z barev hemisféry, mlha 36–130 m barvou `#cbb8a2`, tonemap Linear (nebo Filmic s nižší expozicí).
- **Tilt-shift:** buď vestavěné `CameraAttributesPractical` DOF (far/near blur podle vzdálenosti, ostrý pás na postavách), nebo věrněji full-screen quad s `hint_screen_texture` a tím samým 24-tap shaderem po obrazovce (`focus 0.5`, `band 0.17`, `strength 1.5`, vinětace 0,45).
- Kamera: Perspective FOV 37°, offset (0, 6.6, 9.6) od cíle, `look_at` cíle ve výšce 1,7 m.
