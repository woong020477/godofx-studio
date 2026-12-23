extends RefCounted
const W=384
const H=216

static func load_frame(base):
 var image=Image.load_from_file(base+".jpg")
 if not image or image.is_empty():return null
 var scale=minf(float(W)/image.get_width(),float(H)/image.get_height())
 image.resize(maxi(1,roundi(image.get_width()*scale)),maxi(1,roundi(image.get_height()*scale)))
 image.convert(Image.FORMAT_RGB8)
 return image

static func analyze(base,threshold,prev,future):
 var image=load_frame(base)
 if image==null:return {}
 var w=image.get_width()
 var h=image.get_height()
 var rgb=image.get_data()
 var soft=image.duplicate()
 soft.resize(maxi(1,w/20),maxi(1,h/20),Image.INTERPOLATE_TRILINEAR)
 soft.resize(w,h)
 var bg=soft.get_data()
 var vision=person(base,w,h)
 var index=int(base.get_file())
 var before=person(base.get_base_dir()+"/%06d"%(index-1),w,h)
 var after=person(base.get_base_dir()+"/%06d"%(index+1),w,h)
 var neural=vision.size()==w*h
 var actor=BitMap.new()
 var fx=BitMap.new()
 for b in [actor,fx]:b.create(Vector2i(w,h))
 if prev.size()!=rgb.size():prev=rgb
 if future.size()!=rgb.size():future=rgb
 for i in w*h:
  var j=i*3
  var x=i%w
  var y=i/w
  var r=rgb[j]
  var g=rgb[j+1]
  var b=rgb[j+2]
  var high=maxi(r,maxi(g,b))
  var lum=(r*2+g*3+b)/6
  var lift=high-maxi(bg[j],maxi(bg[j+1],bg[j+2]))
  var motion=(absi(r-prev[j])+absi(g-prev[j+1])+absi(b-prev[j+2]))/3
  var conf=vision[i] if neural else 0
  var neighbor=maxi(before[i] if before.size() else 0,after[i] if after.size() else 0)
  var violet=b>maxi(72,int(threshold*.56)) and b>g*1.65 and b>r*1.22
  var skin=r>g and g>b*.92 and g>60 and r-g>12 and b>55
  var muted=high<170 and g>=b*.86 and lum>23
  var near_actor=conf>12 or neighbor>35
  var body=(conf>85 and not violet) or (near_actor and (muted or skin or lift>15 and lum>44)) or (muted and motion>14 and lift>12)
  var core=lum>threshold+66 or (high>threshold+56 and lift>76)
  var glow=high>threshold and (lift>26 or lum>threshold+44 and lift>7 or motion>50 and lift>12)
  var chroma=violet and lift>13 and (motion>6 or high>threshold*.79)
  var ridge=false
  var streak=false
  # A narrow bright streak should continue in both directions through
  # the actor. Check opposite samples across four possible orientations.
  if high>threshold-25 and x>=5 and x<w-5 and y>=5 and y<h-5:
   for delta in [5,3*w+4,3*w-4,5*w]:
    var a=j-3*delta
    var c=j+3*delta
    var lower=mini(rgb[a]+rgb[a+1]+rgb[a+2],rgb[c]+rgb[c+1]+rgb[c+2])
    if lower>threshold*2.6 and (lift>16 or lum>threshold+58):
     ridge=true
     var far_a=j-6*delta
     var far_c=j+6*delta
     if x>=10 and x<w-10 and y>=10 and y<h-10:
      if mini(rgb[far_a]+rgb[far_a+1]+rgb[far_a+2],rgb[far_c]+rgb[far_c+1]+rgb[far_c+2])>threshold*2.3:
       streak=true
       break
  var protect=near_actor and (skin or muted or conf>120) and not streak and lum<225
  var garment=near_actor and (skin or g>100 and r>g and b>g*.82) and not streak and lum<229
  var edge_light=violet and motion>8 and high>threshold*.73 and lift>8
  var warm=skin and r>b*1.2 and lum<204 and not ridge
  # Suppress broad, warm fabric and stationary HUD highlights. A thin
  # high-contrast ridge still wins when it crosses the character.
  var broad=skin and b>g*.70 and r-g>20 and lum<209 and lift<52 and not (streak and lift>25)
  var next_motion=(absi(r-future[j])+absi(g-future[j+1])+absi(b-future[j+2]))/3
  var fixed=maxi(motion,next_motion)<12 and ((y<h*.055 and lift>20) or (r>g*1.8 and r>b*1.65 and lum<155 and not streak))
  # Warm contours near a person require a long ridge or strong light.
  if near_actor and skin and lum<210 and lift<72 and not violet:
   garment=not streak or (motion>40 and r-g>28 and b>g*.83 and lift<45)
  var hard=lum>225 or ridge and high>threshold
  if (hard or chroma or edge_light or ((core or glow) and not protect and not warm and not body)) and high>=threshold*.56 and not garment and not broad and not fixed:
   fx.set_bit(x,y,true)
  elif (broad and near_actor) or garment or (body and not violet and (muted or skin or conf>150 and lum>27)) or (warm and near_actor):
   actor.set_bit(x,y,true)
 var rect=Rect2i(0,0,w,h)
 fx.grow_mask(1,rect)
 fx.grow_mask(-1,rect)
 actor.grow_mask(3,rect)
 actor.grow_mask(-3,rect)
 var labels=PackedByteArray()
 labels.resize(w*h)
 for i in w*h:
  labels[i]=2 if fx.get_bit(i%w,i/w) else (1 if actor.get_bit(i%w,i/w) else 0)
 return {"w":w,"h":h,"labels":labels,"neural":neural,"rgb":rgb}

