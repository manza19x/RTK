const RAR=[["Common","#6f7a8f",1,"50 %"],["Uncommon","#2b9a45",1.6,"25 %"],["Rare","#1f74f0",2.5,"13 %"],["Epic","#9a35ee",4,"7 %"],["Legendary","#d97a00",6.5,"3,2 %"],["Mythic","#e01e58",10,"1,3 %"],["Secret","#4b4470",16,"0,4 %"],["Divine","#c79400",25,"0,1 %"]];
// nombre, color, suelo, ingresos, altura, cielo arriba, horizonte, brillo, degradado de la sección
const BIO=[["Pradera","#8fd14f","#63b83a",1,"Desde el suelo","#1f6fdc","#86cdf5","#c8ff5a","#5da23a"],["Jungla","#2f9e63","#2f8a4c",30,"A 500 studs","#073f3f","#3fae78","#2dffb0","#16603f"],["Desierto","#f0b84e","#e0a552",900,"A 1.500 studs","#c44a22","#f0a850","#2fe9ff","#c97f2d"],["Glaciar","#a9e6f5","#8fcbe8",27000,"A 5.000 studs","#173f96","#5fa6de","#6fefff","#5fb3dc"],["Cielo","#7cc0ff","#a9c0f0",81e4,"A 15.000 studs","#2450c0","#f0a6c8","#7fe6ff","#4a80d8"],["Volcán","#b32f1c","#3a2228",243e5,"A 30.000 studs","#16060d","#a02a18","#ff7a14","#5a1414"],["Espacio","#4c3bb8","#40318f",729e6,"A 50.000 studs","#07051c","#4a2aa8","#ff4fe6","#22176a"],["Dimensión Secreta","#6d1a86","#2b1244",2187e7,"A 100.000 studs","#05020c","#8a1aa0","#2ffff0","#2a0a3c"]];
const txt=z=>z>5||z===2?"#ffffff":"#14102a",calm=matchMedia('(prefers-reduced-motion:reduce)').matches;
const lin=c=>new THREE.Color(c).convertSRGBToLinear(),mats={},rim={value:new THREE.Color('#fff')};
const [studN,studC]=(()=>{const S=128,H=new Float32Array(S*S),mk=()=>{const c=document.createElement('canvas');c.width=c.height=S;return c},a=mk(),b=mk(),x=a.getContext('2d'),y=b.getContext('2d'),A=x.createImageData(S,S),B=y.createImageData(S,S),st=(e,f,v)=>{v=Math.min(1,Math.max(0,(v-e)/(f-e)));return v*v*(3-2*v)};
 for(let j=0;j<S;j++)for(let i=0;i<S;i++)H[j*S+i]=1-st(.29,.35,Math.hypot((i+.5)/S-.5,(j+.5)/S-.5));
 for(let j=0;j<S;j++)for(let i=0;i<S;i++){const h=(u,v)=>H[((v+S)%S)*S+(u+S)%S],k=(j*S+i)*4,nx=(h(i-1,j)-h(i+1,j))*2.6,ny=(h(i,j+1)-h(i,j-1))*2.6,l=Math.hypot(nx,ny,1),r=Math.hypot((i+.5)/S-.5,(j+.5)/S-.5),e=Math.max(Math.abs(i/S-.5),Math.abs(j/S-.5));
  A.data.set([127.5+127.5*nx/l,127.5+127.5*ny/l,127.5+127.5/l,255],k);const c=255*(1-.2*st(.44,.34,r)*st(.3,.36,r)-.1*st(.485,.5,e));B.data.set([c,c,c,255],k)}
 x.putImageData(A,0,0);y.putImageData(B,0,0);return[a,b].map(c=>{const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.anisotropy=8;return t})})();
