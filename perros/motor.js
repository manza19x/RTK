// Motor de dibujo: sombreado por pasos con sombras de color, contornos por casco invertido y posproceso por capas.
const V=(x,y,z)=>new THREE.Vector3(x,y,z),cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),mix=(a,b,k)=>a+(b-a)*k,sm=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)};
const azar=s=>{let a=s>>>0;return()=>{a=(a+0x6D2B79F5)>>>0;let t=a;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/4294967296}};
const lin=c=>new THREE.Color(c).convertSRGBToLinear();
const rampa=(()=>{const d=new Uint8Array([0,0,0,150,255,255]);const t=new THREE.DataTexture(d,6,1,THREE.LuminanceFormat);t.minFilter=t.magFilter=THREE.NearestFilter;t.needsUpdate=true;return t})();
const RIM={dir:{value:V(-.7,.35,-.6).normalize()},col:{value:lin('#ffe2b0')},f:{value:1}};
function lienzo(w,h,f){const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new THREE.CanvasTexture(c);t.encoding=THREE.sRGBEncoding;t.anisotropy=8;t.wrapS=t.wrapT=THREE.RepeatWrapping;return t}
// pinceladas: base + trazos translúcidos de tonos vecinos
function pincel(x,w,h,base,tonos,n,s,largo=60,grosor=14,ang=0){const r=azar(s);x.fillStyle=base;x.fillRect(0,0,w,h);x.lineCap='round';for(let i=0;i<n;i++){x.strokeStyle=tonos[Math.floor(r()*tonos.length)];x.globalAlpha=.08+r()*.2;x.lineWidth=grosor*(.3+r());const a=ang+(r()-.5)*.9,l=largo*(.4+r()),X=r()*w,Y=r()*h;x.beginPath();x.moveTo(X,Y);x.quadraticCurveTo(X+Math.cos(a)*l*.5+(r()-.5)*16,Y+Math.sin(a)*l*.5+(r()-.5)*16,X+Math.cos(a)*l,Y+Math.sin(a)*l);x.stroke()}x.globalAlpha=1}
function toon(o={}){const m=new THREE.MeshToonMaterial({color:lin(o.c||'#ffffff'),map:o.map||null,gradientMap:rampa,side:o.side||THREE.FrontSide,transparent:!!o.tr,opacity:o.op??1});m.onBeforeCompile=s=>{s.uniforms.rD=RIM.dir;s.uniforms.rC=RIM.col;s.uniforms.rF=RIM.f;s.uniforms.esp={value:o.esp||0};s.fragmentShader='uniform vec3 rD,rC;uniform float rF,esp;\n'+s.fragmentShader.replace('#include <emissivemap_fragment>',`#include <emissivemap_fragment>
 {vec3 v=normalize(vViewPosition);float f=1.-abs(dot(v,normal));vec3 d=normalize((viewMatrix*vec4(rD,0.)).xyz);float l=dot(normal,d);totalEmissiveRadiance+=rC*rF*step(.62,f+l*.25)*step(.12,l)*.85*float(${(o.rim??1).toFixed(2)})*mix(vec3(1.),diffuseColor.rgb,.4);
 if(esp>0.){vec3 h=normalize(d+v);totalEmissiveRadiance+=vec3(1.,.97,.9)*step(1.-esp,dot(normal,h))*.9;}}`)};m.customProgramCacheKey=()=>'t'+(o.esp||0)+'r'+(o.rim??1)+(o.map?1:0);return m}
