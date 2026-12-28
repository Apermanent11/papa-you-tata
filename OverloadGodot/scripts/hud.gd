extends "res://scripts/paint.gd"

@onready var root = get_parent()
var game
var zones = []
var pointer = Vector2.ZERO
var tracked = -1
var modal = ""
var inspect_id = -1
var mode = 1
var page = 0
var message = ""
var timer = 0.0
var flash = 0.0
var fx = []
var cutin_timer = 0.0
var cutin_duration = 0.42
var cutin_kind = ""
var cutin_card_id = -1
var cutin_target = ""
static var cg_cache = {}
static var cutin_cache = {}

func _ready():
 game = root.game

func zone(id,x,y,w,h):
 var rect=Rect2(x,y,w,h)
 zones.append([rect,id])
 return rect.has_point(pointer)

# 同一交互区域内移动无需重绘整层。
func point_to(p):
 if at(pointer)!=at(p):queue_redraw()
 pointer=p

func at(p):
 for i in range(zones.size()-1,-1,-1):
  if zones[i][0].has_point(p):return zones[i][1]
 return ""

func _draw():
 if not game or game.player.is_empty():return
 zones.clear()
 match str(name):
  "HUD":
   header()
   for obj in root.actors:
    status(obj)
   bottom()
  "CutinPlayer":
   draw_cutin()
  "Effects":effects()
  "Overlay":
   if modal:panel()

func trigger_cutin(kind: String, card_id: int, target_name: String) -> void:
 cutin_kind = kind
 cutin_card_id = card_id
 cutin_target = target_name
 cutin_timer = cutin_duration
 queue_redraw()

func draw_cutin() -> void:
 if cutin_timer <= 0.0 or cutin_kind.is_empty():
  return
 var p = 1.0 - (cutin_timer / cutin_duration)
 var slide = sin(minf(1.0, p * 1.15) * PI)
 var alpha = clampf(slide * 1.4, 0.0, 1.0)
 # 精简上移斜切横幅，避免遮挡下方 InteractDuo 双人同框主体
 var y = 148.0
 var h = 152.0
 var slant = 72.0
 var col = Color("ff4d88") if cutin_kind in ["penetration", "creampie"] else Color("ff85b3")
 var poly = PackedVector2Array([
  Vector2(0, y + 14), Vector2(1920, y - 14),
  Vector2(1920, y + h - 14), Vector2(0, y + h + 14)
 ])
 draw_colored_polygon(poly, Color(0.04, 0.06, 0.12, 0.84 * alpha))
 var path = "res://art/cutin/%s.png" % cutin_kind
 if not cutin_cache.has(cutin_kind):
  cutin_cache[cutin_kind] = load(path) if ResourceLoader.exists(path) else null
 if cutin_cache[cutin_kind] != null:
  draw_texture_rect(cutin_cache[cutin_kind], Rect2(640 - (1.0 - slide) * 120, y - 4, 640, h + 8), false, Color(1, 1, 1, alpha))
 else:
  var bx = 700.0 + (1.0 - slide) * 140.0
  var slice = PackedVector2Array([
   Vector2(bx + slant, y + 4), Vector2(bx + 540 + slant, y + 4),
   Vector2(bx + 540 - slant, y + h - 4), Vector2(bx - slant, y + h - 4)
  ])
  draw_colored_polygon(slice, Color(col.r, col.g, col.b, 0.28 * alpha))
  slice.append(slice[0])
  draw_polyline(slice, Color(col.r, col.g, col.b, 0.95 * alpha), 3.5, true)
 var title = Game.CARDS[cutin_card_id][0] if cutin_card_id >= 0 and cutin_card_id < Game.CARDS.size() else cutin_kind.to_upper()
 center(title + "  //  " + cutin_target, 960, y + h * 0.5, 34, Color(1, 1, 1, alpha), true)
 line(0, y + 14, 1920, y - 14, Color(col, alpha), 3.5)
 line(0, y + h + 14, 1920, y + h - 14, Color(col, alpha), 3.5)

