import Foundation
@main struct NativeModelTests {
    static func main(){
        let g=GameModel();precondition(g.zone == .refuge)
        for _ in 0..<30{g.step(0.05,input:Point(x:0,y:-1),running:false)}
        precondition(!Map.blocked(.refuge,g.player.p));precondition(g.nearest()?.label=="Hablar con dantek202")
        g.interact();precondition(g.started && g.shop==0 && g.crystals==1)
        precondition(g.purchase(.crystal) && g.coins==45 && g.crystals==2)
        precondition(g.purchase(.shield) && g.coins==0 && g.shield==1)
        precondition(!g.purchase(.crystal))
        g.shop=nil;g.player.p=Map.insideDoor;g.interact();precondition(g.zone == .city)
        for p in Map.caches {precondition(!Map.blocked(.city,p));precondition(!Map.path(Map.outsideDoor,p).isEmpty);g.player.p=p;g.interact()}
        precondition(g.count==3 && g.coins==60 && g.wanted==3)
        g.player.p=Map.outsideDoor;g.interact();precondition(g.status == .won)
        let b=GameModel();b.zone = .city;b.started=true;b.player.p=Map.outsideDoor;b.enemy.p=Point(x:333,y:490)
        b.step(0.05,input:Point(x:0,y:0),running:false)
        precondition(b.chasing && b.notice=="Volverá el prime de referí")
        b.crystals=1;precondition(b.crystal() && b.stunned>0)
        b.shield=1;b.caught();precondition(b.shield==0 && b.status == .playing)
        b.taken=[true,false,false];b.caught();precondition(b.status == .banned && b.count==0 && b.coins==36)
        b.continueAfterBan();precondition(b.status == .playing && b.zone == .refuge)
        b.hunger=20;precondition(b.eat() && b.hunger==58);b.hp=10;b.kits=1;precondition(b.heal() && b.hp==60)
        print("Native model tests passed.")
    }
}
