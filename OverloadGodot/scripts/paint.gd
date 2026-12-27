extends Control

const Game = preload("res://scripts/rules.gd")
const Y = Color("f5d000")
const B = Color("53d5ff")
const R = Color("ff5066")
const DARK = Color("0d1017")
const DIM = Color("acbdd1")
const WHITE = Color("fafcff")
static var fonts = {}
static var icons = {}

func font(italic=false,weight=700):
 var key = weight+int(italic)
 if not fonts.has(key):
  var f = SystemFont.new()
  f.font_names = PackedStringArray(["Arial","Microsoft YaHei","PingFang SC","Noto Sans CJK SC","WenQuanYi Zen Hei"])
  f.font_weight = weight
  f.font_italic = italic
  f.allow_system_fallback = true
  fonts[key] = f
 return fonts[key]

func txt(s,x,y,size,color=WHITE,align=0,ital=false,weight=700):
 var f = font(ital,weight)
 var a = str(s)
 var w = f.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var pos = Vector2(x-w*align,y+size*0.35)
 draw_string(f,pos,a,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func center(s,x,y,size,color=WHITE,ital=false):
 txt(s,x,y,size,color,0.5,ital)

func icon(key,x,y,size,col=WHITE):
 key = key.to_lower()
 if not icons.has(key):icons[key]=load("res://art/icons/"+key+".svg")
 draw_texture_rect(icons[key],Rect2(x-size/2.0,y-size/2.0,size,size),false,col)

func box(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func line(x1,y1,x2,y2,c,width=2):
 draw_line(Vector2(x1,y1),Vector2(x2,y2),c,width,true)

func plate(x,y,w,h,c,cut=10,edge=Color.TRANSPARENT,stroke=1):
 var v = PackedVector2Array([Vector2(x,y+cut),Vector2(x+cut,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h)])
 draw_colored_polygon(v,c)
 if edge.a:
  v.append(v[0])
  draw_polyline(v,edge,stroke,true)

func glow(p,r,col):
 for n in range(6,0,-1):
  draw_circle(p,r*n/6.0,Color(col,col.a/5.0),true,-1,true)

func health(v):
 return B if v>50 else (Y if v else R)

func wrapped(s,x,y,sz,chars,col=WHITE):
 for i in range(0,s.length(),chars):
  txt(s.substr(i,chars),x,y+floori(i/float(chars))*(sz+6),sz,col)