func header():
 box(0,0,1920,77,DARK)
 line(0,77,1920,77,Color("495568"))
 line(0,77,196,77,Y,4)
 icon("logo",56,38,50,Y)
 txt("KANA",97,27,30,WHITE,0,true,900)
 txt("//  AGENT-07",98,55,14,DIM)
 for x in [210,324,1590,1743,1834]:line(x,21,x,56,Color("465160"),1)
 icon("coin",237,38,25,Y)
 txt(game.gold,259,38,22)
 icon("floor",352,38,27,DIM)
 txt(game.level.floor,374,38,23)
 if tracked>=0 and game.foes[tracked].dead:tracked=-1
 var u=game.player if tracked<0 else game.foes[tracked]
 for i in range(6):
  var x=477+173*i
  var v=u.armor[i]
  var c=health(v)
  var over=zone("equipment",x,10,165,56)
  plate(x,10,165,56,Color("1c2837" if v else "431724"),9,c if over else Color("394556"))
  icon(Game.SLOTS[i],x+23,38,30,c if v<=50 else WHITE)
  txt(Game.SLOTS[i],x+45,29,14)
  txt((str(v)+"%") if v else "BROKEN",x+157,29,16 if v else 12,c,1)
  box(x+45,49,111,5,Color("424b5a"))
  if v:box(x+45,49,111*v/100.0,5,c)
  else:draw_dashed_line(Vector2(x+45,51),Vector2(x+156,51),R,3,6)
 if tracked>=0:
  plate(476,78,236,36,Color("71162b"))
  center(u.name+"  /  返回加奈 ×",594,96,17)
  zone("unpin",476,78,236,36)
 var col=Y if zone("logs",1594,5,144,65) else WHITE
 icon("log",1619,38,24,col)
 txt("回合日志",1640,38,18,col)
 col=Y if zone("speed",1744,5,89,65) else WHITE
 icon("speed",1769,38,23,col)
 txt(str(root.rate)+"×",1788,38,21,col)
 icon("gear",1869,38,29,Y if zone("settings",1835,5,80,65) else WHITE)
 draw_colored_polygon(PackedVector2Array([Vector2(744,78),Vector2(1176,78),Vector2(1082,158),Vector2(838,158)]),Color("09111ef7"))
 for i in range(3):
  for z in [800,1080]:
   line(z+i*14,120,z+11+i*14,102,Y,8)
 txt("TURN",940,111,38,WHITE,0.5,true,900)
 center("%02d"%game.turn,1029,110,46,Y,true)
 var player=game.phase=="player"
 plate(874,142,172,31,Y if player else R,10)
 center("玩 家 回 合" if player else ("敌 方 回 合" if game.phase=="enemy" else "战 斗 结 束"),960,157,18,DARK)
 if game.player.get("pinned", 0) > 0:
  plate(730, 180, 460, 42, Color("5a0e22f2"), 10, Color("ff4268"), 2)
  center("PINNED: %d TURNS REMAINING  ·  挣脱 %d%%" % [game.player.pinned, game.player.struggle], 960, 201, 19, WHITE, true)

