const assert=require('node:assert/strict'),V=require('../Game/simulation.js');
const g=new V.Game();
assert.equal(g.zone,'refuge');assert.equal(g.objective(),'Habla con dantek202');
// Walking to the counter should stop at the wall but remain in interaction range.
for(let i=0;i<30;i++)g.update(.05,{y:-1});
assert.equal(g.nearest()?.id,'dantek202');
assert.equal(V.blocked('refuge',g.player.x,g.player.y),false);
g.interact();assert.equal(g.shop,'dantek202');assert.equal(g.started,true);assert.equal(g.crystals,1);
assert(g.purchase('crystal'));assert.equal(g.coins,45);assert.equal(g.crystals,2);
assert(g.purchase('shield'));assert.equal(g.shield,1);assert.equal(g.coins,0);
assert.equal(g.purchase('crystal'),false);
g.shop=null;g.player={...V.REFUGE.door};g.interact();assert.equal(g.zone,'city');
// Every cache and the shelter are reachable via city pathfinding.
assert(!V.blocked('city',V.CITY_DOOR.x,V.CITY_DOOR.y));
for(const c of V.CACHES){assert(!V.blocked('city',c.x,c.y));assert(V.path(V.CITY_DOOR,c).length>0)}
for(const pos of V.PATROL)assert(!V.blocked('city',pos.x,pos.y));
for(const c of V.CACHES){g.player={...c};g.interact()}assert.equal(g.count(),3);assert.equal(g.coins,60);assert.equal(g.rations,4);assert.equal(g.wanted,3);
g.player={...V.CITY_DOOR};g.interact();assert.equal(g.status,'won');
g.reset();g.started=true;g.zone='city';g.grace=0;g.player={...V.pos(37,29)};g.enemy={...V.pos(37,32),plan:1,path:[],patrol:0};
g.update(.05,{});assert(g.chase);assert.equal(g.notice,'Volverá el prime de referí');g.crystals=1;assert(g.crystal());assert.equal(g.stunned,5);g.shield=1;g.caught();assert.equal(g.shield,0);assert.equal(g.status,'playing');g.caches=[true,false,false];g.caught();assert.equal(g.status,'banned');assert.equal(g.coins,36);assert.equal(g.count(),0);g.continueAfterBan();assert.equal(g.status,'playing');assert.equal(g.zone,'refuge');g.hunger=20;assert(g.eat());assert.equal(g.hunger,58);g.kits=1;g.life=10;assert(g.heal());assert.equal(g.life,60);
console.log('All gameplay tests passed.');