const plano=(c,op)=>new THREE.MeshBasicMaterial({color:lin(c),transparent:op!=null,opacity:op??1,depthWrite:op==null});
// contorno: grosor en píxeles sobre 1920 de alto
const TINTA={h:{value:1920},nc:{value:new THREE.Color(0)},nd:{value:0}};
function tinta(px,c='#1d1220'){return new THREE.ShaderMaterial({side:THREE.BackSide,uniforms:{px:{value:px},h:TINTA.h,nc:TINTA.nc,nd:TINTA.nd,c:{value:lin(c)}},vertexShader:`attribute vec3 sn;uniform float px,h;varying float pr;void main(){vec4 q=vec4(position,1.);vec3 sn1=sn;
#ifdef USE_INSTANCING
q=instanceMatrix*q;sn1=mat3(instanceMatrix)*sn;
#endif
vec4 p=projectionMatrix*modelViewMatrix*q;vec3 n=normalize(normalMatrix*sn1);vec2 d=normalize((projectionMatrix*vec4(n,0.)).xy+1e-6);d.x*=projectionMatrix[1][1]/projectionMatrix[0][0]>0.?1.:1.;float k=clamp(14./p.w,.35,1.5);p.xy+=normalize(d)*vec2(projectionMatrix[0][0]/projectionMatrix[1][1],1.)*2./h*px*k*p.w;p.z+=.00035*p.w;pr=p.w;gl_Position=p;}`,fragmentShader:`uniform vec3 c,nc;uniform float nd;varying float pr;void main(){float f=1.-exp(-nd*nd*pr*pr);gl_FragColor=vec4(mix(c,nc,f),1.);}`})}
function suaves(g){const p=g.attributes.position,n=g.attributes.normal,M=new Map,o=new Float32Array(p.count*3),K=i=>Math.round(p.getX(i)*400)+','+Math.round(p.getY(i)*400)+','+Math.round(p.getZ(i)*400);for(let i=0;i<p.count;i++){const k=K(i),a=M.get(k)||[0,0,0];a[0]+=n.getX(i);a[1]+=n.getY(i);a[2]+=n.getZ(i);M.set(k,a)}for(let i=0;i<p.count;i++){const a=M.get(K(i)),l=Math.hypot(...a)||1;o[i*3]=a[0]/l;o[i*3+1]=a[1]/l;o[i*3+2]=a[2]/l}g.setAttribute('sn',new THREE.BufferAttribute(o,3));return g}
const T_={};function pieza(g,m,px=5,padre){const e=new THREE.Mesh(g,m);e.castShadow=e.receiveShadow=true;if(px){suaves(g);const k=T_[px]=T_[px]||tinta(px);const o=new THREE.Mesh(g,k);e.add(o)}if(padre)padre.add(e);return e}
// miembro: tubo curvo de radio variable, sección ovalada, pliegues y puntas redondeadas
function miembro(pts,rad,o={}){const c=new THREE.CatmullRomCurve3(pts.map(p=>V(...p)),false,'centripetal'),N=o.n||34,R=o.r||22,L=c.getLength(),fr=c.computeFrenetFrames(N,false),P=[],U=[],I=[];
 const rr=u=>{const q=u*(rad.length-1),i=Math.min(rad.length-2,Math.floor(q)),k=q-i;return mix(rad[i],rad[i+1],k*k*(3-2*k))};
 const X0=V(...(o.lado||[1,0,0]));for(let i=0;i<=N;i++){const u=i/N,p=c.getPointAt(u),t=c.getTangentAt(u);let b=X0.clone().addScaledVector(t,-X0.dot(t));if(b.length()<.05)b=fr.normals[i].clone();b.normalize();const n=t.clone().cross(b).normalize();let r=rr(u);const d0=u*L,d1=(1-u)*L,cap=(o.cap??.6);if(d0<r*cap)r*=Math.sqrt(1-(1-d0/(r*cap))**2)*.98+.02;if(o.cap2!==0&&d1<r*cap)r*=Math.sqrt(1-(1-d1/(r*cap))**2)*.98+.02;
  let f=1;for(const [a,am,w,fq] of o.pliegues||[])f+=am*Math.exp(-1*((u-a)/w)**2)*Math.sin(u*fq);
  for(let j=0;j<=R;j++){const a=j/R*Math.PI*2,q=p.clone().addScaledVector(b,Math.cos(a)*r*f*(o.sx||1)).addScaledVector(n,Math.sin(a)*r*f*(o.sz||1));P.push(q.x,q.y,q.z);U.push(j/R*(o.ru||1),u*(o.rv||1))}}
 for(let i=0;i<N;i++)for(let j=0;j<R;j++){const a=i*(R+1)+j,b=a+R+1;I.push(a,a+1,b,b,a+1,b+1)}
 const g=new THREE.BufferGeometry;g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(U,2));g.setIndex(I);if(o.def)defo(g,o.def);g.computeVertexNormals();cose(g,N,R);
 // orientación: que las normales miren hacia fuera
 {const n=g.attributes.normal,p=g.attributes.position,k=Math.floor(N/2)*(R+1),m=c.getPointAt(Math.floor(N/2)/N);if((p.getX(k)-m.x)*n.getX(k)+(p.getY(k)-m.y)*n.getY(k)+(p.getZ(k)-m.z)*n.getZ(k)<0){const x=g.index.array;for(let i=0;i<x.length;i+=3){const t=x[i];x[i]=x[i+1];x[i+1]=t}g.computeVertexNormals();cose(g,N,R)}}return g}
