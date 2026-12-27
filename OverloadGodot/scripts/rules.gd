extends RefCounted

# 无渲染依赖的回合模型。每个敌人的行动拆成步骤，允许播放动画或用测试直接推进。
signal effect(unit: Dictionary, message: String, color: Color, strength: int)
const SLOTS = ["HEAD","TOP","UNDER","BOTTOM","LEGS","ACC"]
const PARTS = ["耳机","外套","内甲","短裙","腿甲","腰带"]
const CARDS = [
 ["微型共振探针",1,"干扰","wave","63dafa","每回合负荷 +6","命中率 −25%","行动前每层增加 6 负荷，命中率降低 25%，最多叠加 3 层。"],
 ["高分子约束力场",2,"控制","chain","c196ff","防御 −50%","约束并封锁攻击","目标跪地，防御减半，封锁下一次攻击。约束持续至下回合结束。"],
 ["生物电脉冲贴片",1,"反噬","bolt","ffd455","攻击时反噬","50% 攻击负荷","目标发动攻击时，每层反噬其攻击值的 50%，最多叠加 3 层。"],
 ["神经敏化催化剂",1,"增幅","heart","ff94bf","高感度 ×2","所受负荷翻倍","负荷翻倍，持续两个敌方回合。再次使用刷新持续时间。"],
 ["高活性生物凝胶",1,"腐蚀","gel","58e9af","短裙与腿甲","耐久各 −30","同时腐蚀两件装备，耐久归零后对应负荷提高 50%。"],
 ["外骨骼剥离冲击",1,"破甲","break","ff9959","击碎耐久最低的","1 件装备","击碎剩余耐久最低的装备。任意一件大破即可使用终结技。"],
 ["近接弱点压制",1,"攻击","target","ff8871","负荷 +8，约束时","+15 并抽 2 张","约束时穿透防御，造成 15 负荷、抽两张牌并阻断本轮反向约束。"],
 ["深度核心超载接入",3,"终结","bolt","ff617b","跪姿或大破时","引爆全部配件","目标跪地或任一装备大破时，引爆全部挂载，令目标过载。"]
]
var level: Dictionary
var player: Dictionary
var foes := []
var turn := 1
var energy := 3
var gold := 0
var phase := "player"
var deck := []
var hand := []
var discard := []
var logs := []
var uid := 0

func start(path: String, count := 0, carry := -1):
 level = JSON.parse_string(FileAccess.get_file_as_string(path))
 gold = int(level.gold) if carry < 0 else carry
 turn = 1
 phase = "player"
 energy = 3
 player = unit(-1)
 foes.clear()
 logs.clear()
 for i in range(count if count > 0 else int(level.target_count)):
  var u = unit(i)
  foes.append(u)
 for u in foes:plan(u)
 deck = level.deck.map(func(v): return int(v))
 deck.shuffle()
 var opening = level.opening.duplicate()
 opening.reverse()
 for v in opening:
  deck.append(int(v))
 discard.clear()
 hand.clear()
 draw_cards(opening.size())
 record("进入 %s · %s  /  1 v %d" % [level.floor, level.title, foes.size()])

func unit(i: int) -> Dictionary:
 var armor = level.player_armor if i < 0 else level.enemy_armor
 return {"i":i,"name":"KANA" if i < 0 else level.enemy_names[i],"load":0,
 "armor":armor.map(func(v):return int(v)),"shield":0 if i < 0 else int(level.defense),
 "probe":0,"pulse":0,"gel":0,"bind":0,"seal":0,"mute":0,"sens":0,"dead":false,"power":0,"slot":0}

func plan(u):
 var t = turn-1+u.i
 u.power = ceili(level.enemy_actions[t%level.enemy_actions.size()] * [1.0,0.72,0.55][foes.size()-1])
 u.slot = int(level.target_slots[t%level.target_slots.size()])


func record(msg):
 logs.append("T%02d   %s" % [turn,msg])

func draw_cards(n):
 var total = 0
 for k in range(n):
  if hand.size() >= 8: break
  if deck.is_empty():
   if discard.is_empty(): break
   deck = discard.duplicate()
   deck.shuffle()
   discard.clear()
   record("弃牌重新洗入抽牌堆")
  uid += 1
  hand.append({"id":deck.pop_back(),"uid":uid})
  total += 1
 return total

static func pose(u):
 if u.dead: return "D"
 if u.bind: return "C"
 if u.load >= 90: return "D"
 if u.load >= 40 or u.sens or 0 in u.armor: return "B"
 return "A"

static func states(u):
 var result = []
 for e in [["probe",0,"共振"],["pulse",2,"反噬"],["bind",1,"约束"],["mute",1,"阻断"],["sens",3,"高感"],["gel",4,"凝胶"]]:
  if u[e[0]]: result.append([e[2],u[e[0]],CARDS[e[1]][4],CARDS[e[1]][3]])
 return result

