const LEVELS=[
{move:false,en:3,par:1,start:{x:0,y:470,w:80,h:130,e:'l'},exit:{x:1520,y:540,w:80,h:130,e:'r'},lamp:{x:310,y:690},cells:[],
 wins:[{kind:'alert',x:160,y:400,w:340,h:170,t:.6,fixed:true},{kind:'image',x:1060,y:470,w:330,h:230,t:.55,fixed:true},{kind:'notes',x:680,y:100,w:330,h:230,t:.6}]},
{move:true,en:3,par:2,start:{x:0,y:250,w:80,h:130,e:'l'},exit:{x:1200,y:826,w:140,h:74,e:'b'},lamp:{x:590,y:760},cells:[],
 wins:[{kind:'alert',x:170,y:390,w:340,h:170,t:.45,fixed:true},{kind:'image',x:1040,y:570,w:300,h:220,t:.45,fixed:true},{kind:'notes',x:1090,y:290,w:270,h:210,t:.5}]},
{move:true,en:5,par:4,start:{x:0,y:210,w:80,h:130,e:'l'},exit:{x:1520,y:330,w:80,h:130,e:'r'},lamp:{x:430,y:610},cells:[{x:610,y:780}],
 wins:[{kind:'term',x:880,y:240,w:270,h:180,t:.3,fixed:true},{kind:'notes',x:1150,y:620,w:270,h:210,t:.4},{kind:'image',x:810,y:650,w:270,h:170,t:.4}]},
{beam:true,move:true,en:4,par:3,start:{x:0,y:360,w:80,h:130,e:"l"},exit:{x:1520,y:660,w:80,h:130,e:"r"},lamp:{x:680,y:210},cells:[],wins:[{kind:"anti",x:570,y:490,w:320,h:180,t:0.4,fixed:true},{kind:"notes",x:830,y:90,w:280,h:220,t:0.45},{kind:"image",x:210,y:650,w:270,h:180,t:0.45}]}
];
if(typeof module!=='undefined')module.exports=LEVELS;
