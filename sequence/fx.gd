extends Node2D
var f=0
var rng=RandomNumberGenerator.new()
const C=Vector2(480,270)
const GOLD=Color("ffb73a")
const ROSE=Color("ff297f")
const PURPLE=Color("982eff")
const ICE=Color("fff5dc")
func rand(a,b):return rng.randf_range(a,b)
func ray(a):return Vector2.from_angle(a)
func tint(c,v):return Color(c,clampf(v,0.,1.))
func wash(c,v):draw_rect(Rect2(-C,4*C),tint(c,v))
func aura(p,r,c,v=1.):
 for i in range(1,25):draw_circle(p,r*i/24.,tint(c,v*(25-i)*.0038))
func line(a,b,w,c,v=1.):
 for i in [6.,2.8,1.4,.49]:
  draw_line(a,b,tint(ICE if i<1 else c,v*minf(.99,1./(i*i))),maxf(.65,w*i),true)
func flare(p,r,c,rot=0.):
 if r<7:return
 aura(p,r*.9,c,.73)
 for k in 4:
  var d=ray(rot+k*PI/2)
  var n=d.orthogonal()
  var l=r*(1. if k%2==0 else .73)
  for i in [1.,.6,.34]:
   draw_colored_polygon([p+n*l*.13*i,p+d*l*.19+n*l*.038*i,p+d*l,p+d*l*.19-n*l*.038*i,p-n*l*.13*i],tint(ICE if i<.5 else c,.48 if i>.8 else .98))
 draw_circle(p,r*.066,ICE)
func burst(p,t,sz,c,n=46):
 if t<=0 or t>1:return
 rng.seed=1991
 for j in n:
  var d=ray(rand(-PI,PI))
  var pos=p+d*rand(.15,1.)*sz*sqrt(t)
  line(pos,pos+d*(1.-t)*rand(.015,.28)*sz,rand(.9,4.),c,1.-t)
func arc(p,r,ang,span,rot,flat,w,c):
 var prev
 for i in 49:
  var t=i/48.
  var pt=p+(ray(ang+t*span)*Vector2(r,r*flat)).rotated(rot)
  if i:line(prev,pt,maxf(.35,w*sin(t*PI)),c)
  prev=pt
func rift():
 var stage=get_parent()
 var center=stage.camera.unproject_position(stage.fragments.global_position)/scale
 var t=smoothstep(299.,326.,f)
 aura(center,170,Color("ff7870"),.12+t*.27)
 if f<277:flare(center,121*exp(-abs(f-273.)*.44),ICE)
 if f<301:return
 for i in 8:
  rng.seed=139+i
  var pos=center+ray(rand(0,TAU))*rand(95,247)
  flare(pos,(.12 if f>=336 else .82)*rand(93,188)*pow(maxf(0.,cos((f-302)*.28+i*2.)),6.),GOLD)
 if f>=336:
  var r=408*(1.-.43*smoothstep(338.,340.,f))
  rng.seed=309
  for j in 36:
   var a=(j%4+.5)*PI*.5+rand(-.39,.39)
   var w=rand(.018,.086)*r
   var end=center+ray(a)*r*rand(.43,1.55)
   draw_colored_polygon([center, end+ray(a+1.57)*w,end-ray(a+1.57)*w],tint(ROSE if j%2 else ICE,rand(.025,.104)))
  flare(center,r,ICE)
  flare(center,r*.65,Color("ffac65"))
  for j in 4:spike(center,center+ray(j*PI/2)*r,.044*r,Color("fff3ab"))
  if f>=336:
   for k in 4:
    var v=ray(k*PI*.5)
    var n=v.orthogonal()
    var tip=r*[.52,.42,.39,.58][k]
    var shape=PackedVector2Array()
    for side in [1,-1]:
     for m in 13:
      var u=(m if side==1 else 12-m)/12.
      var width=.087*r*(1.-u)/(1.+8.*u)
      shape.append(center+v*tip*u+n*side*width)
    draw_colored_polygon(shape,Color("74322a"))
   var prev=Vector2.ZERO
   for j in 113:
    var a=PI-1.06+j*.019
    var dist=559-92*(f-336)+6*sin(57*a+.4*f)+3*cos(127*a-.6*f)
    var point=center+ray(a)*dist
    if j>0 and f<=338:
     draw_line(prev,point,tint(GOLD,.24),37.,true)
     draw_line(prev,point,ICE,14.+3.*sin(34*a+f),true)
    prev=point
