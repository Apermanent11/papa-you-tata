extends "res://scripts/paint.gd"

const SHEET = preload("res://art/cards.webp")
static var dots: ImageTexture
@onready var card = get_parent()

func _ready():
 # 所有卡牌共用一张带透明度的网点纹理，绘制时再染色。
 if dots==null:
  var image=Image.create(336,252,false,Image.FORMAT_RGBA8)
  image.fill(Color(1,1,1,0))
  for i in range(28):
   for j in range(21):
    image.fill_rect(Rect2i(12*i+4,12*j+4,4,4),Color.WHITE)
  dots=ImageTexture.create_from_image(image)

func _draw():
 var id=card.id
 var hot=card.hot
 var poor=card.poor
 var flying=card.flying
 var hover_time=card.hover_time
 var d = Game.CARDS[id]
 var a = Color(d[4])
 var ink = Color("11151b")
 var paper = Color("faf7f0")
 var mid = 94 if hot else 87
 if hot and not flying:plate(-5,-5,198,292,Y,15)
 plate(3,6,188,282,Color("03061188"),13)
 plate(0,0,188,282,ink,10,Color("efe7d8"),2)
 plate(5,5,178,272,paper,7)
 plate(9,9,170,264,paper,5,ink,1.5)
 center(d[0],94,30,16 if id==7 else 18,ink)
 draw_texture_rect(dots,Rect2(10,49,168,126),false,Color(a,0.7))
 line(9,47,179,47,ink)
 line(9,182,179,182,ink)
 var cell = SHEET.get_size()/Vector2(4,2)
 var rect=Rect2(Vector2(id%4,floori(id/4.0))*cell,cell)
 draw_texture_rect_region(SHEET,Rect2(mid-64,51,128,128),rect)
 plate(mid-42,172,84,28,a,5,ink,3)
 icon(d[3],mid-25,186,18,ink)
 center(d[2],mid+10,186,16,ink)
 center(d[5],mid,221,17,ink)
 center(d[6],mid,247,17,Color("a92929") if id in [0,3,4,7] else ink)
 if poor:plate(0,0,188,282,Color("10151e60"))
 var hex = PackedVector2Array()
 for j in range(6):hex.append(Vector2(14,8)+Vector2.UP.rotated(j*PI/3)*25)
 draw_colored_polygon(hex,R if poor else Y)
 hex.append(hex[0])
 draw_polyline(hex,ink,4,true)
 center(d[1],14,8,29,ink,true)
 if hot and hover_time>=0.35 and not flying:
  plate(-38,-119,264,92,Color("09101eef"),9,a,1.6)
  var rows=ceili(d[7].length()/15.0)
  wrapped(d[7],-25,-98,15,ceili(float(d[7].length())/rows))