func status(obj):
 var u=obj.u
 var foe=u.i>=0
 var multi=foe and game.foes.size()>1
 var c=R if foe else B
 var w=286 if multi else 416
 var anchor=obj.base_pos
 var x=anchor.x-143 if multi else (1450 if foe else 54)
 var y=601 if multi else 717
 var tag="unit"+str(u.i)
 if foe and not u.dead:
  var locked=u.seal if u.power else u.mute
  var px=anchor.x+(63 if multi else 102)
  var py=anchor.y-obj.height*obj.scale.x+(32 if multi else 62)
  var cc=R if u.power and not locked else Color("cb95ff")
  var ww=89 if multi else 117
  var hh=46 if multi else 57
  plate(px,py,ww,hh,Color("341323"),10,cc,2)
  icon("attack" if u.power and not locked else "chain",px+ww*0.24,py+hh/2.0,hh*0.57,cc)
  center("封锁" if locked else (str(u.power) if u.power else "约束"),px+ww*0.68,py+hh/2.0,30 if u.power and not locked else (17 if multi else 21))
  zone(tag,px,py,ww,hh)
  draw_colored_polygon(PackedVector2Array([Vector2(px+17,py+hh),Vector2(px+33,py+hh),Vector2(px+25,py+hh+10)]),cc)
 var over=zone(tag,x,y,w,108)
 plate(x,y+5,80,27,c,5)
 center("OFFLINE" if u.dead else ("UNIT" if multi else ("BOSS" if foe else "PLAYER")),x+40,y+18,15,DARK,true)
 txt(u.name,x+91,y+17,23 if multi else 31,WHITE,0,true,900)
 txt(u.load,x+w-72,y+16,30 if multi else 35,WHITE,1,true)
 txt("/ 100",x+w-7,y+20,19,DIM,1,true)
 plate(x,y+39,w,65,Color("261220f7" if foe else "0b1a2af7"),11,c if over else Color("3d4a5b"))
 icon("wave",x+26,y+60,23,c)
 txt("神经负荷",x+44,y+59,17,c)
 if not multi:
  txt("NEURAL LOAD",x+137,y+61,14,DIM)
  icon("wave",x+274,y+60,24,c)
 icon("shield",x+w-47,y+59,22)
 txt(u.shield,x+w-11,y+59,19,WHITE,1)
 var ww=w-30
 box(x+15,y+79,ww,15,Color("394250"))
 box(x+15,y+79,maxf(5,ww*u.load/100.0),15,c)
 for i in range(1,10):line(x+15+ww*i/10.0,y+79,x+10+ww*i/10.0,y+94,DARK,3)
 line(x,y+104,x+w-11,y+104,c)
 var states=Game.states(u)
 var span=46 if multi else (69 if states.size()>4 else 88)
 for i in range(states.size()):
  var st=states[i]
  var sx=x+w-span*(i+1) if foe else x+span*i
  plate(sx,y-39,span-5,30,DARK,4,Color(st[2]))
  icon(st[3],sx+14,y-24,17,Color(st[2]))
  txt(("" if multi else st[0])+str(st[1]),sx+25,y-24,15,Color(st[2]))

func bottom():
 var over=zone("end",1440,900,276,97)
 var active=game.phase=="player"
 var col=(Color("ffea61") if over else Y) if active else DIM
 var dy=-5 if over else 0
 plate(1440,905+dy,270,89,col,21)
 center("结束回合" if active else "结算中",1541,937+dy,30,DARK,true)
 center("E N D   T U R N",1541,971+dy,15,DARK)
 icon("arrow",1652,947+dy,52,DARK)
 for i in range(2):
  var x=[110,1810][i]
  var top=930-(8 if zone(["deck","discard"][i],x-65,865,130,176) else 0)
  var ink=[Y,DIM][i]
  draw_set_transform(Vector2(x,top),deg_to_rad(-11 if not i else 11))
  for j in [8,4,0]:plate(j-37,j-49,74,98,Color("111b2a"),6,ink if j==0 else DIM,2)
  plate(-31,-42,62,84,DARK,4,ink)
  icon("logo" if not i else "discard",0,0,43,ink)
  draw_set_transform(Vector2.ZERO)
  draw_circle(Vector2(x+39,top+40),23,WHITE)
  draw_circle(Vector2(x+39,top+40),21,DARK)
  center([game.deck.size(),game.discard.size()][i],x+39,top+40,22)
  center(["抽牌堆","弃牌堆"][i],x,1016,18,DIM)
 var p=Vector2(281,943)
 glow(p,68,Color("0abbff44"))
 for r in [51,47,41]:
  var v=PackedVector2Array()
  for j in range(6):v.append(p+Vector2.UP.rotated(PI/3*j)*r)
  draw_colored_polygon(v,B if r==51 else (DARK if r==47 else Color("0a9aea")))
 icon("bolt",281,943,55)
 txt(game.energy,342,921,54,WHITE,0,true)
 txt("/ " + str(game.max_energy),393,927,28,B,0,true)
 for j in range(game.max_energy):
  var x=340+j*46
  plate(x,962,40,19,B if j<game.energy else DARK,5,Color("7ce6ff"))
  if j<game.energy:line(x+5,965,x+39,965,WHITE,2)