function std(c,liso,mundo){const m=new THREE.MeshStandardMaterial({color:lin(c).multiplyScalar(.84),roughness:.36,metalness:0,envMapIntensity:.6});if(!liso){m.map=studC;m.normalMap=studN}
 m.onBeforeCompile=s=>{s.uniforms.rimC=rim;if(mundo)s.vertexShader=s.vertexShader.replace('#include <uv_vertex>','vec3 es=vec3(length(instanceMatrix[0].xyz),length(instanceMatrix[1].xyz),length(instanceMatrix[2].xyz));vec2 q=abs(normal.y)>.5?es.xz:abs(normal.x)>.5?es.zy:es.xy;vUv=uv*max(vec2(1.),floor(q/4.+.5));');
  s.fragmentShader='uniform vec3 rimC;\n'+s.fragmentShader.replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\n{float f=clamp(1.-abs(dot(normalize(vViewPosition),normal)),0.,1.);totalEmissiveRadiance+=rimC*pow(f,3.)*.5;}')};m.customProgramCacheKey=()=>'s'+!!liso+!!mundo;return m}
const liso=c=>mats['liso'+c]=mats['liso'+c]||std(c,true),suelo=c=>mats['mundo'+c]=mats['mundo'+c]||std(c,false,true);
const mat=(c,n)=>mats[c+n]=mats[c+n]||(n?new THREE.MeshBasicMaterial({color:lin(c)}):std(c));
const geo={};function cube(w,h,d){const id=[w,h,d].join();return geo[id]=geo[id]||mk(w,h,d)}
function mk(w,h,d){const g=new THREE.BoxGeometry(1,1,1,3,3,3),p=g.attributes.position,n=g.attributes.normal,t=g.attributes.uv,C=v=>Math.max(1,Math.round(v/.72)),H=[w/2,h/2,d/2],r=Math.min(.13,Math.min(w,h,d)*.24);
 for(let i=0;i<p.count;i++){const a=[p.getX(i),p.getY(i),p.getZ(i)],q=[],o=[];
  a.forEach((u,k)=>{const s=Math.sign(u),m=H[k]-r;q[k]=s*m;o[k]=Math.abs(u)>.4?s:0});
  const l=Math.hypot(...o)||1;o.forEach((v,k)=>o[k]=v/l);{const f=[n.getX(i),n.getY(i),n.getZ(i)].findIndex(v=>Math.abs(v)>.5),[u,v]=f===0?[2,1]:f===1?[0,2]:[0,1];if(Math.min(H[u],H[v])*2<.5)t.setXY(i,0.02,0.02);else{const P=k=>(q[k]+o[k]*r)/(2*H[k])+.5;t.setXY(i,P(u)*C(2*H[u]),P(v)*C(2*H[v]))}}
  p.setXYZ(i,q[0]+o[0]*r,q[1]+o[1]*r,q[2]+o[2]*r);n.setXYZ(i,...o)}
 return g}
const stud=new THREE.CylinderGeometry(.5,.5,1,12),uno=new THREE.BoxGeometry(1,1,1);
const halo=(()=>{const c=document.createElement('canvas');c.width=c.height=64;const x=c.getContext('2d'),g=x.createRadialGradient(32,32,0,32,32,32);g.addColorStop(0,'rgba(255,255,255,.9)');g.addColorStop(.35,'rgba(255,255,255,.28)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,64,64);return new THREE.CanvasTexture(c)})(),glows={};
const glowMat=c=>glows[c]=glows[c]||new THREE.SpriteMaterial({map:halo,color:lin(c),blending:THREE.AdditiveBlending,depthWrite:false,transparent:true,opacity:.3});
function build(a){const root=new THREE.Group,G={},sp=[];root.userData={G,a,sp};
 for(const [g,s,pos,c,rot,neon,st] of a.p){let q=G[g];const pv=a.piv[g]||[0,0,0];
  if(!q){q=G[g]=new THREE.Group;q.position.set(...pv);root.add(q)}
  const m=new THREE.Mesh(st?stud:cube(...s),st?liso(c):mat(c,neon));if(st)m.scale.set(...s);
  m.position.set(pos[0]-pv[0],pos[1]-pv[1],pos[2]-pv[2]);m.rotation.set(...rot.map(v=>v*Math.PI/180));m.castShadow=!neon;m.receiveShadow=!neon;q.add(m);
  if(neon){const w=new THREE.Sprite(glowMat(c)),r=Math.max(.6,Math.cbrt(s[0]*s[1]*s[2])*2.6);w.scale.set(r+s[0]*.7,r+s[1]*.7,1);w.position.copy(m.position);q.add(w);sp.push(w)}}
 return root}
function pose(o,t){const {G,a}=o.userData,k=t*2.2*a.v,S=Math.sin(k),C=Math.cos(k),up=Math.max(0,S);
 const r=(n,x=0,y=0,z=0)=>G[n]&&a.piv[n]&&G[n].rotation.set(x,y,z);
 o.position.y=0;o.rotation.z=0;o.scale.y=1+S*.012;
 r('Head',S*.05,C*.08);r('Tail',0,S*.22);r('Tail2',Math.max(0,S)*.12);r('WingL',0,0,S*.08);r('WingR',0,0,-S*.08);r('Extra',0,k*.4);
 // partes de monstruo: mandíbulas, cabezas, cuerpo en onda, tentáculos, alas dobles y orbes
 r('Jaw',-.1-up*.22);r('Jaw2',-.1-Math.max(0,Math.sin(k+2))*.3);r('Jaw3',-.1-Math.max(0,Math.sin(k+4))*.3);r('Jaw4',-Math.max(0,Math.sin(k+1))*.3);r('Jaw5',-Math.max(0,Math.sin(k+3))*.3);
 for(let i=2;i<6;i++)r('Head'+i,Math.sin(k+i*1.3)*.09,Math.cos(k*.8+i)*.12,Math.sin(k*.7+i*2)*.06);
 for(let i=1;i<9;i++)if(G['Seg'+i]){const q=G['Seg'+i],p=a.piv['Seg'+i];if(p){q.position.set(p[0]+Math.sin(k-i*.75)*i*.13,p[1]+Math.cos(k-i*.6)*i*.05,p[2]);q.rotation.y=Math.cos(k-i*.75)*.14}}
 ['Tent','Tent2','Tent3','Tent4'].forEach((n,i)=>{const w=Math.sin(k+i*1.4)*.2;r(n+'L',w*.7,0,w);r(n+'R',w*.7,0,-w)});
 r('Wing2L',0,0,Math.sin(k-.7)*.2);r('Wing2R',0,0,-Math.sin(k-.7)*.2);r('Wing3L',0,0,Math.sin(k-1.4)*.2);r('Wing3R',0,0,-Math.sin(k-1.4)*.2);
 if(G.Orb){const flat=/Medusa|Manta|DragonCosmico|Quimera|Serafin|Cuervo|Tortuga|Ballena/.test(a.id);flat?r('Orb',0,k*.35):r('Orb',0,0,k*.35)}r('Halo',0,0,k*.16);r('Aura',S*.05,k*.28);r('Orb2',0,/Leon/.test(a.id)?0:-k*.25,/Leon/.test(a.id)?-k*.25:.14);
 switch(a.s){
 case'wag':r('Tail',0,Math.sin(k*4)*.6);r('Head',0,0,S*.14);break;
 case'hop':case'swing':o.position.y=up*1.1;r('LegBL',-up*.5);r('LegBR',-up*.5);r('WingR',0,0,S*.35);break;
 case'waddle':o.rotation.z=S*.12;r('WingL',0,0,-up*.5);r('WingR',0,0,up*.5);break;
 case'flap':{const f=Math.sin(k*3)*.35;r('WingL',0,0,f-.2);r('WingR',0,0,.2-f);o.position.y=.15+C*.12;break}
 case'hoverwings':{const f=Math.sin(k*9)*.12;r('WingL',0,.1,-.25+f);r('WingR',0,-.1,.25-f);r('Extra',0,0,k*.4);o.position.y=.3+S*.2;break}
 case'claws':r('WingL',0,S*.2);r('WingR',0,-S*.2);r('Tail',S*.14);break;
 case'pound':r('WingL',-Math.max(0,Math.sin(k*3))*.6);r('WingR',-Math.max(0,-Math.sin(k*3))*.6);break;
 case'stomp':r('LegFL',-up*.5);r('Head',S*.1);break;
 case'prowl':r('LegFL',S*.3);r('LegBR',S*.3);r('LegFR',-S*.3);r('LegBL',-S*.3);break;
 case'snap':r('Tail2',-up*.25);r('Head',-up*.14);break;
 case'trunk':r('Tail2',-up*.35,S*.12);break;
 case'headspin':r('Head',0,Math.sin(k*.5)*1.4);break;
 case'swim':o.position.y=.5+S*.35;r('Tail',S*.3);r('WingL',0,0,S*.35);r('WingR',0,0,-S*.35);r('Head',C*.07);r('Extra',0,k*.4);break;
 case'balance':r('Head',0,0,S*.1);r('Extra',k*.6,0,S*.1);break;
 case'fan':r('Tail',-.1+S*.09);break;
 case'chew':r('Head',Math.sin(k*3)*.05,S*.1);break;
 case'fly':{const f=Math.sin(k*2.2);r('WingL',0,0,f*.45-.1);r('WingR',0,0,.1-f*.45);r('Wing2L',0,0,Math.sin(k*2.2-.6)*.35);r('Wing2R',0,0,-Math.sin(k*2.2-.6)*.35);o.position.y=.5-f*.28;r('Tail',C*.12);break}
 case'float':o.position.y=.5+S*.4;r('WingL',0,0,S*.3);r('WingR',0,0,-S*.3);r('Wing2L',0,0,Math.sin(k-.8)*.4);r('Wing2R',0,0,-Math.sin(k-.8)*.4);break;
 case'roar':r('Head',S*.09,C*.1);r('WingL',0,S*.12,S*.16);r('WingR',0,-S*.12,-S*.16);r('Tail',0,S*.3);break;
 case'crawl':r('LegFL',S*.35);r('LegBR',S*.35);r('LegFR',-S*.35);r('LegBL',-S*.35);r('Head',0,C*.12);break;
 case'gallop':{const g=Math.sin(k*2);r('LegFL',g*.45);r('LegFR',g*.3);r('LegBL',-g*.45);r('LegBR',-g*.3);r('WingL',0,0,S*.3);r('WingR',0,0,-S*.3);o.position.y=Math.max(0,g)*.5;break}
 case'charge':r('Head',-up*.25);r('LegFL',-Math.max(0,Math.sin(k*3))*.5);break;
 case'slam':r('WingL',up*1.1);r('WingR',Math.max(0,-S)*1.1);r('Head',S*.08,C*.12);break;
 case'wobble':o.rotation.z=S*.09;r('Head',0,0,-S*.16);r('WingL',up*.9);r('WingR',Math.max(0,-S)*.9);r('Wing2L',C*.4);r('Wing2R',-C*.4);break;
 case'slither':r('Head',0,S*.3,C*.1);r('Tail',0,Math.sin(k*9)*.15);break;
 case'alert':r('Head',0,Math.sign(S)*Math.min(1,Math.abs(S)*4)*.45);break;
 case'curl':r('Tail',C*.08,S*.35);break}}
// rugido: se levanta, abre todas las bocas y tiembla
function roar(o,u){const {G,a}=o.userData,e=u<.25?u/.25:u<.7?1:(1-u)/.3,j=Math.sin(u*90)*.03*e;o.rotation.set(e*.2,0,j);o.position.y+=e*.5;
 for(const n in G){if(!a.piv[n])continue;const g=G[n].rotation;if(/^Jaw/.test(n))g.x=-.62*e;else if(/^Head/.test(n)){g.x+=.24*e;g.z+=j*2}else if(/^Wing.*L$/.test(n))g.z-=.5*e;else if(/^Wing.*R$/.test(n))g.z+=.5*e;else if(/^Tent.*L$/.test(n))g.z-=.4*e;else if(/^Tent.*R$/.test(n))g.z+=.4*e;else if((n==='LegFL'||n==='LegFR')&&a.piv.LegBL)g.x+=.5*e;else if(n==='Tail2')g.x+=(a.id==='Cocodrilo'?-.5:.9)*e}}
