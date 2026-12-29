// Musique 8 bits originale, en la mineur : deux voix carrees, une basse triangle, un bruit. Trois couches selon la tension.
const M={bpm:96,
 bass:['A2','A2','F2','F2','D2','D2','E2','E2','A2','A2','C3','G2','F2','D2','E2','E2'],
 arp:{A2:['A3','C4','E4','B4'],F2:['A3','C4','F4','A4'],D2:['A3','D4','F4','A4'],E2:['G#3','B3','E4','G#4'],C3:['G3','C4','E4','G4'],G2:['G3','B3','D4','G4']},
 // melodie : pas de double-croche, note, duree en pas
 lead:[[0,'E5',6],[8,'D5',2],[10,'C5',4],[16,'B4',10],[32,'C5',6],[40,'A4',6],[48,'F4',4],[52,'G4',4],[56,'A4',8],[64,'F5',6],[72,'E5',2],[74,'D5',6],[80,'A4',10],[96,'B4',6],[104,'E5',4],[108,'D5',4],[112,'G#4',12],
  [128,'A5',4],[132,'G5',2],[134,'E5',8],[144,'E5',2],[146,'D5',2],[148,'C5',10],[160,'G5',6],[168,'E5',6],[176,'D5',4],[180,'B4',4],[184,'G4',6],[192,'A4',4],[196,'C5',4],[200,'F5',8],[208,'E5',4],[212,'D5',8],[224,'B4',6],[232,'G#4',4],[236,'B4',4],[240,'A4',12]]};
const hz=n=>{const m=/([A-G]#?)(\d)/.exec(n),i=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'].indexOf(m[1]);return 440*2**((i-9)/12+(+m[2]-4))};
function chip(ac,out){
 const pulse=d=>{const n=32,re=new Float32Array(n),im=new Float32Array(n);for(let k=1;k<n;k++)re[k]=2*Math.sin(k*Math.PI*d)/(k*Math.PI);return ac.createPeriodicWave(re,im)};
 const P={q:pulse(.25),h:pulse(.5),e:pulse(.125)},nb=ac.createBuffer(1,ac.sampleRate/2,ac.sampleRate),nd=nb.getChannelData(0);let r=1;for(let i=0;i<nd.length;i++){if(i%5===0){r=(r>>1)|(((r^(r>>1))&1)<<14)||1}nd[i]=(r&1?1:-1)*.6}
 const bus={};for(const k of['bass','arp','lead','hat']){bus[k]=ac.createGain();bus[k].connect(out)}bus.lead.gain.value=.0001;
 const echo=ac.createDelay(1),fb=ac.createGain(),wet=ac.createGain();echo.delayTime.value=60/M.bpm*.75;fb.gain.value=.32;wet.gain.value=.35;bus.lead.connect(echo);bus.arp.connect(echo);echo.connect(fb).connect(echo);echo.connect(wet).connect(out);
 const tone=(b,w,f,t,d,g,vib)=>{const o=ac.createOscillator(),a=ac.createGain();if(typeof w==='string')o.type=w;else o.setPeriodicWave(w);o.frequency.setValueAtTime(f,t);if(vib)for(let i=1;i<d*24;i++)if(i>4)o.frequency.setValueAtTime(f*(1+.006*(i%4<2?1:-1)),t+i/24);a.gain.setValueAtTime(g,t);for(let i=1;i<=6;i++)a.gain.setValueAtTime(g*(1-i/7)**.8*.95,t+d*i/7);a.gain.setValueAtTime(0,t+d);o.connect(a).connect(b);o.start(t);o.stop(t+d+.01)};
 const noise=(t,d,g,rate)=>{const s=ac.createBufferSource(),a=ac.createGain();s.buffer=nb;s.playbackRate.value=rate;a.gain.setValueAtTime(g,t);a.gain.exponentialRampToValueAtTime(.001,t+d);s.connect(a).connect(bus.hat);s.start(t);s.stop(t+d)};
 const S16=60/M.bpm/4;
 return{bus,S16,step(i,t){const s=i%256,bar=s>>4,p=s&15,b=M.bass[bar];
  if([0,3,6,8,11,14].includes(p))tone(bus.bass,'triangle',hz(b)*(p===14?2:1),t,S16*(p%8===0?2.6:1.7),.34);
  if(p%2===0){const c=M.arp[b],k=[0,1,2,3,2,1,3,2][p/2];tone(bus.arp,P.q,hz(c[k]),t,S16*1.6,.050)}
  for(const[a,n,d]of M.lead)if(a===s)tone(bus.lead,P.h,hz(n),t,S16*d*.95,.085,d>5);
  if(p%4===2)noise(t,.035,.05,1.6);if(p===4||p===12)noise(t,.11,.10,.7);if(p===0&&bar%2===0)noise(t,.05,.07,.25)}}}
