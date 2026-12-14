import UIKit
import SpriteKit

private let ink=Art.color(0x101b24),pale=Art.color(0xece7d5),green=Art.color(0xa4dac0),gold=Art.color(0xf2c47f)
private func label(_ text:String="",_ size:CGFloat=13,_ color:UIColor=pale,_ bold:Bool=false)->UILabel{
    let l=UILabel();l.text=text;l.font=UIFont.monospacedSystemFont(ofSize:size,weight:bold ? .bold:.medium);l.textColor=color;l.numberOfLines=1;l.adjustsFontSizeToFitWidth=true;l.minimumScaleFactor=0.7;l.isUserInteractionEnabled=false;return l
}
private func card(_ fill:UIColor=ink.withAlphaComponent(0.9))->UIView{
    let v=UIView();v.backgroundColor=fill;v.layer.cornerRadius=9;v.layer.borderColor=Art.color(0x819f9b).withAlphaComponent(0.65).cgColor;v.layer.borderWidth=1;return v
}
private func button(_ text:String,accent:Bool=false)->UIButton{
    let b=UIButton(type:.system);b.setTitle(text,for:.normal);b.titleLabel?.font=UIFont.monospacedSystemFont(ofSize:13,weight:.bold);b.titleLabel?.adjustsFontSizeToFitWidth=true;b.titleLabel?.minimumScaleFactor=0.65;b.setTitleColor(accent ? ink:pale,for:.normal);b.setTitleColor(pale.withAlphaComponent(0.35),for:.disabled);b.backgroundColor=accent ? green:ink.withAlphaComponent(0.88);b.layer.cornerRadius=9;b.layer.borderWidth=1;b.layer.borderColor=(accent ? green:Art.color(0x90a5a0)).cgColor;b.accessibilityLabel=text;return b
}
final class Passthrough:UIView{
    override func hitTest(_ p:CGPoint,with event:UIEvent?)->UIView?{let result=super.hitTest(p,with:event);return result===self ? nil:result}
}
final class Joystick:UIView{
    var change:((Point)->Void)?;private var finger:UITouch?;private var value=Point(x:0,y:0)
    override init(frame:CGRect){super.init(frame:frame);isMultipleTouchEnabled=false;backgroundColor = .clear;isAccessibilityElement=true;accessibilityLabel="Joystick de movimiento"}
    required init?(coder:NSCoder){fatalError("init(coder:)")}
    func reset(){finger=nil;value=Point(x:0,y:0);change?(value);setNeedsDisplay()}
    private func sample(_ t:UITouch){
        let p=t.location(in:self),r=Double(min(bounds.width,bounds.height)*0.33),x=Double(p.x-bounds.midX)/r,y=Double(p.y-bounds.midY)/r,n=hypot(x,y)
        value=Point(x:n>1 ? x/n:x,y:n>1 ? y/n:y);change?(value);setNeedsDisplay()
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){if finger==nil,let t=touches.first{finger=t;sample(t)}}
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){if let t=finger,touches.contains(t){sample(t)}}
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){if let t=finger,touches.contains(t){reset()}}
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?){reset()}
    override func draw(_ rect:CGRect){
        guard let c=UIGraphicsGetCurrentContext() else{return}
        let r=min(bounds.width,bounds.height)/2-2,center=CGPoint(x:bounds.midX,y:bounds.midY),base=CGRect(x:center.x-r,y:center.y-r,width:r*2,height:r*2)
        c.setFillColor(ink.withAlphaComponent(0.58).cgColor);c.fillEllipse(in:base);c.setStrokeColor(pale.withAlphaComponent(0.45).cgColor);c.setLineWidth(1.8);c.strokeEllipse(in:base)
        let k=CGPoint(x:center.x+CGFloat(value.x)*r*0.64,y:center.y+CGFloat(value.y)*r*0.64),d=r*0.82
        c.setFillColor(Art.color(0xa8c4bb).withAlphaComponent(0.46).cgColor);c.fillEllipse(in:CGRect(x:k.x-d/2,y:k.y-d/2,width:d,height:d));c.setStrokeColor(green.withAlphaComponent(0.7).cgColor);c.setLineWidth(1.7);c.strokeEllipse(in:CGRect(x:k.x-d/2,y:k.y-d/2,width:d,height:d))
    }
}
final class Meter:UIView{
    var value=1.0{didSet{setNeedsDisplay()}}
    var tint:UIColor=green
    override func draw(_ r:CGRect){let c=UIGraphicsGetCurrentContext();c?.setFillColor(Art.color(0x334650).cgColor);c?.fill(r);c?.setFillColor(tint.cgColor);c?.fill(CGRect(x:0,y:0,width:r.width*max(0,min(1,CGFloat(value))),height:r.height))}
}
final class Minimap:UIView{
    weak var model:GameModel?
    override func draw(_ rect:CGRect){
        guard let m=model,let c=UIGraphicsGetCurrentContext() else{return}
        let scale=min(bounds.width/CGFloat(Map.citySize.x),bounds.height/CGFloat(Map.citySize.y))
        c.setFillColor(ink.cgColor);c.fill(bounds)
        c.setFillColor(Art.color(0x53656b).cgColor);for b in Map.blocks{c.fill(CGRect(x:CGFloat(b.x)*scale,y:CGFloat(b.y)*scale,width:CGFloat(b.w)*scale,height:CGFloat(b.h)*scale))}
        func dot(_ p:Point,_ color:UIColor){c.setFillColor(color.cgColor);c.fillEllipse(in:CGRect(x:CGFloat(p.x)*scale-2.4,y:CGFloat(p.y)*scale-2.4,width:5,height:5))}
        for i in 0..<3 where !m.taken[i] {dot(Map.caches[i],gold)};dot(Map.outsideDoor,green);if m.chasing{dot(m.enemy.p,.systemRed)};dot(m.player.p,pale)
    }
}
final class GameController:UIViewController{
    private let sk=SKView(),scene=WorldScene(size:CGSize(width:800,height:390)),hud=Passthrough()
    private let stats=card(),statNames=[label("VIDA",10,pale,true),label("HAMBRE",10,pale,true),label("ENERGÍA",10,pale,true)]
    private let hp=Meter(),food=Meter(),energy=Meter()
    private let timePanel=card(),clock=label("",12,pale,true),wanted=label("",14,gold,true)
    private let objective=label("",12,green,true),alert=label("",19,Art.color(0xffa39a),true),hint=label("",11,pale,true),inventory=label("",11,pale,true)
    private let mini=Minimap(),pause=button("Ⅱ"),action=button("ACCIÓN",accent:true),run=button("CORRER"),eat=button("COMER"),crystal=button("◆ 0"),heal=button("✚ 0"),stick=Joystick()
    private let overlay=UIView(),mainPanel=UIView(),menuTitle=label("",39,pale,true),menuDesc=label("",14,pale),start=button("NUEVA PARTIDA  →",accent:true),resume=button("CONTINUAR"),version=label("0.2 · NATIVO",10,green,true)
    private let shopShade=UIView(),shopCard=card(),merchant=label("",18,pale,true),merchantRole=label("",11,green,true),merchantSpeech=label("",13,pale),shopMoney=label("",13,gold,true),close=button("✕"),portrait=UIImageView(),shopMessage=label("",11,green,true),stock=UIStackView()
    private var menuMode="title",openMerchant:Int?=nil,alerted=false,controlViews:[UIView]=[]
    override var prefersStatusBarHidden:Bool{true}
    override var prefersHomeIndicatorAutoHidden:Bool{true}
    override var supportedInterfaceOrientations:UIInterfaceOrientationMask{.landscape}
    override var preferredInterfaceOrientationForPresentation:UIInterfaceOrientation{.landscapeRight}
    override func viewDidLoad(){
        super.viewDidLoad();view.backgroundColor=ink;view.isMultipleTouchEnabled=true;sk.isMultipleTouchEnabled=true;sk.ignoresSiblingOrder=true;sk.preferredFramesPerSecond=60;view.addSubview(sk);sk.presentScene(scene);view.addSubview(hud)
        for v in [stats,timePanel,objective,alert,hint,inventory,mini,pause,action,run,eat,crystal,heal,stick]{hud.addSubview(v)}
        [hp,food,energy].enumerated().forEach{i,m in stats.addSubview(statNames[i]);stats.addSubview(m);m.layer.cornerRadius=2;m.clipsToBounds=true}
        hp.tint=Art.color(0xdb6b70);food.tint=gold;energy.tint=green
        timePanel.addSubview(clock);timePanel.addSubview(wanted);for l in [clock,wanted,objective,alert,hint,inventory]{l.textAlignment = .center;l.layer.shadowColor=UIColor.black.cgColor;l.layer.shadowOpacity=0.85;l.layer.shadowRadius=2;l.layer.shadowOffset=CGSize(width:0,height:1)}
        objective.backgroundColor=ink.withAlphaComponent(0.82);objective.layer.cornerRadius=4;objective.clipsToBounds=true
        hint.backgroundColor=ink.withAlphaComponent(0.7);hint.layer.cornerRadius=5;hint.clipsToBounds=true
        inventory.backgroundColor=ink.withAlphaComponent(0.8);inventory.layer.cornerRadius=5;inventory.clipsToBounds=true
        alert.numberOfLines=2;alert.minimumScaleFactor=0.6
        mini.layer.cornerRadius=4;mini.layer.borderWidth=1;mini.layer.borderColor=Art.color(0x78958d).cgColor;mini.clipsToBounds=true;mini.isUserInteractionEnabled=false
        controlViews=[stick,action,run,eat,crystal,heal]
        action.layer.cornerRadius=35;run.layer.cornerRadius=28;eat.layer.cornerRadius=25
        action.titleLabel?.font=UIFont.monospacedSystemFont(ofSize:12,weight:.heavy)
        run.titleLabel?.font=UIFont.monospacedSystemFont(ofSize:10,weight:.bold);eat.titleLabel?.font=UIFont.monospacedSystemFont(ofSize:10,weight:.bold)
        crystal.backgroundColor=Art.color(0x3a2750).withAlphaComponent(0.93);heal.backgroundColor=Art.color(0x244138).withAlphaComponent(0.93)
        stick.change={[weak self] input in self?.scene.input=input}
        action.addAction(UIAction{[weak self] _ in self?.interact()},for:.touchUpInside)
        pause.addAction(UIAction{[weak self] _ in self?.showMenu("paused")},for:.touchUpInside)
        eat.addAction(UIAction{[weak self] _ in _=self?.scene.model.eat();self?.refresh()},for:.touchUpInside)
        heal.addAction(UIAction{[weak self] _ in if self?.scene.model.heal()==true{self?.feedback()};self?.refresh()},for:.touchUpInside)
        crystal.addAction(UIAction{[weak self] _ in if self?.scene.model.crystal()==true{self?.feedback()};self?.refresh()},for:.touchUpInside)
        run.addTarget(self,action:#selector(runStart),for:.touchDown);run.addTarget(self,action:#selector(runStop),for:[.touchUpInside,.touchUpOutside,.touchCancel,.touchDragExit])
        // Native menu, not a web view. Labels never receive selectable-text interactions.
        overlay.backgroundColor=ink.withAlphaComponent(0.68);view.addSubview(overlay);overlay.addSubview(mainPanel)
        mainPanel.backgroundColor=ink.withAlphaComponent(0.93);mainPanel.layer.cornerRadius=16;mainPanel.layer.borderWidth=1;mainPanel.layer.borderColor=Art.color(0x78958d).cgColor
        for v in [menuTitle,menuDesc,start,resume,version]{mainPanel.addSubview(v)}
        menuTitle.numberOfLines=2;menuDesc.numberOfLines=3;menuDesc.lineBreakMode = .byWordWrapping
        start.addAction(UIAction{[weak self] _ in self?.startGame()},for:.touchUpInside)
        resume.addAction(UIAction{[weak self] _ in self?.resumeGame()},for:.touchUpInside)
        shopShade.backgroundColor=UIColor.black.withAlphaComponent(0.53);view.addSubview(shopShade);shopShade.addSubview(shopCard)
        for v in [portrait,merchant,merchantRole,merchantSpeech,shopMoney,close,shopMessage,stock]{shopCard.addSubview(v)}
        portrait.contentMode = .scaleAspectFit;portrait.layer.magnificationFilter = .nearest;portrait.backgroundColor=Art.color(0x2a3c43);portrait.layer.cornerRadius=5;portrait.clipsToBounds=true
        merchantSpeech.numberOfLines=2;merchantSpeech.lineBreakMode = .byWordWrapping
        stock.axis = .horizontal;stock.distribution = .fillEqually;stock.spacing=8
        close.addAction(UIAction{[weak self] _ in self?.closeShop()},for:.touchUpInside);shopShade.isHidden=true
        scene.onTick={[weak self] in self?.refresh()};showMenu("title")
        NotificationCenter.default.addObserver(self,selector:#selector(willResign),name:UIApplication.willResignActiveNotification,object:nil)
    }
    override func viewDidLayoutSubviews(){
        super.viewDidLayoutSubviews();let b=view.bounds,s=view.safeAreaInsets,w=b.width,h=b.height,L=max(s.left,12),R=max(s.right,12),T=max(s.top,10),B=max(s.bottom,9),center=w/2
        sk.frame=b;hud.frame=b;overlay.frame=b;shopShade.frame=b
        let statsW:CGFloat=w<700 ? 143:159
        stats.frame=CGRect(x:L,y:T,width:statsW,height:64)
        for (i,m) in [hp,food,energy].enumerated(){let y=CGFloat(9+i*17);statNames[i].frame=CGRect(x:8,y:y-2,width:65,height:13);m.frame=CGRect(x:70,y:y+3,width:statsW-80,height:5)}
        timePanel.frame=CGRect(x:center-68,y:T,width:136,height:43);clock.frame=CGRect(x:3,y:3,width:130,height:18);wanted.frame=CGRect(x:3,y:21,width:130,height:17)
        objective.frame=CGRect(x:center-min(150,w*0.22),y:T+49,width:min(300,w*0.44),height:24)
        pause.frame=CGRect(x:w-R-42,y:T,width:42,height:42)
        mini.frame=CGRect(x:w-R-42-108,y:T,width:100,height:67)
        let joySize:CGFloat=h<355 ? 102:116
        stick.frame=CGRect(x:L+10,y:h-B-joySize-10,width:joySize,height:joySize)
        action.frame=CGRect(x:w-R-76,y:h-B-77,width:70,height:70);run.frame=CGRect(x:action.frame.minX-66,y:h-B-65,width:56,height:56);eat.frame=CGRect(x:run.frame.minX-59,y:h-B-59,width:50,height:50)
        crystal.frame=CGRect(x:w-R-59,y:action.frame.minY-43,width:54,height:35);heal.frame=CGRect(x:crystal.frame.minX-60,y:action.frame.minY-43,width:54,height:35)
        let hintWidth=max(136,min(320,w-joySize-225-L-R))
        hint.frame=CGRect(x:center-hintWidth/2,y:h-B-56,width:hintWidth,height:26)
        inventory.frame=CGRect(x:center-min(150,w*0.23),y:h-B-20,width:min(300,w*0.46),height:19)
        alert.frame=CGRect(x:w*0.18,y:T+84,width:w*0.64,height:45)
        let pw=min(430,w-L-R-28),ph=min(268,h-T-B-14)
        mainPanel.frame=CGRect(x: center-pw/2,y:(h-ph)/2,width:pw,height:ph)
        menuTitle.frame=CGRect(x:24,y:16,width:pw-48,height:62);menuDesc.frame=CGRect(x:24,y:76,width:pw-48,height:55)
        start.frame=CGRect(x:24,y:ph-104,width:pw-48,height:43);resume.frame=CGRect(x:24,y:ph-55,width:pw-48,height:34);version.frame=CGRect(x:24,y:ph-21,width:pw-48,height:14)
        if resume.isHidden{start.frame=CGRect(x:24,y:ph-70,width:pw-48,height:44)}
        let sw=min(620,w-L-R-16),sh=min(205,h-T-B-20)
        shopCard.frame=CGRect(x:center-sw/2,y:h-B-sh,width:sw,height:sh)
        portrait.frame=CGRect(x:13,y:11,width:47,height:58);merchant.frame=CGRect(x:69,y:13,width:sw-200,height:23);merchantRole.frame=CGRect(x:69,y:38,width:sw-200,height:16);close.frame=CGRect(x:sw-46,y:10,width:35,height:35);shopMoney.frame=CGRect(x:sw-128,y:14,width:75,height:23);shopMoney.textAlignment = .right
        merchantSpeech.frame=CGRect(x:13,y:72,width:sw-26,height:40);stock.frame=CGRect(x:13,y:115,width:sw-26,height:max(42,sh-142));shopMessage.frame=CGRect(x:13,y:sh-22,width:sw-26,height:15)
    }
    @objc private func runStart(){scene.running=true;run.backgroundColor=Art.color(0x416d59)}
    @objc private func runStop(){scene.running=false;run.backgroundColor=ink.withAlphaComponent(0.88)}
    @objc private func willResign(){if scene.active || openMerchant != nil{showMenu("paused")}}
    private func feedback(){UIImpactFeedbackGenerator(style:.light).impactOccurred()}
    private func startGame(){feedback();scene.restart();resumeGame()}
    private func resumeGame(){if scene.model.status == .banned{scene.model.continueAfterBan()};overlay.isHidden=true;shopShade.isHidden=true;hud.isHidden=false;menuMode="playing";scene.active=true;scene.input=Point(x:0,y:0);refresh()}
    private func showMenu(_ mode:String){
        menuMode=mode;scene.active=false;scene.input=Point(x:0,y:0);stick.reset();runStop();scene.model.shop=nil;openMerchant=nil;shopShade.isHidden=true;hud.isHidden=true;overlay.isHidden=false
        switch mode{
        case "paused":menuTitle.text="EN PAUSA";menuDesc.text="La resistencia te espera.";start.setTitle("NUEVA PARTIDA",for:.normal);resume.setTitle("CONTINUAR",for:.normal);resume.isHidden=false
        case "banned":menuTitle.text="BANEADO DE VOOPO CITY";menuTitle.textColor=Art.color(0xff8d85);menuDesc.text="Referi_ te encontró. Perdiste parte de las monedas y suministros.";start.setTitle("NUEVA PARTIDA",for:.normal);resume.setTitle("VOLVER AL REFUGIO",for:.normal);resume.isHidden=false
        case "won":menuTitle.text="¡SOBREVIVISTE!";menuDesc.text="Recuperaste los suministros y regresaste a salvo. dantek202 está orgulloso de ti.";start.setTitle("VOLVER A JUGAR →",for:.normal);resume.isHidden=true
        case "dead":menuTitle.text="FIN DE LA NOCHE";menuDesc.text="Te quedaste sin vida. La resistencia necesita otra oportunidad.";start.setTitle("VOLVER A JUGAR →",for:.normal);resume.isHidden=true
        default:menuTitle.text="VOOPO CITY";menuDesc.text="La ciudad está bajo su control.\nSobrevive a la noche.";start.setTitle("NUEVA PARTIDA  →",for:.normal);resume.isHidden=true
        }
        if mode != "banned"{menuTitle.textColor=pale};view.setNeedsLayout()
    }
    private func interact(){
        guard menuMode=="playing",openMerchant==nil else{return};scene.model.interact();feedback()
        if let n=scene.model.shop{openShop(n)};refresh()
    }
    private func openShop(_ i:Int){
        scene.active=false;stick.reset();runStop();openMerchant=i;shopShade.isHidden=false;controlViews.forEach{$0.isHidden=true}
        let m=Map.merchants[i];merchant.text=m.name;merchantRole.text=m.role;merchantSpeech.text=m.speech;portrait.image=scene.bank.portrait(m.name);shopMessage.text="Elige un objeto."
        for v in stock.arrangedSubviews{stock.removeArrangedSubview(v);v.removeFromSuperview()}
        let symbols:[Item:String]=[.crystal:"◆",.kit:"✚",.shield:"⬟",.ration:"▧",.meal:"◈",.boost:"ϟ"]
        for o in m.stock{
            let b=button("\(symbols[o.item] ?? "•") \(o.name)\n● \(o.price)");b.titleLabel?.numberOfLines=2;b.titleLabel?.textAlignment = .center;b.titleLabel?.font=UIFont.monospacedSystemFont(ofSize:12,weight:.bold)
            b.addAction(UIAction{[weak self] _ in guard let self=self else{return};let success=self.scene.model.purchase(o.item);self.shopMessage.text=success ? "¡Compra realizada!":"No tienes suficientes monedas.";if success{self.feedback()};self.updateShopBalance();self.refresh()},for:.touchUpInside);stock.addArrangedSubview(b)
        }
        updateShopBalance()
    }
    private func updateShopBalance(){guard let i=openMerchant else{return};shopMoney.text="● \(scene.model.coins)";for (n,v) in stock.arrangedSubviews.enumerated(){(v as? UIButton)?.isEnabled=scene.model.coins>=Map.merchants[i].stock[n].price}}
    private func closeShop(){scene.model.shop=nil;openMerchant=nil;shopShade.isHidden=true;controlViews.forEach{$0.isHidden=false};scene.active=true;refresh()}
    private func refresh(){
        guard menuMode=="playing" else{return};let m=scene.model
        if m.status != .playing{feedback();showMenu(m.status == .banned ? "banned":m.status == .won ? "won":"dead");return}
        hp.value=m.hp/100;food.value=m.hunger/100;energy.value=m.energy/100;clock.text=m.clock;wanted.text=String(repeating:"●",count:m.wanted)+String(repeating:"○",count:3-m.wanted)
        objective.text=m.objective;inventory.text="CAJAS \(m.count)/3  ·  COMIDA \(m.rations)  ·  ● \(m.coins)";alert.text=m.notice;alert.textColor=m.chasing ? Art.color(0xff8c80):green;hint.text=m.nearest().map{"ACCIÓN · "+$0.label};hint.isHidden=hint.text==nil || openMerchant != nil
        crystal.setTitle("◆ \(m.crystals)",for:.normal);heal.setTitle("✚ \(m.kits)",for:.normal);crystal.isEnabled=m.zone == .city && m.crystals>0;heal.isEnabled=m.kits>0 && m.hp<98
        mini.isHidden=m.zone != .city;mini.model=m;mini.setNeedsDisplay()
        if m.chasing && !alerted{UINotificationFeedbackGenerator().notificationOccurred(.warning)};alerted=m.chasing
    }
}
