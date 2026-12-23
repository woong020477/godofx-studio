extends Control
var scene
var rows=[]
var time=0.
func refresh(s,a,t):
 scene=s
 rows=a
 time=t
 queue_redraw()
func _draw():
 if not scene:return
 for row in rows:
  if not row.on or row.kind not in ["Burst","Ring","Flash"] or row.power<=0:continue
  var c=Color(row.color)
  if row.kind=="Flash":
   draw_rect(Rect2(Vector2.ZERO,size),Color(c,row.power*.45))
   continue
  var p=size*Vector2(row.x,row.y)
  var u=clampf((time-row.keys.power[0][0])/row.life,0.,1.)
  var r=row.radius
  for j in range(1,13):draw_circle(p,r*.55*j/12.,Color(c,.035*row.power))
  if row.kind=="Ring":
   for i in [1,3,8,18]:
    draw_arc(p,r*(.08+.92*u),0,TAU,100,Color(c,row.power/i),i,true)
  else:
   var rng=RandomNumberGenerator.new()
   rng.seed=156
   for j in int(row.count):
    var d=Vector2.from_angle(rng.randf_range(0,TAU))
    var a=p+d*r*sqrt(u)*rng.randf_range(.23,1.)
    var b=a+d*r*(1.-u)*rng.randf_range(.03,.27)
    draw_line(a,b,Color(c,.23*row.power),5,true)
    draw_line(a,b,Color(c.lerp(Color.WHITE,.52),row.power),1.5,true)