static func area(poly):
 var total=0.
 for i in poly.size():total+=poly[i-1].cross(poly[i])
 return absf(total)*.5

static func fit(poly,scale,origin):
 # Simplify by smallest triangle area, then constrain handles near sharp corners.
 var pts=Array(poly)
 while pts.size()>24:
  var best=INF
  var at=0
  for i in pts.size():
   var cost=absf((pts[i]-pts[i-1]).cross(pts[(i+1)%pts.size()]-pts[i]))
   if cost<best:
    best=cost
    at=i
  pts.remove_at(at)
 var knots=[]
 for i in pts.size():
  var p=pts[i]*scale+origin
  var incoming=pts[i]-pts[i-1]
  var outgoing=pts[(i+1)%pts.size()]-pts[i]
  var tangent=(incoming+outgoing).normalized()
  var handle=tangent*minf(incoming.length(),outgoing.length())*scale*.29*clampf(incoming.normalized().dot(outgoing.normalized())+.35,.04,1.)
  knots.append([p.x,p.y,p.x-handle.x,p.y-handle.y,p.x+handle.x,p.y+handle.y])
 return knots

static func contours(data):
 var w=data.w
 var h=data.h
 var fx=BitMap.new()
 fx.create(Vector2i(w,h))
 for i in w*h:
  if data.labels[i]==2:fx.set_bit(i%w,i/w,true)
 var polys=fx.opaque_to_polygons(Rect2i(0,0,w,h),1.1)
 var ranked=[]
 var scale=minf(850./w,425./h)
 var origin=(Vector2(850,425)-Vector2(w,h)*scale)*.5
 for poly in polys:
  var a=area(poly)
  if a<12 or a>w*h*.88:continue
  var sum=Vector3.ZERO
  var n=0
  for p in poly:
   var j=3*(clampi(int(p.y),0,h-1)*w+clampi(int(p.x),0,w-1))
   sum+=Vector3(data.rgb[j],data.rgb[j+1],data.rgb[j+2])
   n+=1
  sum/=maxf(1.,maxf(sum.x,maxf(sum.y,sum.z)))
  ranked.append({"area":a,"color":Color(sum.x,sum.y,sum.z).to_html(false),"knots":fit(poly,scale,origin)})
 ranked.sort_custom(func(a,b):return a.area>b.area)
 data.shapes=ranked.slice(0,8)
 return data

static func save(data,base,edited=false):
 var im=Image.create_from_data(data.w,data.h,false,Image.FORMAT_L8,data.labels)
 if im.save_png(base+".png")!=OK:return false
 var out=FileAccess.open(base+".json",FileAccess.WRITE)
 if not out:return false
 out.store_string(JSON.stringify({"shapes":data.shapes,"neural":data.neural,"edited":edited}))
 out.close()
 return true

static func run(folder,dir,lo,hi,threshold,swift_path):
 if DirAccess.make_dir_recursive_absolute(dir)!=OK:return false
 if OS.get_name()=="macOS" and FileAccess.file_exists("/usr/bin/swift"):
  OS.execute("/usr/bin/swift",[swift_path,folder,str(lo),str(hi)])
 var prev=PackedByteArray()
 if lo>0:
  var image=load_frame(folder+"/%06d"%(lo-1))
  if image:prev=image.get_data()
 for i in range(lo,hi+1):
  var future=PackedByteArray()
  var next_file=folder+"/%06d"%(i+1)
  if FileAccess.file_exists(next_file+".jpg"):future=load_frame(next_file).get_data()
  var result=analyze(folder+"/%06d"%i,threshold,prev,future)
  if result.is_empty():return false
  prev=result.rgb
  var base=dir+"/%06d"%i
  if FileAccess.file_exists(base+".json") and FileAccess.file_exists(base+".png"):
   var old=JSON.parse_string(FileAccess.get_file_as_string(base+".json"))
   if old is Dictionary and old.get("edited",false):continue
  if not save(contours(result),base):return false
 return preload("res://tracking.gd").update(dir,lo,hi)

static func person(base,w,h):
 var vision=PackedByteArray()
 if FileAccess.file_exists(base+".person"):
  var raw=FileAccess.get_file_as_bytes(base+".person")
  if raw.size()>8 and raw.decode_u32(0)*raw.decode_u32(4)==raw.size()-8:
   var mask=Image.create_from_data(raw.decode_u32(0),raw.decode_u32(4),false,Image.FORMAT_L8,raw.slice(8))
   mask.resize(w,h)
   vision=mask.get_data()
 return vision