func effects():
 if root.dragging:
  var a=root.origin
  var b=root.cursor
  var cp=Vector2(lerpf(a.x,b.x,0.36),minf(a.y,b.y)-148)
  var c=B if root.target<0 else (Y if not game.invalid(root.selected,game.foes[root.target]) else R)
  var curve=PackedVector2Array()
  var dashes=PackedVector2Array()
  for j in range(41):
   var f=j/40.0
   var p=a.lerp(cp,f).lerp(cp.lerp(b,f),f)
   curve.append(p)
   if j<40:dashes.append(p)
  draw_polyline(curve,DARK,9,true)
  draw_multiline(dashes,c,5,true)
  var ang=(b-cp).angle()
  draw_set_transform(b,ang)
  draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(-39,-18),Vector2(-28,0),Vector2(-39,18)]),c)
  draw_set_transform(Vector2.ZERO)
 for f in fx:
  var a=f.age
  var col=Color(f.c,clampf(2.5-2.5*a,0,1))
  if a<0.48 and not root.reduced:
   for i in range(14):
    var v=Vector2.RIGHT.rotated(TAU*i/14)
    draw_line(f.p+v*(30+a*320),f.p+v*(55+a*330),Color(col,1-2*a),4,true)
  var p=f.p+Vector2(f.side, -a*137-f.offset)
  var size_px=int((38 if f.s>1 else 30)*(1+0.35*sin(minf(1.0,a*3)*PI)))
  center(f.text,p.x+2,p.y+3,size_px,Color(0,0,0,col.a),true)
  center(f.text,p.x,p.y,size_px,col,true)
 if timer>0:
  var w=maxf(292,message.length()*21+44)
  plate(960-w/2.0,292,w,53,Color("09111cf7"),9,Y)
  center(message,960,318,20)
 if flash>0:box(0,0,1920,1080,Color(1,1,1,flash))

func action(id,label,x,y,w,primary=false):
 var over=zone(id,x,y,w,51)
 var c=Color("ffe372") if over else (Y if primary else Color("25354c"))
 plate(x,y,w,51,c,9,Color("45516a"))
 center(label,x+w/2.0,y+25,20,DARK if primary or over else WHITE)

