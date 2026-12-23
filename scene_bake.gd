extends RefCounted

# Save native resources in the PackedScene. No Studio scripts or external imports.
static func crop_bounds(img):
 # get_used_rect() ignores transparent RGB, which still contributes to filtering.
 var w=img.get_width()
 var h=img.get_height()
 var data=img.get_data().to_int32_array()
 var left=w
 var right=-1
 var top=h
 var bottom=-1
 for y in h:
  var row=data.slice(y*w,(y+1)*w)
  if row.count(0)==w:continue
  top=mini(top,y)
  bottom=y
  for x in left:
   if row[x]!=0:
    left=x
    break
  for x in range(w-1,right,-1):
   if row[x]!=0:
    right=x
    break
 if right<0:return Rect2i(0,0,1,1)
 return Rect2i(left,top,right-left+1,bottom-top+1).grow(2).intersection(Rect2i(0,0,w,h))

static func save(lab,path):
 var old_frame=lab.frame
 var old_view=lab.view
 var old_tool=lab.pen.tool
 lab.busy=true
 lab.set_view(1)
 var meshes=[]
 var materials=[]
 var err=OK
 var peak=0
 var score=-1
 var samples=60 if lab.arc.form==9 and lab.rows[0].has("ids") else 30
 var times=[]
 for i in samples:
  lab.msg.text="Baking scene   •   %02d / %02d"%[i+1,samples]
  lab.frame=i*30./samples
  if samples==60:times.append(i/60.)
  lab.render(false)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var img=lab.output.get_texture().get_image()
  if img==null or img.is_empty():
   err=ERR_CANT_ACQUIRE_RESOURCE
   break
  img.convert(Image.FORMAT_RGBA8)
  var area=img.get_used_rect().get_area()
  if area>score:
   score=area
   peak=i
  # Preserve texel centers and the linear filter footprint, including transparent edges.
  var full=img.get_size()
  var rect=crop_bounds(img)
  img=img.get_region(rect)
  var tex=PortableCompressedTexture2D.new()
  tex.keep_compressed_buffer=true
  tex.create_from_image(img,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
  if tex.get_width()!=img.get_width():
   err=ERR_CANT_CREATE
   break
  var mat=StandardMaterial3D.new()
  mat.resource_name="Ink %02d"%i
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.texture_repeat=false
  mat.uv1_scale=Vector3(float(full.x)/rect.size.x,float(full.y)/rect.size.y,1.)
  mat.uv1_offset=Vector3(-float(rect.position.x)/rect.size.x,-float(rect.position.y)/rect.size.y,0.)
  mat.set_meta("crop",rect)
  mat.albedo_texture=tex
  materials.append(mat)
  meshes.append(lab.arc.arc.mesh)
 if err==OK:
  if samples==60:times.append(1.)
  err=pack_scene(meshes,materials,peak,path,times) if score>0 else ERR_INVALID_DATA
 lab.frame=old_frame
 lab.set_view(old_view)
 lab.pen.set_tool(old_tool)
 lab.render()
 lab.busy=false
 return err

static func pack_scene(meshes,materials,peak,path,times=[]):
 var root=Node3D.new()
 root.name="GodoFX"
 var helper=GDScript.new()
 helper.source_code="""extends Node3D
var first_tick=true
func _process(delta):
 var player=$AnimationPlayer
 if not player.is_playing():return
 # Start inside the first sample instead of at its trailing boundary.
 if first_tick:
  first_tick=false
  player.advance(minf(delta*.5,1./60.))
 else:
  player.advance(delta)
func _ready():
 if get_tree().current_scene!=self or get_viewport().get_camera_3d()!=null:return
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.position.z=4.
 camera.size=1.6
 add_child(camera)
"""
 var err=helper.reload()
 if err!=OK:
  root.free()
  return err
 root.set_script(helper)
 var ribbon=MeshInstance3D.new()
 ribbon.name="Ribbon"
 root.add_child(ribbon)
 ribbon.owner=root
 ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ribbon.mesh=meshes[peak]
 ribbon.material_override=materials[peak]
 var player=AnimationPlayer.new()
 player.name="AnimationPlayer"
 root.add_child(player)
 player.owner=root
 var anim=Animation.new()
 anim.length=1. if times.is_empty() else times[-1]
 anim.step=1./30.
 anim.loop_mode=Animation.LOOP_LINEAR
 for prop in ["mesh","material_override"]:
  var t=anim.add_track(Animation.TYPE_VALUE)
  anim.track_set_path(t,NodePath("Ribbon:"+prop))
  anim.track_set_interpolation_type(t,Animation.INTERPOLATION_NEAREST)
  anim.value_track_set_update_mode(t,Animation.UPDATE_CONTINUOUS if times.is_empty() else Animation.UPDATE_DISCRETE)
  for i in meshes.size():
   anim.track_insert_key(t,i/30. if times.is_empty() else times[i],meshes[i] if prop=="mesh" else materials[i])
 var lib=AnimationLibrary.new()
 lib.add_animation("Slash",anim)
 player.add_animation_library("",lib)
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 player.autoplay="Slash"
 var scene=PackedScene.new()
 err=scene.pack(root)
 if err==OK:err=ResourceSaver.save(scene,path)
 root.free()
 return err
