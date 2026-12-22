const RAD=[5,10,10,15,60,12,20],N=108000000;
function pick(k){let x=Number((BigInt(k)*66748931n+31703017n)%108000000n);const d=[];for(let i=0;i<7;i++){d[i]=x%RAD[i];x=Math.floor(x/RAD[i])}for(let r=0;r<2;r++)for(let i=0;i<7;i++){let h=2166136261^(i*977+r*131);for(let j=0;j<7;j++)if(j!==i){h=Math.imul(h^(d[j]+j*61),16777619);h^=h>>>13}d[i]=(d[i]+(h>>>0))%RAD[i]}return d}
function join(d){let v=0;for(let i=6;i>=0;i--)v=v*RAD[i]+d[i];return v}