func invalid(i,u):
 if phase != "player" or i < 0 or i >= hand.size() or not u or u.dead: return "目标不可用"
 var id = hand[i].id
 if CARDS[id][1] > energy: return "能量不足"
 if id == 7 and pose(u) != "C" and 0 not in u.armor: return "需要跪姿或至少一件装备大破"
 if id == 5 and u.armor.max() == 0: return "该目标装备已全部大破"
 if (id == 0 and u.probe >= 3) or (id == 2 and u.pulse >= 3): return "已经挂满 3 层"
 return ""

func wear(u,slot,amount):
 var old = u.armor[slot]
 if old <= 0:return
 u.armor[slot] = maxi(0, old-amount)
 record("%s · %s耐久 %d → %d" % [u.name,PARTS[slot],old,u.armor[slot]])
 if not u.armor[slot]:effect.emit(u,SLOTS[slot]+"  //  BROKEN",Color("ff5165"),2)

func hit(u,power,slot,why,pierce=true):
 var mult = (1.5 if not u.armor[slot] else 1.0)*(2 if u.sens else 1)
 var value = ceili(power*mult)
 if not pierce:
  var block = mini(value,u.shield)
  u.shield -= block
  value -= block
 value = mini(value,100-u.load)
 u.load += value
 record("%s · %s  +%d  (%d/100)" % [u.name,why,value,u.load])
 if u.load == 100:
  u.dead = true
  for key in ["bind","seal","mute","pulse","probe","gel","sens"]:u[key]=0
 effect.emit(u,("+%d  %s" % [value,why]) if value else "防御抵消",Color("ff85c8" if mult > 1 else ("ff7062" if u.i<0 else "ffe38a")),3 if u.dead else (2 if mult>1 else 1))
 if player.dead: phase = "lost"
 elif foes.all(func(v):return v.dead):
  phase = "won"
  gold += int(level.reward)*foes.size()
  record("关卡完成 · 金币 +%d" % (int(level.reward)*foes.size()))

func play(i,u):
 var reason = invalid(i,u)
 if reason:return reason
 var id = hand.pop_at(i).id
 var d = CARDS[id]
 energy -= d[1]
 discard.append(id)
 record("使用「%s」 → %s  /  −%d 能量" % [d[0],u.name,d[1]])
 match id:
  0: u.probe += 1
  1:
   u.bind = 2
   u.seal = 1
   u.shield = floori(u.shield*0.5)
  2: u.pulse += 1
  3: u.sens = 2
  4:
   u.gel += 1
   wear(u,3,30)
   wear(u,4,30)
  5:
   var low = u.armor.filter(func(v):return v>0).min()
   wear(u,u.armor.find(low),100)
  6:
   var bound = u.bind>0
   hit(u,15 if bound else 8,4 if u.armor[3] else 3,"压制",bound)
   if bound:
    if not u.dead: u.mute = 1
    record("约束连携 · 抽取 %d 张牌" % draw_cards(2))
  7:
   var stacks = u.probe+u.pulse+u.gel+int(u.bind>0)+u.mute
   record("核心接入 · 引爆 %d 层配件" % stacks)
   hit(u,100+stacks*10,2,"核心超载")
 if id<5: effect.emit(u,["共振 +1","约束 · 防御减半","脉冲 +1","高感度 ×2","腐蚀 −30"][id],Color(d[4]),1)
 return ""

func end_hand():
 if phase != "player":return
 phase = "enemy"
 for c in hand:discard.append(c.id)
 hand.clear()
 energy = 0
 player.bind = 0
 player.mute = 0
 record("敌方回合")

func resolve(u,step):
 if u.dead or phase!="enemy": return
 match step:
  0:
   if u.probe:hit(u,u.probe*6,3,"共振")
  1:
   if u.power and not u.seal and u.pulse: hit(u,ceili(u.power*0.5*u.pulse),2,"脉冲反噬")
  2:
   if (u.power and u.seal) or (not u.power and u.mute):
    if u.power:u.seal = 0
    record(u.name+" 行动被封锁")
    effect.emit(u,"行动封锁",Color("d9aaff"),0)
   elif not u.power:
    player.bind = 1
    player.mute = 1
    wear(player,u.slot,35)
    record("反向约束 · 下回合能量 −1")
    effect.emit(player,"约束  −1 能量",Color("cf94ff"),1)
   elif randf() < u.probe*0.25:
    record(u.name+" 攻击未命中")
    effect.emit(player,"MISS",Color("78eaff"),0)
   else:
    hit(player,u.power,u.slot,"攻击",false)
    wear(player,u.slot,45)
   for key in ["bind","sens","mute"]:u[key]=maxi(0,u[key]-1)

func new_turn():
 if phase != "enemy":return
 turn += 1
 phase = "player"
 energy = 2 if player.bind else 3
 for u in foes:plan(u)
 record("玩家回合 · 抽取 %d 张牌" % draw_cards(5))

