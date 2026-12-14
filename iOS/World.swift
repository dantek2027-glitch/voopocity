import UIKit
import SpriteKit

final class ActorNode:SKNode{
    let shadow=SKShapeNode(ellipseOf:CGSize(width:28,height:9))
    let body=SKSpriteNode()
    let label=SKLabelNode(fontNamed:"Menlo-Bold")
    let plate=SKShapeNode(rectOf:CGSize(width:100,height:15),cornerRadius:3)
    init(name:String?,hostile:Bool=false){
        super.init()
        shadow.fillColor=UIColor.black.withAlphaComponent(0.47);shadow.strokeColor = .clear;shadow.position=CGPoint(x:0,y:-1);addChild(shadow)
        body.size=CGSize(width:32,height:50);body.anchorPoint=CGPoint(x:0.5,y:0.05);body.zPosition=1;addChild(body)
        if let name=name{label.text=name;label.fontSize=10;label.fontColor=hostile ? Art.color(0xffa49a):Art.color(0xffefdb);label.verticalAlignmentMode = .center;label.position=CGPoint(x:0,y:55);let w=max(45,label.frame.width+11);plate.path=CGPath(roundedRect:CGRect(x:-w/2,y:47,width:w,height:16),cornerWidth:3,cornerHeight:3,transform:nil);plate.fillColor=Art.color(0x14242b).withAlphaComponent(0.94);plate.strokeColor=(hostile ? Art.color(0xc76462):Art.color(0x779e91));plate.lineWidth=0.75;plate.zPosition=2;label.zPosition=3;addChild(plate);addChild(label)}
    }
    required init?(coder:NSCoder){fatalError("init(coder:)")}
    func update(_ actor:Actor,_ skin:String,_ bank:SpriteBank,_ t:Double) {
        position=CGPoint(x:actor.p.x,y:-actor.p.y)
        body.texture=bank.frame(skin,actor.face,actor.moving ? Int(t*9)%4:0)
        body.yScale=actor.moving ? 1.0:CGFloat(1.0+sin(t*2.3)*0.009)
        shadow.xScale=actor.moving ? 0.96:1.0
    }
}
final class WorldScene:SKScene{
    var model=GameModel()
    let bank=SpriteBank()
    var input=Point(x:0,y:0),running=false,active=false
    var onTick:(()->Void)?
    private let world=SKNode(),weather=SKNode()
    private var playerNode=ActorNode(name:nil),enemyNode=ActorNode(name:"Referi_",hostile:true)
    private var npcNodes=[ActorNode](),cacheNodes=[SKNode](),drops=[SKShapeNode]()
    private var bgTextures=[Zone:SKTexture](),zone:Zone?=nil
    private var prior:TimeInterval=0,elapsed=0.0,tick=0.0,prevStun=0.0,previousCount=0
    private var cameraPos=Point(x:300,y:169),zoom=1.0
    override init(size:CGSize){super.init(size:size);scaleMode = .resizeFill;backgroundColor=Art.color(0x0c141b);addChild(world);weather.zPosition=100;addChild(weather);anchorPoint = .zero
        for z in [Zone.refuge,.city]{if let image=Art.asset(z == .city ? "ciudad":"refugio","jpg"){let tex=SKTexture(image:image);tex.filteringMode = .linear;bgTextures[z]=tex}}
    }
    required init?(coder:NSCoder){fatalError("init(coder:)")}
    func restart(){model=GameModel();zone=nil;previousCount=0;prevStun=0;rebuild()}
    func point(_ p:Point)->CGPoint{CGPoint(x:p.x,y:-p.y)}
    private func marker(_ p:Point,_ title:String,_ color:UIColor)->SKNode{
        let n=SKNode();n.position=point(p);let ring=SKShapeNode(ellipseOf:CGSize(width:37,height:15));ring.strokeColor=color;ring.fillColor=color.withAlphaComponent(0.16);ring.lineWidth=1.5;ring.glowWidth=2;n.addChild(ring)
        let label=SKLabelNode(fontNamed:"Menlo-Bold");label.text=title;label.fontSize=9;label.fontColor=color;label.position=CGPoint(x:0,y:18);n.addChild(label);n.zPosition=3
        return n
    }
    private func rebuild(){
        zone=model.zone;world.removeAllChildren();npcNodes=[];cacheNodes=[];weather.removeAllChildren();drops=[]
        let sz=Map.size(model.zone)
        if let texture=bgTextures[model.zone] {let bg=SKSpriteNode(texture:texture,size:CGSize(width:sz.x,height:sz.y));bg.anchorPoint=CGPoint(x:0,y:1);bg.position = .zero;world.addChild(bg)}
        if model.zone == .refuge{
            for m in Map.merchants {let n=ActorNode(name:m.name);n.zPosition=3;world.addChild(n);npcNodes.append(n)}
            if let tex=bgTextures[.refuge]{
                // The merchant models stand behind the real stall foreground.
                for b in [Box(x:71,y:95,w:123,h:33),Box(x:229,y:96,w:143,h:32),Box(x:407,y:95,w:132,h:33),Box(x:416,y:176,w:129,h:33)]{
                    let slice=SKTexture(rect:CGRect(x:b.x/sz.x,y:1-(b.y+b.h)/sz.y,width:b.w/sz.x,height:b.h/sz.y),in:tex);slice.filteringMode = .linear
                    let front=SKSpriteNode(texture:slice,size:CGSize(width:b.w,height:b.h));front.anchorPoint=CGPoint(x:0,y:1);front.position=CGPoint(x:b.x,y:-b.y);front.zPosition=5;world.addChild(front)
                }
            }
            let exit=marker(Map.insideDoor,"SALIDA",Art.color(0x9aebca));world.addChild(exit)
        }else{
            world.addChild(marker(Map.outsideDoor,"REFUGIO",Art.color(0x9aeec5)))
            for p in Map.caches{let n=marker(p,"SUMINISTROS",Art.color(0xffd182));let box=SKSpriteNode(texture:Art.texture(Art.crate()),size:CGSize(width:29,height:23));box.position=CGPoint(x:0,y:7);box.zPosition=1;n.addChild(box);box.run(.repeatForever(.sequence([.moveBy(x:0,y:2,duration:0.65),.moveBy(x:0,y:-2,duration:0.65)])));world.addChild(n);cacheNodes.append(n)}
            enemyNode=ActorNode(name:"Referi_",hostile:true);enemyNode.zPosition=6;world.addChild(enemyNode)
            for _ in 0..<75{let p=CGMutablePath();p.move(to:.zero);p.addLine(to:CGPoint(x:-3,y:-12));let d=SKShapeNode(path:p);d.strokeColor=Art.color(0x9fc3d9).withAlphaComponent(0.28);d.lineWidth=0.75;d.position=CGPoint(x:CGFloat.random(in:0...max(1,size.width)),y:CGFloat.random(in:0...max(1,size.height)));weather.addChild(d);drops.append(d)}
        }
        playerNode=ActorNode(name:nil);playerNode.zPosition=7;world.addChild(playerNode)
        cameraPos=model.zone == .refuge ? Point(x:300,y:169):model.player.p
    }
    override func didChangeSize(_ oldSize:CGSize){super.didChangeSize(oldSize);if zone==nil{rebuild()}}
    func pulse(at p:Point,color:UIColor){
        let n=SKShapeNode(ellipseOf:CGSize(width:17,height:17));n.fillColor=color.withAlphaComponent(0.17);n.strokeColor=color;n.glowWidth=2;n.lineWidth=2;n.position=point(p);n.zPosition=9;world.addChild(n);n.run(.sequence([.group([.scale(to:5,duration:0.55),.fadeOut(withDuration:0.55)]),.removeFromParent()]))
    }
    override func update(_ currentTime:TimeInterval){
        let dt=prior==0 ? 0 : min(0.07,max(0,currentTime-prior));prior=currentTime;elapsed+=dt
        if active{model.step(dt,input:input,running:running)}
        if zone != model.zone || zone==nil{rebuild()}
        if model.stunned>prevStun+0.2{pulse(at:model.enemy.p,color:Art.color(0xf399f1))};prevStun=model.stunned
        if model.count>previousCount,model.zone == .city{pulse(at:model.player.p,color:Art.color(0xffd182))};previousCount=model.count
        playerNode.update(model.player,"player",bank,elapsed)
        if model.zone == .refuge{for (i,node) in npcNodes.enumerated(){let m=Map.merchants[i];node.update(Actor(p:m.p),m.name,bank,elapsed+Double(i)*0.5)}}
        else {
            enemyNode.update(model.enemy,"Referi_",bank,elapsed);enemyNode.body.alpha=model.stunned>0 ? 0.65:1
            enemyNode.label.fontColor=model.chasing ? Art.color(0xff675f):Art.color(0xffb4a4)
            for i in 0..<cacheNodes.count{cacheNodes[i].isHidden=model.taken[i]}
            for d in drops{d.position.x-=CGFloat(20*dt);d.position.y-=CGFloat(125*dt);if d.position.y<0{d.position.y=size.height;d.position.x=CGFloat.random(in:0...max(1,size.width))};if d.position.x<0{d.position.x=size.width}}
        }
        let s=Map.size(model.zone),vw=Double(size.width),vh=Double(size.height)
        guard vw>0,vh>0 else{return}
        zoom=model.zone == .refuge ? min(vw/s.x,vh/s.y):max(1.35,vh/270)
        let target=model.zone == .refuge ? Point(x:s.x/2,y:s.y/2):model.player.p
        let hx=vw/(2*zoom),hy=vh/(2*zoom)
        let c=Point(x:s.x<=hx*2 ? s.x/2:min(s.x-hx,max(hx,target.x)),y:s.y<=hy*2 ? s.y/2:min(s.y-hy,max(hy,target.y)))
        cameraPos=cameraPos+(c-cameraPos)*min(1,dt*11+0.05)
        world.setScale(CGFloat(zoom));world.position=CGPoint(x:vw/2-cameraPos.x*zoom,y:vh/2+cameraPos.y*zoom)
        tick+=dt;if tick>=0.08{tick=0;onTick?()}
    }
}
