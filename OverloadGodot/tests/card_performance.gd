extends SceneTree
var scene
var paints=0
var hdraw=0
# 固定轨迹，每种状态 140 帧。需图形窗口，使用同一窗口分辨率复测。
func _initialize():
 call_deferred("run")
func inc():
 paints+=1
func inc_hud():
 hdraw+=1
func run():
 scene=load("res://scenes/Battle.tscn").instantiate()
 root.add_child(scene)
 scene.set_process_input(false)
 await create_timer(0.65).timeout
 for card in scene.cards:
  var face=card.get_node_or_null('Face')
  if not face:face=card
  face.draw.connect(inc)
 scene.hud.draw.connect(inc_hud)
 print("vsync=",DisplayServer.window_get_vsync_mode()," refresh=",DisplayServer.screen_get_refresh_rate()," viewport=",root.get_texture().get_size())
 for mode in ["idle","move","hover","drag","cast"]:
  var frames=[]
  var calls=[]
  var hovers=0
  var last=-1
  if mode=="drag":
   var p=Vector2(950,912)
   scene.motion(p)
   scene.held=2
   scene.start_pointer=p
   scene.origin=p
  if mode=="cast":
   scene.cancel()
   scene.use_card(0,0)
  paints=0
  hdraw=0
  var start=Time.get_ticks_usec()
  for i in range(140):
   if mode=="move":scene.motion(Vector2(910+sin(i*0.1)*176,420))
   if mode=="hover":scene.motion(Vector2(960-344*cos(i*0.115),915))
   if mode=="drag":scene.motion(Vector2(1240+266*sin(i*0.11),500+150*cos(i*0.11)))
   if last!=scene.hover:hovers+=1
   last=scene.hover
   await process_frame
   var now=Time.get_ticks_usec()
   frames.append((now-start)*0.001)
   start=now
   calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  frames.sort()
  calls.sort()
  var avg=frames.reduce(func(a,b):return a+b,0.0)/frames.size()
  print("%s  ms mean %.2f  p50 %.2f  p95 %.2f  p99 %.2f  max %.2f   draws %d  card_redraw %d hud_redraw %d hover_changes %d" % [mode,avg,frames[70],frames[133],frames[138],frames[139],calls[70],paints,hdraw,hovers])
 quit()