func panel():
 box(0,0,1920,1080,Color("030712bd"))
 plate(585,186,750,708,Color("101925fc"),20,Color("4d6578"),2)
 line(605,186,1335,186,Y,5)
 var title={"settings":"战斗设置","logs":"回合日志","deck":"抽牌堆","discard":"弃牌堆","inspect":"装备与挂载","guide":"战斗指南","result":"关卡结算"}[modal]
 txt(title,631,242,31)
 txt("OVERLOAD  //  PROTOCOL",825,245,18,Y)
 line(625,288,1295,288,Color("364659"))
 if modal!="result":action("close","×",1228,214,60)
 match modal:
  "settings":
   txt("战斗音效",640,338,22)
   action("sound","开启" if root.sound else "关闭",1090,313,184,root.sound)
   txt("减少动效与闪光",640,408,22)
   action("motion","开启" if root.reduced else "关闭",1090,383,184,root.reduced)
   txt("全裸模式（纯视觉）",640,478,22)
   action("nude","开启" if root.nude_mode else "关闭",1090,453,184,root.nude_mode)
   txt("重开阵容",640,548,22)
   for i in range(3):action("mode"+str(i+1),"1 v "+str(i+1),900+130*i,523,116,mode==i+1)
   txt("第 %02d 关    /    %s    /    %s" % [game.level.stage,game.level.title,game.level.floor],640,636,23,B)
   txt("F11 切换全屏     H 战斗指南     Esc 返回",640,696,19,DIM)
   action("guide","战斗指南",638,775,290)
   action("restart","重新开始",967,775,303,true)
  "inspect":
   var u=game.player if inspect_id<0 else game.foes[inspect_id]
   txt(u.name+"   /   "+Game.pose(u),635,337,28,B)
   txt("负荷 %d / 100    防御 %d"%[u.load,u.shield],1020,337,21)
   for i in range(6):
    var x=635+(i%3)*221
    var y=380+floori(i/3.0)*92
    var v=u.armor[i]
    plate(x,y,201,74,Color("1d2a3b"))
    icon(Game.SLOTS[i],x+28,y+30,27)
    txt(Game.PARTS[i],x+50,y+29,18)
    txt((str(v)+"%") if v else "BROKEN",x+188,y+29,16,health(v),1)
    box(x+14,y+54,170,6,DARK)
    box(x+14,y+54,170*v/100.0,6,health(v))
   txt("装备归零后，对应部位负荷 ×1.5。",636,589,20,DIM)
   var details=[]
   for entry in Game.states(u):details.append(entry[0]+" ×"+str(entry[1]))
   txt("  ·  ".join(details) if details else "暂无挂载",636,655,19,Y)
   if u.i>=0:
    var desc="攻击 %d · 命中率 %d%% · %s耐久 −45%%"%[u.power,100-25*u.probe,Game.PARTS[u.slot]] if u.power else "反向约束 · 下回合能量 −1"
    if (u.power and u.seal) or (not u.power and u.mute):desc="行动被封锁"
    txt("意图  /  "+desc,636,719,20,R)
    action("pin","恢复加奈装备栏" if root.hud.tracked==inspect_id else "在顶部跟踪装备",637,784,644,true)
  "guide":
   var lines=["让全部敌人的负荷达到 100 即可获胜。自身过载则战败。",
    "拖拽卡牌瞄准，也可先点牌再点敌人。数字键选择手牌，",
    "Enter 确认首个目标，右键或 Esc 取消，空格结束回合。",
    "每回合重抽 5 张，上限 8 张。抽空后弃牌会自动洗回。",
    "结算顺序为共振、攻击封锁、脉冲反噬、命中判定。",
    "约束使敌人跪地，剥离可打碎一件装备。满足任一条件，",
    "再消耗 3 能量即可发动核心终结技。",
    "点击角色查看耐久与挂载。点击牌堆查看剩余卡牌。",
    "L 打开日志，F11 全屏。可在设置中选择 1 至 3 个对手。"]
   for i in range(lines.size()):txt(lines[i],630,340+48*i,21,B if i in [0,5] else WHITE)
   action("close","返回战斗",638,794,644,true)
  "logs":
   var pages=maxi(1,ceili(game.logs.size()/10.0))
   for i in range(10):
    var j=game.logs.size()-1-i-page*10
    if j>=0:txt(game.logs[j],632,333+i*44,20,B if i==0 else WHITE)
   center("%d / %d"%[page+1,pages],960,813,21)
   if page:action("prev","较新",640,787,170)
   if page<pages-1:action("next","较早",1100,787,170)
  "deck","discard":
   var pile=game.deck if modal=="deck" else game.discard
   if not pile:center("暂无卡牌",960,533,24,DIM)
   var y=322
   var shown=0
   for i in range(Game.MAIN_CARD_COUNT):
    var n=pile.count(i)
    if n:
     var d=Game.CARDS[i]
     var col_x = 620 if shown < 9 else 980
     var row_y = y + (shown % 9) * 50
     icon(d[3],col_x+18,row_y,22,Color(d[4]))
     txt(d[0],col_x+40,row_y,17,Color(d[4]))
     txt(str(n)+" 张",col_x+275,row_y,17,WHITE)
     shown += 1
  "result":
   var win=game.phase=="won"
   var cg_key = "victory_climax" if win else "kana_defeat"
   var cg_path = "res://art/cg/%s.png" % cg_key
   if not cg_cache.has(cg_key):
    cg_cache[cg_key] = load(cg_path) if ResourceLoader.exists(cg_path) else null
   if cg_cache[cg_key] != null:
    draw_texture_rect(cg_cache[cg_key], Rect2(605, 298, 710, 410), false, Color(1, 1, 1, 0.92))
    plate(605, 298, 710, 410, Color(0.03, 0.05, 0.10, 0.35), 10, Y if win else R, 2)
   center("CLIMAX OVERLOAD" if win else "SYSTEM COLLAPSE",960,365,48,Y if win else R,true)
   center("绝顶过载  //  全员击溃" if win else "意识沦陷  //  加奈败北",960,445,32,WHITE,true)
   center("第 %02d 关   ·   %s   ·   回合 %02d"%[game.level.stage,game.level.title,game.turn],960,555,23,WHITE)
   center("金币 +%d"%(game.level.reward*game.foes.size() if win else 0),960,620,23,Y)
   action("logs","回合日志",635,770,285)
   if win and game.level.next:action("advance","进入下一关",950,770,327,true)
   else:action("restart","再战一次",950,770,327,true)
