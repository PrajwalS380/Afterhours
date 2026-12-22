const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const [,,name,W=640,H=360,AA=1]=process.argv;const w=+W,h=+H;
const src=fs.readFileSync('art.glsl','utf8').replace('#include SCENE','#define AA '+AA+'\n'+fs.readFileSync(name+'.glsl','utf8'));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-gpu-watchdog','--ignore-gpu-blocklist']});
const p=await b.newPage();p.setDefaultTimeout(0);await p.setContent(`<canvas id=c width=${w} height=${h}></canvas>`);
const err=await p.evaluate(([src,w,h])=>{const g=window.g=document.getElementById('c').getContext('webgl2',{preserveDrawingBuffer:true});
const mk=(t,s)=>{const o=g.createShader(t);g.shaderSource(o,s);g.compileShader(o);if(!g.getShaderParameter(o,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(o));return o};
try{const P=g.createProgram();g.attachShader(P,mk(g.VERTEX_SHADER,'#version 300 es\nin vec2 a;void main(){gl_Position=vec4(a,0,1);}'));g.attachShader(P,mk(g.FRAGMENT_SHADER,src));g.linkProgram(P);if(!g.getProgramParameter(P,g.LINK_STATUS))throw Error(g.getProgramInfoLog(P));
g.useProgram(P);const B=g.createBuffer();g.bindBuffer(g.ARRAY_BUFFER,B);g.bufferData(g.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),g.STATIC_DRAW);g.enableVertexAttribArray(0);g.vertexAttribPointer(0,2,g.FLOAT,false,0,0);g.uniform2f(g.getUniformLocation(P,'R'),w,h);g.enable(g.SCISSOR_TEST);return ''}catch(e){return String(e)}},[src,w,h]);
if(err){console.log(name,err.slice(0,1500));process.exit(1)}
const T=160,t0=Date.now();for(let y=0;y<h;y+=T)for(let x=0;x<w;x+=T)await p.evaluate(([x,y,T])=>{g.scissor(x,y,T,T);g.drawArrays(g.TRIANGLES,0,3);const q=new Uint8Array(4);g.readPixels(x,y,1,1,g.RGBA,g.UNSIGNED_BYTE,q)},[x,y,T]);
const d=await p.evaluate(()=>document.getElementById('c').toDataURL('image/png'));fs.writeFileSync(name+(w>1000?'_L':'')+'.png',Buffer.from(d.split(',')[1],'base64'));console.log(name,((Date.now()-t0)/1000).toFixed(1)+'s');await b.close()})()
