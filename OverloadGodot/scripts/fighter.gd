extends "res://scripts/paint.gd"

# 图集与锚点与网页版一致，左上角原点。可用同尺寸透明图覆盖各部位。
const SHEETS = {"A":preload("res://art/A.webp"),"B":preload("res://art/B.webp"),"C":preload("res://art/C.webp"),"D":preload("res://art/D.webp")}
const ASSET_PATHS = {
 "body":{}, # 例如 "kana_A": "res://art/stand.png"
 "costume":{}, # 例如 "vesper_C_LEGS_broken": "res://art/torn.png"，支持 intact、torn、broken、bound
 "sockets":{}, # 例如 "socket_chest":"res://art/node.png"，以锚点居中
 "face":{} # 例如 "vesper_B_heart":"res://art/blush.png"
}
static var frames = {}
var u: Dictionary
var team: Color
var aimed := false
var still := false
var frozen := false
var t := 0.0
var shake := 0.0
var pose := ""
var points := []
var source: Rect2
var origin: Vector2
var height: float
var skin := ""
var snapshot := ""

func setup(unit,count):
 u = unit
 if frames.is_empty():frames = JSON.parse_string(FileAccess.get_file_as_string("res://art/anchors.json"))
 team=B if u.i<0 else R
 var multi=u.i>=0 and count>1
 var centers=[[1460],[1210,1650],[920,1310,1700]]
 position=Vector2(445 if u.i<0 else centers[count-1][u.i],580 if multi else 730)
 scale=Vector2.ONE*([1.0,0.71,0.61][count-1] if multi else 1.0)
 t=0.4*u.i
 refresh()

func _ready():
 for layer in get_children():
  layer.draw.connect(draw_layer.bind(layer))

func refresh():
 if not u:return
 var s=str(u)
 if snapshot==s:return
 snapshot=s
 pose=Game.pose(u)
 skin=("kana_" if u.i<0 else "vesper_")+pose
 var f=frames[pose][int(u.i>=0)]
 points=f[5]
 source=Rect2(f[0],f[1],f[2],f[3])
 height=f[4]
 var ratio=height/f[3]
 origin=Vector2((-f[2]/2.0-(91 if pose=="A" and u.i>=0 else 0))*ratio,-height)
 for node in get_children():
  if node!=$Shadow:
   node.position=origin
   node.scale=Vector2.ONE*ratio
  node.queue_redraw()
 modulate=Color(1,1,1,0.48 if u.dead else 1.0)

func _process(delta):
 if frozen or not u:return
 t+=delta
 shake=maxf(0,shake-delta*4.2)
 var bob = 1.0 if still or u.dead else 1.0+0.005*sin(t*2.2)
 for child in get_children():
  if child==$Shadow:continue
  child.position.y=-height*bob
  child.position.x=origin.x+(sin(t*127)*shake*14 if not still else 0)
  child.scale.y=height/source.size.y*bob
 $Body.modulate=Color.WHITE*(1.0+shake*0.7+(0.21 if aimed else 0.0))
 if not still:
  if u.gel or u.bind or u.probe or u.pulse:$Sockets.queue_redraw()
  if u.load>25 or u.gel or u.sens:$Fluids.queue_redraw()

func mark(active):
 if aimed==active:return
 aimed=active
 $Shadow.queue_redraw()
 $Body.queue_redraw()

func pt(n):
 return Vector2(points[n][0],points[n][1])

func override_art(layer,category,key):
 var path=ASSET_PATHS[category].get(key,"")
 if path.is_empty():return false
 layer.draw_texture_rect(load(path),Rect2(Vector2.ZERO,source.size),false)
 return true

