/* Voopo City: deterministic game state shared by mobile and desktop. */
(function(root,factory){const api=factory();if(typeof module==='object')module.exports=api;else root.Voopo=api})(globalThis,function(){
'use strict';
const T=16,W=60,H=42,CLAMP=(v,a,b)=>Math.max(a,Math.min(b,v)),d=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
const pos=(x,y)=>({x:x*T+T/2,y:y*T+T/2});
const REFUGE={w:416,h:272,door:{x:208,y:250},spawn:{x:208,y:188},walls:[{x:0,y:0,w:416,h:20},{x:0,y:0,w:14,h:272},{x:402,y:0,w:14,h:272},{x:0,y:260,w:416,h:12},{x:32,y:88,w:80,h:30},{x:165,y:88,w:86,h:30},{x:304,y:88,w:80,h:30},{x:304,y:172,w:80,h:28}]};
const NPCS=[
{id:'dantek202',x:208,y:80,role:'HT1 · Crystal PvP',speech:'Yo te ayudo con los cristales. Busca 3 cajas de suministros y regresa antes de que te baneen.',stock:[['Cristal','crystal',15],['Kit PvP','kit',30],['Protección','shield',45]]},
{id:'PedroPony',x:72,y:80,role:'Suministros',speech:'No salgas con hambre, bro. Tengo comida para el camino.',stock:[['Ración','ration',8],['Comida grande','meal',16]]},
{id:'killermidasyt',x:344,y:80,role:'Equipamiento',speech:'Mejor salir preparado. Te puedo equipar.',stock:[['Botiquín','kit',22],['Protección','shield',35]]},
{id:'Ankor',x:344,y:164,role:'Herramientas',speech:'Con energía extra podrás correr más tiempo.',stock:[['Energía','boost',12],['Ración','ration',9]]}
];
const BUILDINGS=[{x:2,y:2,w:13,h:9,type:0},{x:20,y:2,w:15,h:9,type:1},{x:40,y:2,w:17,h:9,type:2},{x:2,y:17,w:13,h:9,type:2},{x:20,y:17,w:15,h:9,type:0},{x:40,y:17,w:17,h:9,type:1},{x:2,y:32,w:13,h:8,type:1},{x:20,y:32,w:15,h:8,type:2},{x:40,y:32,w:17,h:8,type:0}];
const CACHES=[{...pos(18,6),id:0},{...pos(47,14),id:1},{...pos(36,35),id:2}];
const PARKED=[{x:6*T,y:13*T,w:54,h:18},{x:22*T,y:28*T,w:60,h:18},{x:42*T,y:12*T,w:48,h:18},{x:56*T,y:30*T,w:18,h:45}];
const CITY_DOOR=pos(18,29);
const PATROL=[pos(52,29),pos(37,29),pos(37,14),pos(17,14),pos(17,5),pos(37,5),pos(37,29)];
const cityWalls=BUILDINGS.map(b=>({x:b.x*T,y:b.y*T,w:b.w*T,h:b.h*T})).concat(PARKED);
function intersects(x,y,r,b){return x+r>b.x&&x-r<b.x+b.w&&y+r>b.y&&y-r<b.y+b.h}
function blocked(zone,x,y,r=5){let w=zone==='city'?W*T:REFUGE.w,h=zone==='city'?H*T:REFUGE.h;if(x-r<1||y-r<1||x+r>w-1||y+r>h-1)return true;return (zone==='city'?cityWalls:REFUGE.walls).some(b=>intersects(x,y,r,b))}
function move(zone,obj,dx,dy){if(!blocked(zone,obj.x+dx,obj.y))obj.x+=dx;if(!blocked(zone,obj.x,obj.y+dy))obj.y+=dy}
function canSee(a,b){const len=d(a,b);for(let n=8;n<len;n+=8)if(blocked('city',a.x+(b.x-a.x)*n/len,a.y+(b.y-a.y)*n/len,1))return false;return true}
function path(start,target){const sx=CLAMP(Math.floor(start.x/T),0,W-1),sy=CLAMP(Math.floor(start.y/T),0,H-1),tx=CLAMP(Math.floor(target.x/T),0,W-1),ty=CLAMP(Math.floor(target.y/T),0,H-1),si=sy*W+sx,ti=ty*W+tx;if(si===ti)return [target];let prev=new Int32Array(W*H).fill(-1),q=new Int32Array(W*H),a=0,b=1;q[0]=si;prev[si]=si;while(a<b){const v=q[a++];if(v===ti)break;const x=v%W,y=Math.floor(v/W);for(const [nx,ny]of[[x+1,y],[x-1,y],[x,y+1],[x,y-1]]){if(nx<0||ny<0||nx>=W||ny>=H)continue;const k=ny*W+nx;if(prev[k]>=0||blocked('city',pos(nx,ny).x,pos(nx,ny).y,6))continue;prev[k]=v;q[b++]=k}}if(prev[ti]<0)return [];let out=[],k=ti;while(k!==si){out.push(pos(k%W,Math.floor(k/W)));k=prev[k]}return out.reverse()}
class Game{
constructor(){this.reset()}
reset(){this.zone='refuge';this.player={...REFUGE.spawn,face:'up',moving:false};this.enemy={...PATROL[0],face:'left',moving:false,path:[],target:null,plan:0,wait:0,patrol:0};this.life=100;this.hunger=100;this.energy=100;this.coins=60;this.crystals=0;this.rations=1;this.kits=0;this.shield=0;this.caches=[false,false,false];this.started=false;this.time=0;this.wanted=0;this.chase=false;this.lost=0;this.stunned=0;this.status='playing';this.notice='';this.noticeTime=0;this.events=[];this.grace=0;this.shop=null}
count(){return this.caches.filter(Boolean).length}
notify(text,seconds=3){this.notice=text;this.noticeTime=seconds;this.events.push(text)}
objective(){if(!this.started)return 'Habla con dantek202';if(this.count()===3)return 'Regresa al refugio';return 'Recupera suministros · '+this.count()+'/3'}
nearest(){let list=[];if(this.zone==='refuge'){list=NPCS.map(n=>({...n,kind:'shop',radius:52}));list.push({...REFUGE.door,kind:'exit',radius:35,id:'Salir a la ciudad'})}else{list=CACHES.filter(c=>!this.caches[c.id]).map(c=>({...c,kind:'cache',radius:29}));list.push({...CITY_DOOR,kind:'enter',radius:33,id:'Entrar al refugio'})}return list.filter(n=>d(n,this.player)<=n.radius).sort((a,b)=>d(a,this.player)-d(b,this.player))[0]||null}
interact(){if(this.status!=='playing'||this.shop)return;let n=this.nearest();if(!n){this.notify('Acércate a un personaje o a una caja.',1.6);return}if(n.kind==='shop'){if(n.id==='dantek202'&&!this.started){this.started=true;this.crystals++;this.notify('¡Misión iniciada! Recibiste 1 cristal.')}this.shop=n.id;return}
if(n.kind==='exit'){if(!this.started){this.notify('Habla primero con dantek202.');return}this.zone='city';Object.assign(this.player,CITY_DOOR,{face:'up'});this.grace=2;this.notify('Toque de queda. Evita a Referi_.');return}
if(n.kind==='cache'){this.caches[n.id]=true;this.coins+=20;this.rations++;this.wanted=Math.min(3,this.wanted+1);this.notify('¡Caja recuperada! +20 monedas y 1 ración.');return}
if(n.kind==='enter'){this.zone='refuge';Object.assign(this.player,REFUGE.spawn,{face:'up'});this.chase=false;this.wanted=0;this.shop=null;this.enemy.path=[];if(this.count()===3){this.status='won';this.events.push('won')}else this.notify('Estás a salvo en el refugio.')}}
purchase(item){if(!this.shop||this.status!=='playing')return false;const npc=NPCS.find(n=>n.id===this.shop),slot=npc?.stock.find(s=>s[1]===item);if(!slot||this.coins<slot[2])return false;this.coins-=slot[2];if(item==='crystal')this.crystals++;if(item==='ration')this.rations++;if(item==='meal')this.hunger=Math.min(100,this.hunger+55);if(item==='kit')this.kits++;if(item==='shield')this.shield++;if(item==='boost')this.energy=100;this.notify('Compraste '+slot[0]+'.');return true}
eat(){if(this.rations<=0||this.hunger>=98)return false;this.rations--;this.hunger=Math.min(100,this.hunger+38);this.notify('Ración consumida.',1.4);return true}
heal(){if(this.kits<=0||this.life>=98)return false;this.kits--;this.life=Math.min(100,this.life+50);this.notify('Botiquín usado.',1.4);return true}
crystal(){if(this.zone!=='city'||!this.crystals||this.status!=='playing')return false;if(d(this.player,this.enemy)>90){this.notify('No hay amenaza cerca.',1.5);return false}this.crystals--;this.stunned=5;this.chase=false;this.grace=3;this.enemy.path=[];this.notify('Cristal activado: Referi_ aturdido.');return true}
caught(){if(this.shield>0){this.shield--;this.grace=4;this.stunned=3;this.notify('¡La protección te salvó!');return}this.coins=Math.floor(this.coins*.6);let last=this.caches.lastIndexOf(true);if(last!==-1)this.caches[last]=false;this.crystals=Math.max(0,this.crystals-1);this.life=Math.max(35,this.life-25);this.status='banned';this.chase=false;this.events.push('banned')}
continueAfterBan(){if(this.status!=='banned')return;this.zone='refuge';Object.assign(this.player,REFUGE.spawn,{face:'up'});Object.assign(this.enemy,PATROL[0],{path:[],patrol:0,plan:0,wait:0});this.wanted=0;this.chase=false;this.grace=3;this.status='playing';this.notify('dantek202: Tranquilo, inténtalo otra vez.')}
update(dt,inp={}){if(this.status!=='playing'||this.shop)return;dt=CLAMP(dt,0,.1);this.grace=Math.max(0,this.grace-dt);this.noticeTime=Math.max(0,this.noticeTime-dt);if(!this.noticeTime)this.notice='';let x=Number(inp.x)||0,y=Number(inp.y)||0,z=Math.hypot(x,y);if(z>1){x/=z;y/=z;z=1}const moving=z>.05,run=!!inp.run&&moving&&this.energy>3;this.player.moving=moving;
if(moving){this.player.face=Math.abs(x)>Math.abs(y)?(x>0?'right':'left'):(y>0?'down':'up');move(this.zone,this.player,x*(run?106:70)*dt,y*(run?106:70)*dt)}
this.energy=CLAMP(this.energy+(run?-23:16)*dt,0,100);
if(this.zone!=='city')return;
this.time+=dt;this.hunger=CLAMP(this.hunger-(run?.8:.35)*dt,0,100);if(!this.hunger)this.life=Math.max(0,this.life-3.2*dt);if(!this.life){this.status='dead';this.events.push('dead');return}
this.stunned=Math.max(0,this.stunned-dt);if(this.stunned)return;
const e=this.enemy,p=this.player,dist=d(e,p),sight=dist<(this.wanted>=2?132:100)&&canSee(e,p)&&this.grace===0;
if(sight&&!this.chase){this.chase=true;this.wanted=Math.max(1,this.wanted);this.notify('Volverá el prime de referí',3);e.plan=0}
if(this.chase){if(sight)this.lost=0;else this.lost+=dt;if(this.lost>9){this.chase=false;this.lost=0;e.plan=0}}
let dest=this.chase?p:PATROL[e.patrol];if(!this.chase&&d(e,dest)<9){e.patrol=(e.patrol+1)%PATROL.length;dest=PATROL[e.patrol];e.plan=0}
e.plan-=dt;if(e.plan<=0){e.path=path(e,dest);e.plan=this.chase?.45:1.3}
let next=canSee(e,dest)?dest:(e.path[0]||null);if(next){if(d(e,next)<6&&e.path.length){e.path.shift();next=e.path[0]||dest}const dx=next.x-e.x,dy=next.y-e.y,mag=Math.hypot(dx,dy);if(mag>1){let speed=this.chase?83+3*this.wanted:38,step=Math.min(mag,speed*dt);move('city',e,dx/mag*step,dy/mag*step);e.face=Math.abs(dx)>Math.abs(dy)?(dx>0?'right':'left'):(dy>0?'down':'up');e.moving=true}else e.moving=false}
if(this.chase&&d(e,p)<13&&this.grace===0){this.caught()}
}
}
return {Game,T,W,H,REFUGE,NPCS,BUILDINGS,CACHES,PARKED,CITY_DOOR,PATROL,cityWalls,pos,blocked,move,path,canSee,CLAMP,d};
});
