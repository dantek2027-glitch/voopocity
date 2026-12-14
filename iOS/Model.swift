import Foundation

struct Point: Equatable {
    var x: Double; var y: Double
    static func +(a: Point,b: Point)->Point { Point(x:a.x+b.x,y:a.y+b.y) }
    static func -(a: Point,b: Point)->Point { Point(x:a.x-b.x,y:a.y-b.y) }
    static func *(a: Point,b:Double)->Point { Point(x:a.x*b,y:a.y*b) }
    var length:Double { hypot(x,y) }
    func distance(_ other:Point)->Double { (self-other).length }
}
struct Box {
    let x:Double,y:Double,w:Double,h:Double
    func hits(_ p:Point,_ r:Double)->Bool { p.x+r>x && p.x-r<x+w && p.y+r>y && p.y-r<y+h }
}
enum Zone: Hashable { case refuge, city }
enum Direction:Int {case down, left, right, up}
enum Status: Equatable {case playing, banned, won, dead}
enum Item:String { case crystal, kit, shield, ration, meal, boost }
struct Offer {let name:String;let item:Item;let price:Int}
struct Merchant {let name:String;let role:String;let speech:String;let p:Point;let stock:[Offer]}
struct Actor {var p:Point;var face:Direction = .down;var moving=false}
struct Target {
    enum Kind {case shop(Int), cache(Int), exit, enter}
    let p:Point; let kind:Kind; let label:String; let radius:Double
}
enum Map {
    static let refugeSize=Point(x:600,y:338)
    static let citySize=Point(x:1024,y:683)
    static let spawn=Point(x:300,y:213)
    static let insideDoor=Point(x:300,y:279)
    static let outsideDoor=Point(x:333,y:447)
    static let caches=[Point(x:333,y:76),Point(x:912,y:224),Point(x:690,y:586)]
    // The collision boxes match the roof and storefront outlines of the generated map.
    static let blocks:[Box]=[5.0,363,719].flatMap{x in [4.0,250,472].enumerated().map{i,y in Box(x:x,y:y,w:x==5 ? 297 : (x==363 ? 297 : 298),h:i==2 ? 177 : (i==0 ? 202 : 178))}}
    static let indoor:[Box]=[
        Box(x:0,y:0,w:600,h:126),Box(x:0,y:0,w:28,h:338),Box(x:572,y:0,w:28,h:338),
        Box(x:416,y:145,w:129,h:65),Box(x:0,y:239,w:118,h:99),Box(x:480,y:239,w:120,h:99),
        Box(x:0,y:290,w:223,h:48),Box(x:377,y:290,w:223,h:48)]
    static let patrol=[Point(x:690,y:447),Point(x:333,y:447),Point(x:333,y:224),Point(x:690,y:224),Point(x:690,y:65),Point(x:690,y:447),Point(x:960,y:447)]
    static let merchants=[
        Merchant(name:"dantek202",role:"HT1 · Crystal PvP",speech:"Yo te ayudo con los cristales. Recupera 3 cajas de suministros y vuelve al refugio.",p:Point(x:300,y:111),stock:[Offer(name:"Cristal",item:.crystal,price:15),Offer(name:"Kit PvP",item:.kit,price:30),Offer(name:"Protección",item:.shield,price:45)]),
        Merchant(name:"PedroPony",role:"Suministros",speech:"No salgas con hambre, bro. Tengo comida para el camino.",p:Point(x:134,y:111),stock:[Offer(name:"Ración",item:.ration,price:8),Offer(name:"Comida grande",item:.meal,price:16)]),
        Merchant(name:"killermidasyt",role:"Equipamiento",speech:"Mejor salir preparado. Te puedo equipar.",p:Point(x:471,y:111),stock:[Offer(name:"Botiquín",item:.kit,price:22),Offer(name:"Protección",item:.shield,price:35)]),
        Merchant(name:"Ankor",role:"Herramientas",speech:"Con energía extra podrás correr más tiempo.",p:Point(x:480,y:177),stock:[Offer(name:"Energía",item:.boost,price:12),Offer(name:"Ración",item:.ration,price:9)])]
    static func size(_ zone:Zone)->Point {zone == .city ? citySize : refugeSize}
    static func blocked(_ zone:Zone,_ p:Point,r:Double=7)->Bool {
        let sz=size(zone)
        if p.x-r<0 || p.y-r<0 || p.x+r>sz.x || p.y+r>sz.y {return true}
        return (zone == .city ? blocks : indoor).contains{ $0.hits(p,r) }
    }
    static func movement(_ zone:Zone,_ p:Point,_ delta:Point)->Point {
        var q=p;let x=Point(x:p.x+delta.x,y:p.y)
        if !blocked(zone,x){q=x}
        let y=Point(x:q.x,y:q.y+delta.y)
        if !blocked(zone,y){q=y}
        return q
    }
    static func see(_ a:Point,_ b:Point)->Bool {
        let dist=a.distance(b)
        guard dist>0 else{return true}
        var n=6.0
        while n<dist {if blocked(.city,a+(b-a)*(n/dist),r:2){return false};n+=6}
        return true
    }
    // Small, deterministic tile BFS for the patrol/chase. Obstacles remain impassable.
    static func path(_ a:Point,_ b:Point)->[Point] {
        let t=16.0,w=64,h=43
        func index(_ p:Point)->Int {min(h-1,max(0,Int(p.y/t)))*w+min(w-1,max(0,Int(p.x/t)))}
        func point(_ i:Int)->Point {Point(x:Double(i%w)*t+t/2,y:Double(i/w)*t+t/2)}
        let start=index(a),end=index(b)
        if start==end{return [b]}
        var last=[Int](repeating:-1,count:w*h),q=[start],i=0;last[start]=start
        while i<q.count {
            let v=q[i];i+=1;if v==end{break}
            let x=v%w,y=v/w
            for (nx,ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx>=0 && nx<w && ny>=0 && ny<h {
                let k=ny*w+nx
                if last[k] != -1 || blocked(.city,point(k),r:8){continue}
                last[k]=v;q.append(k)
            }
        }
        if last[end] == -1{return []}
        var out=[Point](),k=end
        while k != start {out.append(point(k));k=last[k]}
        return Array(out.reversed())
    }
}
final class GameModel {
    var zone:Zone = .refuge
    var player=Actor(p:Map.spawn,face:.up), enemy=Actor(p:Map.patrol[0],face:.left)
    var hp=100.0,hunger=100.0,energy=100.0,time=0.0
    var coins=60,crystals=0,rations=1,kits=0,shield=0,wanted=0
    var taken=[false,false,false],started=false,chasing=false
    var status:Status = .playing
    var shop:Int?=nil,notice="",noticeTime=0.0,grace=0.0,stunned=0.0
    private var patrol=0,path=[Point](),replan=0.0,lost=0.0
    var count:Int{taken.filter{$0}.count}
    var objective:String{!started ? "Habla con dantek202" : (count==3 ? "Regresa al refugio" : "Recupera suministros · \(count)/3")}
    var clock:String {
        let min=1320+Int(time*2),hour=(min/60)%24
        return String(format:"DÍA %d · %02d:%02d",min/1440+1,hour,min%60)
    }
    func notify(_ s:String,_ duration:Double=3){notice=s;noticeTime=duration}
    func nearest()->Target? {
        var arr=[Target]()
        if zone == .refuge {
            arr=Map.merchants.enumerated().map{Target(p:$0.element.p,kind:.shop($0.offset),label:"Hablar con \($0.element.name)",radius:65)}
            arr.append(Target(p:Map.insideDoor,kind:.exit,label:"Salir a la ciudad",radius:37))
        } else {
            for i in 0..<3 where !taken[i] {arr.append(Target(p:Map.caches[i],kind:.cache(i),label:"Recoger suministros",radius:36))}
            arr.append(Target(p:Map.outsideDoor,kind:.enter,label:"Entrar al refugio",radius:36))
        }
        return arr.filter{player.p.distance($0.p)<$0.radius}.min{player.p.distance($0.p)<player.p.distance($1.p)}
    }
    func interact() {
        guard status == .playing,shop==nil else{return}
        guard let n=nearest() else {notify("Acércate a un personaje o a una caja.",1.8);return}
        switch n.kind {
        case .shop(let i):
            if i==0 && !started{started=true;crystals+=1;notify("¡Misión iniciada! Recibiste 1 cristal.")}
            shop=i
        case .exit:
            guard started else{notify("Habla primero con dantek202.");return}
            zone = .city;player=Actor(p:Map.outsideDoor,face:.up);grace=2;notify("Toque de queda. Evita a Referi_.")
        case .enter:
            zone = .refuge;player=Actor(p:Map.spawn,face:.up);chasing=false;wanted=0;path=[];replan=0
            if count==3{status = .won}else{notify("Estás a salvo en el refugio.")}
        case .cache(let i):
            taken[i]=true;coins+=20;rations+=1;wanted=min(3,wanted+1);notify("¡Caja recuperada! +20 monedas y 1 ración.")
        }
    }
    @discardableResult func purchase(_ item:Item)->Bool {
        guard let i=shop, status == .playing,let offer=Map.merchants[i].stock.first(where:{$0.item==item}),coins>=offer.price else{return false}
        coins-=offer.price
        switch item{case .crystal:crystals+=1;case .kit:kits+=1;case .shield:shield+=1;case .ration:rations+=1;case .meal:hunger=min(100,hunger+55);case .boost:energy=100}
        return true
    }
    @discardableResult func eat()->Bool{guard rations>0,hunger<98 else{return false};rations-=1;hunger=min(100,hunger+38);notify("Ración consumida.",1.5);return true}
    @discardableResult func heal()->Bool{guard kits>0,hp<98 else{return false};kits-=1;hp=min(100,hp+50);notify("Botiquín usado.",1.5);return true}
    @discardableResult func crystal()->Bool{
        guard zone == .city,crystals>0,status == .playing else{return false}
        guard player.p.distance(enemy.p)<125 else{notify("No hay amenaza cerca.",1.5);return false}
        crystals-=1;stunned=5;chasing=false;grace=3;path=[];notify("Cristal activado: Referi_ aturdido.");return true
    }
    func caught(){
        if shield>0{shield-=1;grace=4;stunned=3;chasing=false;notify("¡La protección te salvó!");return}
        coins=Int(Double(coins)*0.6);if let i=taken.lastIndex(of:true){taken[i]=false};crystals=max(0,crystals-1);hp=max(35,hp-25);status = .banned;chasing=false
    }
    func continueAfterBan(){guard status == .banned else{return};zone = .refuge;player=Actor(p:Map.spawn,face:.up);enemy=Actor(p:Map.patrol[0]);patrol=0;path=[];replan=0;lost=0;wanted=0;chasing=false;grace=3;status = .playing;notify("dantek202: Tranquilo, inténtalo otra vez.")}
    private func face(_ v:Point)->Direction{abs(v.x)>abs(v.y) ? (v.x>0 ? .right:.left) : (v.y>0 ? .down:.up)}
    func step(_ delta:Double,input:Point,running:Bool){
        guard status == .playing,shop==nil else{return}
        let dt=min(0.1,max(0,delta));grace=max(0,grace-dt);noticeTime=max(0,noticeTime-dt);if noticeTime==0{notice=""}
        let mag=input.length,move=mag>1 ? input*(1/mag):input
        player.moving=mag>0.08;let run=running && player.moving && energy>4
        if player.moving{player.face=face(move);player.p=Map.movement(zone,player.p,move*((run ? 145:90)*dt))}
        energy=min(100,max(0,energy+(run ? -23:17)*dt))
        guard zone == .city else{return}
        time+=dt;hunger=max(0,hunger-(run ? 0.82:0.38)*dt);if hunger==0{hp=max(0,hp-dt*3.2)};if hp==0{status = .dead;return}
        stunned=max(0,stunned-dt);if stunned>0{enemy.moving=false;return}
        let sight=enemy.p.distance(player.p)<(wanted>=2 ? 150:120) && Map.see(enemy.p,player.p) && grace==0
        if sight && !chasing{chasing=true;wanted=max(1,wanted);notify("Volverá el prime de referí");replan=0}
        if chasing{lost=sight ? 0:lost+dt;if lost>9{lost=0;chasing=false;replan=0}}
        var dest=chasing ? player.p:Map.patrol[patrol]
        if !chasing && enemy.p.distance(dest)<10{patrol=(patrol+1)%Map.patrol.count;dest=Map.patrol[patrol];replan=0}
        replan-=dt;if replan<=0{path=Map.path(enemy.p,dest);replan=chasing ? 0.35:1.2}
        if let p=path.first,enemy.p.distance(p)<8{path.removeFirst()}
        let next=Map.see(enemy.p,dest) ? dest:path.first
        if let next=next {let v=next-enemy.p,n=v.length;if n>1{enemy.face=face(v);enemy.moving=true;enemy.p=Map.movement(.city,enemy.p,v*(min(n,(chasing ? Double(101+wanted*4):52)*dt)/n))}else{enemy.moving=false}}else{enemy.moving=false}
        if chasing && enemy.p.distance(player.p)<17 && grace==0{caught()}
    }
}