func draw_layer(l):
 if not u:return
 match str(l.name):
  "Shadow":
   var c=Y if aimed else team
   l.draw_set_transform(Vector2(0,-5),0,Vector2(1,0.16))
   l.draw_circle(Vector2.ZERO,285,Color("040a14ce"))
   for rad in [275,294]:
    l.draw_arc(Vector2.ZERO,rad,0,TAU,110,Color(c,0.25),17,true)
    l.draw_arc(Vector2.ZERO,rad,0,TAU,110,c,3,true)
   for i in range(36):
    l.draw_arc(Vector2.ZERO,308,i*TAU/36,i*TAU/36+0.11,6,c,6,true)
  "Body":
   if override_art(l,"body",skin):return
   var rect=Rect2(Vector2.ZERO,source.size)
   var sheet=SHEETS[pose]
   var shade=[Color.WHITE,Color("d7c6ff"),Color("aef5ff")][maxi(u.i,0)]
   if aimed or u.sens:
    var c=Y if aimed else Color("fa4097")
    for i in range(8):
     l.draw_texture_rect_region(sheet,Rect2(Vector2.RIGHT.rotated(i*PI/4)*12,source.size),source,Color(c,0.19))
   if pose=="A":
    # 分开图集中央相互越界的枪和刀。
    var cuts = [[0,0,680,710],[0,710,637,175],[0,885,680,139]] if u.i<0 else [[54,0,852,620],[0,620,906,266],[70,886,836,138]]
    for v in cuts:
     var dest=Rect2(v[0],v[1],v[2],v[3])
     l.draw_texture_rect_region(sheet,dest,Rect2(dest.position+source.position,dest.size),shade)
   else:l.draw_texture_rect_region(sheet,rect,source,shade)
  "Costume":
   for i in range(6):
    var v=u.armor[i]
    var state="intact" if v>50 else ("torn" if v else "broken")
    var key=skin+"_"+Game.SLOTS[i]+"_"
    if u.bind and override_art(l,"costume",key+"bound"):continue
    if override_art(l,"costume",key+state) or v>50:continue
    for j in range(1 if v else 3):
     var a=pt(4+i)+Vector2(0,j*20)
     var vec=Vector2(29 if v else 47,-17)
     if pose=="D":vec=vec.rotated(PI/2)
     l.draw_line(a-vec,a+vec,Color("1b111f"),9,true)
     l.draw_line(a-vec*0.9,a+vec*0.9,Color("ff8448" if i in [0,5] else "e4a58c"),5,true)
     for k in [-0.52,-0.3,0.4]:
      var b=a+k*vec
      l.draw_line(b-Vector2(4,7),b+Vector2(4,7),Color("efe6d9"),1.6,true)
  "Sockets":sockets(l)
  "Face":
   var mood="overload" if u.load>=90 else ("heart" if u.load>=65 else ("blush" if u.sens or u.load>=30 else "cold"))
   if override_art(l,"face",skin+"_"+mood) or mood=="cold":return
   l.draw_circle(pt(0)+Vector2(0,15),20,Color("ff498352"))
   if mood in ["heart","overload"]:
    var heart=load("res://art/icons/heart.svg")
    l.draw_texture_rect(heart,Rect2(pt(0)-Vector2(13,13),Vector2(26,26)),false,Color("ff2074"))
   if mood=="overload":l.draw_circle(pt(1),8,Color("e96786"))
  "Fluids":
   if u.load>25 or u.gel or u.sens:
    for i in [0,5,8]:
     var h=fmod(t*55+i*17,80)
     l.draw_circle(pt(i)+Vector2(18,h),4,Color(0.9,1,1,1-h/80.0))

func accessory(l,key,p,size_px):
 if key not in ASSET_PATHS.sockets:return false
 l.draw_texture_rect(load(ASSET_PATHS.sockets[key]),Rect2(p-size_px/2,size_px),false)
 return true

func sockets(l):
 var chest=pt(2)
 var hip=pt(3)
 var mouth=pt(1)
 var mid=(chest+hip)/2
 if u.gel and not accessory(l,"socket_parasite",hip,Vector2(310,230)):
  for i in range(-2,3):
   var q=hip+Vector2(i*48,15*sin(i+t*3))
   l.draw_circle(q,55,Color("37fbc05c"))
   l.draw_arc(q,54,PI,PI*1.45,15,Color("c0ffec"),4,true)
   l.draw_circle(q+Vector2(0,40+fmod(t*70+i*23+70,95)),7,Color("65efcaaf"))
 if u.bind and not accessory(l,"socket_body",mid,Vector2(460,520)):
  for i in range(6):
   var v=Vector2(170,90*(-1 if i%2 else 1))
   var p=mid+Vector2(0,-110+i*52)
   l.draw_line(p-v,p+v,Color("a041ff99"),17,true)
   l.draw_line(p-v,p+v,Color("e4bcff"),5,true)
   l.draw_circle(p+v*sin(i+t*4),7,WHITE)
  l.draw_circle(mid,32,Color("361550"))
  l.draw_texture_rect(preload("res://art/icons/chain.svg"),Rect2(mid-Vector2(24,24),Vector2(48,48)),false)
 if u.probe and not accessory(l,"socket_groin",hip,Vector2(124,85)):
  var p=hip+Vector2(sin(t*105)*4,cos(t*95)*3)
  l.draw_circle(p,34,Color("0c233d"))
  l.draw_circle(p,32,B,false,5,true)
  l.draw_circle(p,16,WHITE)
  for a in [0,PI]:l.draw_arc(p,49+5*sin(t*16),a-0.7,a+0.7,20,B,5,true)
 if u.pulse and not accessory(l,"socket_chest",chest,Vector2(180,150)):
  var wire=PackedVector2Array([chest-Vector2(48,0),chest+Vector2(-22,93),chest+Vector2(29,65),chest+Vector2(48,0)])
  l.draw_polyline(wire,DARK,11,true)
  l.draw_polyline(wire,Y,4,true)
  for j in [-1,1]:
   var q=chest+Vector2(48*j,0)
   l.draw_circle(q,29,Y)
   l.draw_circle(q,24,DARK)
   l.draw_circle(q,14+3*sin(t*6),Y)
 if u.mute and not accessory(l,"socket_mouth",mouth,Vector2(80,45)):
  l.draw_line(mouth-Vector2(15,0),mouth+Vector2(50,-15),DARK,13,true)
  l.draw_circle(mouth,18,Color("c971ff"))
  l.draw_circle(mouth,12,Color("531d50"))
