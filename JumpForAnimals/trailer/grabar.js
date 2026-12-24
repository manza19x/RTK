// node grabar.js fotos t1,t2,...   |   node grabar.js tramo i n fps
const {chromium}=require('playwright'),fs=require('fs'),http=require('http');process.chdir(__dirname);const [,,modo,a,n,fps]=process.argv;
const srv=http.createServer((q,r)=>{try{r.end(fs.readFileSync('tr'+decodeURIComponent(q.url.split('?')[0]).replace(/\/$/,'/index.html')))}catch(e){r.statusCode=404;r.end()}}).listen(0);
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1280,height:720},deviceScaleFactor:1.5});p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>/error/i.test(m.type())&&console.log(m.text().slice(0,200)));await p.goto(`http://localhost:${srv.address().port}/`);const D=await p.evaluate(()=>listo);
if(modo=='fotos'){const T=Date.now(),l=a.split(',');for(const t of l){await p.evaluate(t=>fotograma(t),+t);await p.screenshot({path:`tr_${t}.jpg`,type:'jpeg',quality:90})}console.log('ms por fotograma',(Date.now()-T)/l.length)}
else{const N=Math.round(D*fps);fs.mkdirSync('fr',{recursive:true});for(let i=+a;i<N;i+=+n){const f=`fr/${String(i).padStart(5,'0')}.jpg`;if(fs.existsSync(f))continue;await p.evaluate(t=>fotograma(t),i/fps);await p.screenshot({path:f+'.t',type:'jpeg',quality:94});fs.renameSync(f+'.t',f)}}
await b.close();srv.close()})()