function cose(g,N,R){const n=g.attributes.normal;for(let i=0;i<=N;i++){const a=i*(R+1),b=a+R,x=n.getX(a)+n.getX(b),y=n.getY(a)+n.getY(b),z=n.getZ(a)+n.getZ(b),l=Math.hypot(x,y,z)||1;n.setXYZ(a,x/l,y/l,z/l);n.setXYZ(b,x/l,y/l,z/l)}}
function defo(g,f){const p=g.attributes.position,v=V(0,0,0);for(let i=0;i<p.count;i++){v.fromBufferAttribute(p,i);f(v);p.setXYZ(i,v.x,v.y,v.z)}g.computeVertexNormals();return g}
const bola=(f,w=56,h=40)=>{const g=defo(new THREE.SphereGeometry(1,w,h),f);cose(g,h,w);return g};
function recorta(g,fuera){const x=g.index.array,p=g.attributes.position,o=[],c=V(0,0,0),q=V(0,0,0);for(let i=0;i<x.length;i+=3){c.set(0,0,0);for(let k=0;k<3;k++)c.add(q.fromBufferAttribute(p,x[i+k]));c.multiplyScalar(1/3);if(!fuera(c))o.push(x[i],x[i+1],x[i+2])}g.setIndex(o);return g}
const aro=(pts,r,n=90)=>new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts,true),n,r,10,true);
// caja de cantos redondeados
function cajaR(w,h,d,r=.08,s=5){const g=new THREE.BoxGeometry(w,h,d,s*2,s*2,s*2);const H=V(w/2-r,h/2-r,d/2-r);const n0=g.attributes.normal,p=g.attributes.position,v=V(0,0,0),q=V(0,0,0);for(let i=0;i<p.count;i++){v.fromBufferAttribute(p,i);q.set(cl(v.x,-H.x,H.x),cl(v.y,-H.y,H.y),cl(v.z,-H.z,H.z));v.sub(q);if(v.length()>1e-6)v.normalize();else v.fromBufferAttribute(n0,i);n0.setXYZ(i,v.x,v.y,v.z);q.addScaledVector(v,r);p.setXYZ(i,q.x,q.y,q.z)}return g}
// ---------- posproceso
function crea(W,H,ss=1.5){const ren=new THREE.WebGLRenderer({antialias:false,preserveDrawingBuffer:true});ren.setSize(W,H,false);ren.shadowMap.enabled=true;ren.shadowMap.type=THREE.PCFShadowMap;ren.autoClear=false;document.body.append(ren.domElement);TINTA.h.value=1920;
 const w=Math.round(W*ss),h=Math.round(H*ss),op={type:THREE.HalfFloatType,minFilter:THREE.LinearFilter,magFilter:THREE.LinearFilter},A=new THREE.WebGLRenderTarget(w,h,op),B=new THREE.WebGLRenderTarget(w,h,op),F=new THREE.WebGLRenderTarget(w,h,op),q1=new THREE.WebGLRenderTarget(W>>1,H>>1,op),q2=q1.clone(),b1=new THREE.WebGLRenderTarget(W>>2,H>>2,op),b2=b1.clone();
 const cam=new THREE.OrthographicCamera(-1,1,1,-1,0,1),qs=new THREE.Scene,qm=new THREE.Mesh(new THREE.PlaneGeometry(2,2));qs.add(qm);const vs='varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}';
 const M=(fs,un)=>new THREE.ShaderMaterial({vertexShader:vs,fragmentShader:'varying vec2 u;'+fs,uniforms:un,depthTest:false,depthWrite:false});
 const bl=M('uniform sampler2D t;uniform vec2 d;void main(){vec4 s=vec4(0.);float w=0.;for(int i=-7;i<=7;i++){float k=exp(-float(i*i)/22.);s+=texture2D(t,u+d*float(i))*k;w+=k;}gl_FragColor=s/w;}',{t:{value:null},d:{value:new THREE.Vector2}});
 const br=M('uniform sampler2D t,f;void main(){vec3 c=texture2D(t,u).rgb;vec4 g=texture2D(f,u);c=mix(c,g.rgb/max(g.a,.001),g.a);float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(.95,1.5,l),1.);}',{t:{value:null},f:{value:null}});
 const mz=M(`uniform sampler2D a,b,f,g;uniform float s,gr,vi,sat,fl;uniform vec3 lev;float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
 void main(){vec4 B=texture2D(b,u);vec3 c=texture2D(a,u).rgb*(1.-B.a)+B.rgb;vec4 F=texture2D(f,u);c=c*(1.-F.a)+F.rgb;c+=texture2D(g,u).rgb*.55;c=c+lev;float l=dot(c,vec3(.3,.59,.11));c=mix(vec3(l),c,sat);c=c/(1.+max(vec3(0.),c-.8)*.6);c=mix(c*12.92,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,step(.0031308,c));vec2 q=u-.5;c*=1.-vi*dot(q,q)*1.5;c=mix(c,vec3(1.,.98,.94),fl);c+=(h(u*vec2(1080.,1920.)+s)-.5)*gr;gl_FragColor=vec4(c,1.);}`,{a:{value:null},b:{value:null},f:{value:null},g:{value:null},s:{value:0},fl:{value:0},gr:{value:.03},vi:{value:.55},sat:{value:1.12},lev:{value:V(0,0,0)}});
 const pas=(m,d)=>{qm.material=m;ren.setRenderTarget(d);ren.clear();ren.render(qs,cam)};
 const difu=(src,t1,t2,k,n=1)=>{bl.uniforms.t.value=src.texture;for(let i=0;i<n;i++){bl.uniforms.d.value.set(k/t1.width,0);pas(bl,t1);bl.uniforms.t.value=t1.texture;bl.uniforms.d.value.set(0,k/t1.height);pas(bl,t2);bl.uniforms.t.value=t2.texture}};
 // fondo, sujeto y primer plano se dibujan aparte: cada capa con su desenfoque
 return{ren,mz,dibuja(e,c,o={}){const capa=(n,t,a)=>{c.layers.set(n);ren.setClearColor(0,a);ren.setRenderTarget(t);ren.clear();ren.render(e,c)};c.layers.enableAll();capa(1,A,1);let fondo=A;if(o.fondo){difu(A,q1,q2,o.fondo);fondo=q2}else{}const fA=fondo.texture;
  capa(0,B,0);capa(2,F,0);let fr=F.texture;if(o.frente){const s=F;bl.uniforms.t.value=s.texture;bl.uniforms.d.value.set(o.frente/W,0);const k1=this.k1=this.k1||q1.clone(),k2=this.k2=this.k2||q1.clone();pas(bl,k1);bl.uniforms.t.value=k1.texture;bl.uniforms.d.value.set(0,o.frente/H);pas(bl,k2);fr=k2.texture}
  br.uniforms.t.value=fA;br.uniforms.f.value=B.texture;pas(br,b1);bl.uniforms.t.value=b1.texture;const c1=this.c1=this.c1||b1.clone();difu(b1,b2,c1,1.6,3);
  mz.uniforms.a.value=fA;mz.uniforms.b.value=B.texture;mz.uniforms.f.value=fr;mz.uniforms.g.value=c1.texture;mz.uniforms.s.value=o.s||0;qm.material=mz;ren.setRenderTarget(null);ren.clear();ren.render(qs,cam)}}}
const capaDe=(o,n)=>{o.traverse(x=>x.layers.set(n));return o};
