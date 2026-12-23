extends SceneTree
const Tracking=preload("res://tracking.gd")
func square(x,size,c):
 var knots=[]
 for p in [Vector2(x,40),Vector2(x+size,40),Vector2(x+size,40+size),Vector2(x,40+size)]:
  knots.append([p.x,p.y,p.x,p.y,p.x,p.y])
 return {"area":size*size,"color":c,"knots":knots}
func _initialize():
 var a=square(20,24,"ff5533")
 var b=square(120,16,"3355ff")
 var seq=[{"shapes":[a,b],"edited":false},{"shapes":[square(115,22,"3355ff"),square(25,18,"ff5533")],"edited":false},{"shapes":[],"edited":false},{"shapes":[square(35,20,"ff5533")],"edited":true}]
 Tracking.follow(seq)
 assert(seq[1].shapes[0].color==a.color and seq[1].shapes[0].lane==a.lane)
 assert(seq[3].shapes[0].track==a.track)
 assert(Tracking.between(a,b,.5)==a)
 assert(a.knots.size()==24)
 assert(Tracking.between(a,seq[1].shapes[0],.5).knots!=a.knots)
 print("PASS: area swap, gap recovery, ID gate, interpolation")
 quit()
