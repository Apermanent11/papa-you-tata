extends SceneTree

# godot --headless --path OverloadGodot --script res://tests/smoke.gd
const Model=preload("res://scripts/rules.gd")
const LEVEL="res://levels/01.json"
var fails=0
var game=Model.new()
var scene

func _initialize():
 call_deferred("run")

func check(ok,title):
 if not ok:
  fails+=1
  push_error(title)
 else:print("PASS ",title)

func advance():
 game.end_hand()
 for u in game.foes:
  for step in range(3):game.resolve(u,step)
 game.new_turn()

func click(p,down=true):
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.position=p
 e.pressed=down
 scene._input(e)

func run():
 seed(401)
 game.start(LEVEL)
 var u=game.foes[0]
 check(game.hand.size()==5 and game.deck.size()==13 and u.power==12,"opening")
 game.play(0,u)
 game.play(0,u)
 advance()
 check(u.load==6 and u.bind==1 and u.shield==6 and game.player.load==0,"resonance and restraint")
 game.hand[0].id=6
 game.play(0,u)
 check(game.hand.size()==6 and u.load==21,"combo draw")
 advance()
 check(game.energy==3 and not game.player.bind,"mute")
 game.start(LEVEL)
 u=game.foes[0]
 game.play(2,u)
 game.play(2,u)
 advance()
 check(u.load==12 and game.player.armor[4]==0 and game.player.load==12,"reflection, sensitivity, gear")
 advance()
 check(game.energy==2 and game.player.bind,"counter")
 for i in range(20):
  if game.phase!="player":break
  advance()
  check(game.hand.size()+game.deck.size()+game.discard.size()==18,"deck conserved")
 check(game.phase=="lost","defeat")
 game.start(LEVEL)
 u=game.foes[0]
 game.hand[0].id=7
 check(game.play(0,u)!="" and game.energy==3,"finisher blocked")
 game.hand[0].id=4
 game.play(0,u)
 game.play(3,u)
 check(u.armor[3]==35 and u.armor[4]==0 and u.gel==1,"gel and strip")
 game.hand[0].id=6
 game.play(0,u)
 check(u.shield==0 and u.load==0,"weakness and shield")
 advance()
 game.hand[0].id=7
 game.play(0,u)
 check(game.phase=="won" and game.gold==400,"victory")
 game.start(LEVEL,3)
 game.foes[0].load=97
 game.foes[0].probe=1
 game.foes[2].load=99
 game.foes[2].pulse=1
 advance()
 check(game.phase=="player" and game.player.load==0 and game.foes[0].dead and game.foes[2].dead and not game.foes[1].dead,"three separate targets")
 scene=load("res://scenes/Battle.tscn").instantiate()
 root.add_child(scene)
 await create_timer(0.5).timeout
 scene.rate=3
 var p=scene.cards[1].position+Vector2(94,141)
 scene.motion(p)
 click(p)
 scene.motion(Vector2(1460,420))
 check(scene.dragging and scene.target==0,"drag aim")
 click(Vector2(1460,420),false)
 await create_timer(0.35).timeout
 check(scene.game.energy==1 and scene.game.foes[0].bind==2,"drag drop")
 scene.choose(0)
 click(Vector2(1460,412))
 await create_timer(0.32).timeout
 scene.game.deck[-1]=7
 await scene.end_turn()
 check(scene.game.foes[0].load==6 and scene.game.turn==2,"scene enemy turn")
 await scene.use_card(0,0)
 check(scene.overlay.modal=="result" and scene.game.phase=="won","scene result")
 scene.action("logs")
 scene.close_panel()
 scene.action("restart")
 check(scene.game.phase=="player" and not scene.overlay.modal and scene.game.gold==320,"restart")
 scene.action("settings")
 scene.action("mode2")
 scene.action("restart")
 check(scene.game.foes.size()==2 and scene.game.foes[0].power==9,"duo")
 scene.action("unit1")
 scene.action("pin")
 check(scene.hud.tracked==1,"target tracking")
 await create_timer(0.25).timeout
 print("FAILURES: ",fails)
 quit(fails)