func spike(a,b,w,c,strength=1.):
 var n=(b-a).normalized().orthogonal()
 if n.length()<.01 or w<.06 or a.distance_squared_to(b)<.05:return
 for s in [4.,1.,.42]:
  var v=n*w*s
  var h=a.lerp(b,.28)
  draw_colored_polygon([a,h+v,b,h-v],tint(ICE if s<1 else c,strength*(.13 if s>1 else .91)))
func _draw():
 if f==23 or f==131:return
 if f==164:
  spike(Vector2(-72,394),Vector2(439,212),37,ROSE)
  return
 rng.seed=729
 for i in 270:
  var a=rand(-PI,PI)+(.001 if f<345 else .004)*maxi(0,f-24)
  var p=C+ray(a)*rand(80,611)
  var size=rand(.4,1.7)
  if (f>=345 and p.distance_to(C)>122) or p.y<305 and f<345:draw_circle(p,size,tint(ICE,.35+.34*sin(a*20+f*.09)))
 if f==50 or f==51:
  var prev=Vector2(0,474)
  for i in 12:
   var b=Vector2(28*i,474-12*i-64*sin(i*.2))
   spike(prev,b,9*sin(.27*i),GOLD)
   prev=b
 if f>=44 and f<68:return
 if f>=345:
  wash(Color.WHITE,(349-f)*.21)
  if f==349 or f==350:wash(Color("ffb1a7"),.46 if f==349 else .34)
  return
 if f>=342:
  wash(Color.WHITE,(f-341)*.78)
  if f==342:
   for j in 16:spike(Vector2(684,258),Vector2(684,258)+ray(j*.4)*540,rand(10,32),Color.BLACK,.67)
  return
 if f>=270:
  rift()
  if f<=276:
   arc(Vector2(236,312),117,-1.74+(f-270)*.4,3.1,.73,.34,5,GOLD)
  return
 if f>=250:wash(Color.BLACK,minf(f-249,(266-f)/6.));return
 if f>=225:
  # Entry, tail and decay times for the individual camera passes.
  for key in [[225,Vector2(480,620),C,13],[225,Vector2(-90,157),C,12],[229,Vector2(-60,290),Vector2(366,603),24],[230,Vector2(376,598),C,10],[234,Vector2(1044,-58),C,10],[237,Vector2(677,666),Vector2(1068,15),49],[239,Vector2(-76,69),Vector2(229,681),29],[242,Vector2(0,-91),C,14],[244,Vector2(-87,516),Vector2(606,208),11],[246,Vector2(-105,564),Vector2(1080,16),41]]:
   var dt=f-key[0]
   if dt<0 or dt>9:continue
   var a=key[1]
   var b=key[2]
   var n=(b-a).normalized().orthogonal()
   var fade=exp(-.53*maxi(0,dt-1))
   var w=key[3]*fade
   var tone=GOLD if dt<=1 else PURPLE
   if dt==0 and key[0]!=225 and key[0]!=246:b=a.lerp(b,.74)
   line(a,b,w,tone,fade)
   spike(a,b,w*.73,ROSE,fade)
   if w>12:draw_line(a,b,tint(ICE,fade),w*.81,true)
   for j in 3:
    var prev=a
    for k in range(1,9):
     var end=a.lerp(b,k/8.)+n*rand(-1.,1.)*minf(18.,w*1.12)
     spike(prev,end,w*.16,GOLD,fade)
     prev=end
  for hit in [225,230,234,243,245]:
   if f>=hit and f<hit+6:
    burst(C,(f-hit)/6.,167,ROSE,19)
    flare(C,118*exp(-.56*(f-hit)),GOLD,.27)
    aura(C,213,GOLD,.48*exp(-.5*(f-hit)))
  return
 if f>=219:
  if f==223 or f==224:
   var span=699 if f==223 else 339
   for i in 45:
    var x=(i/22.-1.)*span
    spike(C+Vector2(x*.15,-36),Vector2(480+x,735),rand(5,25),Color.WHITE,.84)
  if f==222:wash(ICE,1.)
  if f==219:wash(Color.WHITE,.22)
  if f==221 or f==220 or f==219:
   for i in 19:
    var dir=ray(rand(-3.1,-.03))
    spike(Vector2(480,427)+dir*176,Vector2(480,427)+dir*rand(226,575),rand(2,15),Color.WHITE if f!=220 else Color.BLACK)
  return
 if f>=184:
  var p=Vector2(484,493)
  var u=clampf((f-194)/14.,0,1)
  burst(p,clampf((f-197.)/26.,0.,1.),610,GOLD,25)
  aura(p,306,GOLD,u*.28)
  wash(Color("ffbc84"),u*.118)
  for i in 12:
   var v=ray(rand(-2.9,-.26))
   flare(p+v*rand(108,349),u*rand(33,112)*(.6+.4*sin(i+f*.3)),GOLD)
  for i in 22:
   var direction=ray(rand(-2.95,-.2))
   spike(p,p+direction*rand(270,695),rand(5,17),GOLD,u*.14)
  flare(p,125*u,GOLD,-.12)
  return
 if f>=164:
  wash(Color("370a49"),minf(1.,minf((f-163.)*.33,(184.-f)*.27)))
  var u=(f-164.)/20.
  wash(PURPLE,.31*sin(u*PI))
  var p=C+Vector2(0,(-.34+u)*356)
  line(p+Vector2(-650,236),p-Vector2(-650,236),76*(1-u),ROSE,1-u)
  for j in 26:
   var q=p+Vector2(rand(-60,60),rand(-112,112))
   spike(q-Vector2(690,-246),q+Vector2(773,-258),rand(21,109),ROSE,.115*(1.-smoothstep(.46,.97,u)))
  if f<169:wash(Color("ff92bb"),.28*sin(PI*(f-164.)/5.))
  for i in 12:
   var a=p+Vector2(rand(-678,535),rand(-155,155))
   line(a,a+Vector2(520,-181),rand(1,13),ROSE,1-u)
  return
 if f<38 or f>=131:
  var t= (f-131.) if f>=131 else (8 if f<24 else f-28)
  var p=Vector2(460,402) if f>=131 else Vector2(480,325)
  if f>=131 and f<=136:
   for i in 12:
    var v=Vector2(rand(-54,40),-602)
    spike(p+v,p,rand(2.,17.),ROSE,.84)
  if t>=0:
   var amp=clampf(1.-t/37.,.18,1.)
   for j in 11:
    var d=ray(j*TAU/11.+.17)*Vector2(1.,.27)
    var prev=p
    for m in 5:
     var end=p+d*(m+1)*rand(28.,36.)+Vector2(rand(-9,9),rand(-6,6))
     spike(prev,end,(6-m)*amp,ROSE,.94)
     prev=end
   for j in 28:
    var b=p+Vector2(rand(-112,112),rand(-27,14))*amp
    spike(b,b+Vector2(rand(-65,65),-rand(13,127))*amp,rand(1,8)*amp,GOLD,.86)
  if f>=131 and t>=6:
   spike(p,p-Vector2(14,381),maxf(1.,14-t*.37),GOLD,.43)
  if f>=131 and f<139:
   for j in 14:
    var side=rand(-1.,1.)
    spike(p,p+Vector2(side*rand(75,256),-rand(22,346)),rand(4,24),GOLD)
   flare(p,315,ICE)
  if f>=30 and f<37:
   var power=1.-smoothstep(31.,37.,f)
   for j in 27:
    spike(p,p+Vector2(rand(-300,300),rand(-471,-126)),rand(4,19),ICE,power)
   for j in 24:
    var d=ray(TAU*j/24.)
    spike(p+d*rand(130,500),p+d*768,rand(4.,29.),GOLD,power*.77)
   arc(p,175+23*t,0,TAU,.06,.31,33*power,GOLD)
   wash(Color("ff9366"),.15*power)
  if t<8:line(p,p-Vector2(35,603),maxf(2.,40-abs(t)*5),ROSE)
  if t>=0:
   aura(p,234,ROSE,.54)
   flare(p,299/(1+t*.16),GOLD,.1)
   if f>=24:burst(p,t/15.,515,GOLD,45)
   if t<3:arc(p,minf(401,62+t*43),0,TAU,.03,.22,17-t*2.4,GOLD)
   rng.seed=335
   for j in 18:
    var d=ray(rand(0,TAU))*Vector2(1.,.32)
    line(p,p+d*rand(30,181),rand(2,8),ROSE,.77)
   for j in 15:
    aura(p+ray(j*2.4)*Vector2(290,54)*minf(1.,t*.12),rand(38,123),Color("d98a93"),.21)
  return
 if f<44:
  var p=C+Vector2(28*(f-40),-21)
  for j in 20:
   var d=Vector2(572,rand(132,308))
   spike(p+Vector2(rand(-115,80),rand(-57,60)),p+d,rand(1.,12.),ROSE if j%3 else GOLD,.77)
  if f<43:
   for j in 42:
    var a=ray(j*TAU/42)*Vector2(145,104)
    spike(p+a,p+a*rand(1.1,1.4)+Vector2(61,27),8,GOLD)
   flare(p,175,GOLD,.4)
 elif f<78:
  var p=Vector2(435,184)
  var pulse=exp(-abs(f-76)*1.13)
  var radius=[55,148,307,397,248,143,77,33,151,205][f-68]
  var strength=smoothstep(68.,71.,f)
  if f>=73 and f<=75:
   for k in 4:spike(p,p+ray(k*PI*.5+.36)*577,6,Color("ffcdc1"))
  if f>=70 and f<=72:aura(p,285,GOLD,.67)
  if f in [76,77]:
   flare(p,464,ICE,.27)
   for j in 22:spike(p,p+ray(j*TAU/22.)*rand(92,369),rand(19,43),ICE,.94)
   wash(Color("ff9566"),.14)
  if f==70:wash(Color("ffb675"),.60)
  if f==73:wash(Color("ffa47a"),.17)
  if f==72:flare(p,281,ICE,.32)
  if f==72:wash(Color("ff9963"),.31)
  if f==71:wash(GOLD,.66)
  if f>=70:
   arc(p,radius,0,TAU,0,1,(38 if f==72 else 12)+16*pulse,GOLD)
   flare(p,(95+294*pulse)*strength,ROSE,.32)
   for j in 14:
    var d=ray(rand(0,TAU))
    spike(p,p+d*rand(195,500),rand(3,21),GOLD,pulse)
   aura(p,375,GOLD,.88*pulse)
 elif f<94:
  var p=Vector2(564-7*(f-79),307)
  var v=clampf((94.-f)/14.,0.,1.)
  var d=Vector2(-660,-503)
  spike(p+d,p,15*v,ROSE if f<83 else PURPLE,v)
  for j in 12:
   var b=p+d*rand(.18,1.2)+Vector2(rand(-82,82),rand(-41,41))
   spike(b,p,rand(2,5)*v,GOLD,v*v)
  if f<=81:
   for j in 34:
    var a=ray(TAU*j/34)*Vector2(102,95)
    spike(p+a+d*.19,p+a*1.3+d*rand(.22,.33),6,Color("fff2b9"))
  burst(p,(f-78.)/15.,401,GOLD)
  flare(p,175*v,GOLD,.7)
 elif f<117:
  var g=get_parent()
  var hit=Vector2(500,258)
  var u=clampf((f-94.)/9.,0.,1.)
  if f<=103:
   var d=Vector2(548,-222)
   spike(hit-d,hit+d*.43,19*(1.-u),ROSE)
   flare(hit,191*(1.-u),GOLD,.4)
   arc(hit,202,-2.6+u*3.1,3.5,-.61,.48,11*(1.-u),GOLD)
   burst(hit,u,382,GOLD,50)
  for h in [0,2]:
   var prev
   for j in range(f-3,f+1):
    var pt=g.camera.unproject_position(g.actor.position+g.positions[j][h])/scale
    if prev!=null:spike(prev,pt,2.,GOLD,.57)
    prev=pt
 else:
  var p=Vector2(553,241)
  var t=(f-117.)/14.
  if f<=125:
   arc(p,185,-1.7+t*8.,4.9,-1.23,.36,13*(1.-t),GOLD)
   arc(p,193,-1.4+t*8.,4.5,-1.23,.33,4*(1.-t),ROSE)
  burst(p,t,244,GOLD,30)
