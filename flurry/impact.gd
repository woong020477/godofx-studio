extends Node2D
var f=0
var aim=Vector2.ZERO
var hilt=Vector2.ZERO
var glow=GradientTexture2D.new()
var rng=RandomNumberGenerator.new()
func _ready():
 material=CanvasItemMaterial.new()
 material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
 glow.width=256
 glow.height=256
 glow.fill=GradientTexture2D.FILL_RADIAL
 glow.fill_from=Vector2(.5,.5)
 glow.fill_to=Vector2(1.,.5)
 glow.gradient=Gradient.new()
 glow.gradient.offsets=PackedFloat32Array([0.,.1,.25,.55,1.])
 glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.86),Color(1,1,1,.4),Color(1,1,1,.09),Color.TRANSPARENT])
var active=[]
func advance(stage,t,pose,hands):
 active=hands
 scale=Vector2(stage.size)/Vector2(960,540)
 f=floori(t)
 aim=stage.cam.unproject_position(stage.setpiece.target.to_global(Vector3(0,.49,.129)))/scale
 hilt=stage.cam.unproject_position(stage.actor.to_global(stage.joint(pose,1)))/scale
 queue_redraw()
func halo(p,extent,c):
 draw_texture_rect(glow,Rect2(p-extent,extent*2),false,c)
func spark(a,b,w,c):
 var d=(b-a).normalized().orthogonal()*w
 var p=a.lerp(b,.22)
 if d.length()<.01:return
 draw_colored_polygon([a,p+d,b,p-d],c)
func _draw():
 if f<44 or f>67:return
 rng.seed=226
 if f>=49 and f<=62:
  for i in 31:
   var t=(f-49.)/14.
   var a=Vector2(rng.randf_range(32,731)+184*t,rng.randf_range(38,226)-86*t)
   var d=Vector2(rng.randf_range(6,43),rng.randf_range(-11,2))
   var m=pow(maxf(0.,sin(t*8.+i*3.4)),6.)
   spark(a,a+d,2.,Color(1.,.78,.28,m))
   halo(a,Vector2(33,14),Color(.9,.44,.12,m*.41))
 if f<=49:
  var u=(50-f)/6.
  var points=[Vector2(-42,394),Vector2(101,376),Vector2(148,413),Vector2(219,396),Vector2(246,360),Vector2(352,334)]
  for k in range(1,points.size()):
   var start=points[k-1]+Vector2(0,14.*sin(.84*f+k))
   var end=points[k]+Vector2(0,14.*sin(.84*f+k+1.))
   var w=pow(1.-k/6.,1.6)*u
   draw_line(start,end,Color(1.,.09,.17,u*.43),46*w,true)
   draw_line(start,end,Color(1.,.61,.26,u),22*w,true)
   spark(start,end,22*w,Color(1.,.92,.54,u))
   spark(start-Vector2(124,10),end,4*w,Color(1.,.57,.33,u))
  var p=hilt.lerp(Vector2(350,366),.64)
  halo(Vector2(20,470),Vector2(500,390),Color(1,.22,.32,u))
  halo(Vector2(60,396),Vector2(443,197),Color(1.,.14,.34,u*.82))
  for j in 8:
   var d=Vector2(-rng.randf_range(250,720),rng.randf_range(12,215))
   var a=p+Vector2(rng.randf_range(-126,105),rng.randf_range(-24,46)+30)
   spark(a,a+d,u*rng.randf_range(1.,10.),Color(1,.45,.29,u))
  halo(p,Vector2(155,105),Color(1,.43,.15,u*.66))
 for i in 3:
  var age=f-[50,57,62][i]
  if age<0 or age>9 or not active[i%2]:continue
  rng.seed=120+i
  var u=age/9.
  var v=[1.,.91,.81,.58,.34,.12,.025,.0,.0,0.][age]
  var dir=Vector2.from_angle([.43,-.49,.015][i])
  var p=aim
  halo(p,Vector2(138,97),Color(1.,.52,.22,v))
  halo(p,Vector2(444,355),Color(.94,.21,.36,v*.37))
  for signum in [-1,1]:
   var dist=([.52,1.3,.47][i] if signum==-1 else 1.)*(260+age*46)
   for j in 6:
    var d=dir.rotated(rng.randf_range(-.14,.14) if j else 0.)*dist*signum
    var a=p+d*u*.65
    var b=p+d*(1. if j==0 else rng.randf_range(.26,.9))
    var w=4.6 if j==0 else 1.25
    spark(a,b,w*4,Color(.87,.11,.56,v*.39))
    spark(a,b,w,Color(1,.77,.51,v))
  for j in 30:
   var d=Vector2.from_angle(rng.randf_range(-PI,PI))*rng.randf_range(48.,396.)
   var a=p+d*sqrt(u)+Vector2(0,81*u*u)
   var b=a+d*(1.-u)*rng.randf_range(.025,.21)
   var w=rng.randf_range(.8,3.2)
   spark(a,b,w*2.,Color(.96,.24,.23,(1-u)*.42))
   spark(a,b,w,Color(1.,.83,.39,1-u))
  if age<3:
   for j in 8:
    var d=Vector2.from_angle(j*PI*.25+.23)
    spark(p,p+d*(82 if j%2==0 else 38)*v,6*v,Color(1,.8,.62,v))
func randf_fixed(k):return .5+.5*sin(1.74*k+.18*f)
