import UIKit
import SpriteKit

enum Art {
    static func asset(_ name:String,_ ext:String)->UIImage? {
        guard let u=Bundle.main.url(forResource:name,withExtension:ext,subdirectory:"Assets") else{return nil}
        return UIImage(contentsOfFile:u.path)
    }
    static func texture(_ image:UIImage)->SKTexture{let t=SKTexture(image:image);t.filteringMode = .nearest;return t}
    static func color(_ hex:UInt32)->UIColor {UIColor(red:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)}
    static func pixelImage(_ w:Int,_ h:Int,_ block:(CGContext)->Void)->UIImage{
        let f=UIGraphicsImageRendererFormat();f.scale=1;f.opaque=false
        return UIGraphicsImageRenderer(size:CGSize(width:w,height:h),format:f).image{v in v.cgContext.interpolationQuality = .none;v.cgContext.setShouldAntialias(false);block(v.cgContext)}
    }
    static func fill(_ c:CGContext,_ x:Int,_ y:Int,_ w:Int,_ h:Int,_ color:UInt32){c.setFillColor(self.color(color).cgColor);c.fill(CGRect(x:x,y:y,width:w,height:h))}
    // Read the original skin UV atlas rather than regenerating faces. Distinct front/back/side frames.
    static func skinFrame(_ name:String,_ dir:Direction,_ walk:Int)->UIImage {
        guard let tex=asset(name,"png")?.cgImage else{return playerFrame(dir,walk)}
        let slim=(name=="PedroPony"||name=="Ankor"),arm=slim ? 3:4
        let gait=[0,1,0,-1][walk%4],bob=walk==1||walk==3 ? 1:0
        return pixelImage(24,38){c in
            func crop(_ u:Int,_ v:Int,_ w:Int,_ h:Int,_ x:Int,_ y:Int){
                guard let part=tex.cropping(to:CGRect(x:u,y:v,width:w,height:h)) else{return}
                UIImage(cgImage:part).draw(in:CGRect(x:x,y:y,width:w,height:h),blendMode:.normal,alpha:1)
            }
            func part(_ u:Int,_ v:Int,_ ou:Int,_ ov:Int,_ w:Int,_ h:Int,_ x:Int,_ y:Int){crop(u,v,w,h,x,y+bob);crop(ou,ov,w,h,x,y+bob)}
            let x=4,y=2,back=dir == .up
            if dir == .left || dir == .right {
                let right=dir == .right
                // The narrow side is the actual side of the texture, with the front corner visible.
                part(right ? 0:16,8,right ? 32:48,8,8,8,x+4,y)
                part(right ? 16:28,20,right ? 16:28,36,4,12,x+6,y+8)
                part(right ? 40:44+arm,20,right ? 40:44+arm,36,4,12,x+5+(gait>0 ? 1:0),y+8)
                part(right ? 0:8,20,right ? 0:8,36,4,12,x+5+gait,y+20)
                part(right ? 16:24,52,right ? 0:8,52,4,12,x+7-gait,y+20)
            }else if back {
                part(24,8,56,8,8,8,x+4,y)
                part(32,20,32,36,8,12,x+4,y+8)
                part(44-(slim ? 1:0),52,60-(slim ? 1:0),52,arm,12,x+4-arm,y+8+gait)
                part(52-(slim ? 1:0),20,52-(slim ? 1:0),36,arm,12,x+12,y+8-gait)
                part(28,52,12,52,4,12,x+4,y+20+gait)
                part(12,20,12,36,4,12,x+8,y+20-gait)
            }else{
                part(8,8,40,8,8,8,x+4,y)
                part(20,20,20,36,8,12,x+4,y+8)
                part(44,20,44,36,arm,12,x+4-arm,y+8-gait)
                part(36,52,52,52,arm,12,x+12,y+8+gait)
                part(4,20,4,36,4,12,x+4,y+20+gait)
                part(20,52,4,52,4,12,x+8,y+20-gait)
            }
        }
    }
    static func playerFrame(_ dir:Direction,_ walk:Int)->UIImage {
        let gait=[0,1,0,-1][walk%4],bob=walk%2
        return pixelImage(24,38){c in
            func r(_ x:Int,_ y:Int,_ w:Int,_ h:Int,_ col:UInt32){fill(c,x,y+bob,w,h,col)}
            // Original survivor sprite: outline, layered jacket, boots and backpack.
            r(7,2,10,2,0x121923);r(5,4,14,7,0x121923);r(6,11,12,5,0x222a30)
            r(7,4,10,4,0x353b3d);r(8,3,5,2,0x556060);r(6,7,3,3,0x272c2b)
            if dir != .up {r(8,9,9,6,0xc99976);r(8,12,3,2,0xa06c57);r(9,10,2,1,0x26282b);r(14,10,2,1,0x26282b)}
            else{r(7,8,10,8,0x323b3b);r(9,9,5,4,0x424d4d)}
            r(6,15,12,14,0x18272d);r(7,16,10,11,0x3f6e6a);r(8,17,8,3,0x5e9183);r(7,24,10,3,0x315351)
            r(3,17+gait,4,11,0x234044);r(4,17+gait,2,7,0x56877b);r(4,25+gait,3,2,0xc28e70)
            r(17,17-gait,4,11,0x234044);r(18,17-gait,2,7,0x56877b);r(17,25-gait,3,2,0xc28e70)
            if dir == .up{r(8,16,9,10,0x44392e);r(9,17,7,8,0x9a784d);r(10,18,5,3,0xc7a46a);r(10,23,5,1,0x4d4439)}
            else{r(11,16,2,11,0x182d31);r(8,21,2,2,0xa1ad91);r(14,21,2,2,0xa1ad91)}
            r(7,28+gait,5,6,0x283b47);r(13,28-gait,5,6,0x283b47);r(7,33+gait,6,3,0x171e24);r(12,33-gait,6,3,0x171e24);r(8,29+gait,3,2,0x546570)
        }
    }
    static func crate()->UIImage {pixelImage(24,19){c in
        fill(c,1,2,22,16,0x212b29);fill(c,2,3,20,13,0x776238);fill(c,3,3,18,4,0xb79a57)
        for y in [8,12]{fill(c,3,y,18,1,0x493b2c)};fill(c,4,3,2,13,0x355148);fill(c,18,3,2,13,0x355148);fill(c,10,8,4,3,0xc8c998)
    }}
}
final class SpriteBank {
    private var frames=[String:[SKTexture]]()
    private var portraits=[String:UIImage]()
    func frame(_ name:String,_ dir:Direction,_ walk:Int)->SKTexture{
        let key=name+String(dir.rawValue)
        if frames[key]==nil {frames[key]=(0..<4).map{Art.texture(name=="player" ? Art.playerFrame(dir,$0):Art.skinFrame(name,dir,$0))}}
        return frames[key]![walk%4]
    }
    func portrait(_ name:String)->UIImage{
        if let im=portraits[name]{return im}
        let im=Art.skinFrame(name,.down,0)
        let p:UIImage
        if let crop=im.cgImage?.cropping(to:CGRect(x:4,y:2,width:16,height:20)){p=UIImage(cgImage:crop)}else{p=im}
        portraits[name]=p;return p
    }
}
