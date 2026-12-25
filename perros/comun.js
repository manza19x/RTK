// utilidades de cámara, luz y texto compartidas
const K={};let e,M,cam,L,ctx,Hi,Ra,Po;
const ez=x=>{x=cl(x);return x*x*(3-2*x)},sal=x=>1-Math.pow(1-cl(x),3),ent=x=>Math.pow(cl(x),3),rebote=x=>{x=cl(x);return 1+2.4*Math.pow(x-1,3)+1.4*Math.pow(x-1,2)},ru=(t,s)=>Math.sin(t*1.7+s)*.5+Math.sin(t*3.1+s*2.3)*.3+Math.sin(t*5.3+s*4.1)*.2;
function camara(p,l,fov=50,roll=0,t=0,tem=.03,sac=0){cam.fov=fov;cam.updateProjectionMatrix();cam.position.set(p[0]+ru(t,1)*tem,p[1]+ru(t,2)*tem,p[2]+ru(t,3)*tem);if(sac){const f=Math.round(t*30);cam.position.x+=(f%2?1:-1)*sac;cam.position.y+=(f%3-1)*sac*.8}cam.lookAt(...l);cam.rotateZ(roll+ru(t,5)*.004+(sac?(Math.round(t*30)%2?1:-1)*sac*.03:0));cam.updateMatrixWorld()}
function luz(p,t,am,sol,f=1.12){L.s.position.set(t[0]+p[0],t[1]+p[1],t[2]+p[2]);L.s.target.position.set(...t);L.s.target.updateMatrixWorld();L.s.color.copy(lin(sol));L.s.intensity=f;L.h.color.copy(lin(am[0]));L.h.groundColor.copy(lin(am[1]));L.h.intensity=am[2]}
function rim(d,c,f=1.2){RIM.dir.value.set(...d).normalize();RIM.col.value.copy(lin(c));RIM.f.value=f}

const S=[];let A=0;const toma=(d,f)=>{S.push({a:A,b:A+d,f});A+=d};const mixC=(a,b,k)=>'#'+new THREE.Color(a).lerp(new THREE.Color(b),k).getHexString();
