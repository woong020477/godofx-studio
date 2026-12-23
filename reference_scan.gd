extends RefCounted

# Worker only. No scene tree operations or shell interpolation.
static func scan(path):
 var dir=OS.get_user_data_dir()+"/scan_v1_"+(path+str(FileAccess.get_modified_time(path))).md5_text()
 var manifest=dir+"/frames.json"
 if FileAccess.file_exists(manifest):
  var cached=JSON.parse_string(FileAccess.get_file_as_string(manifest))
  if cached is Array and cached.size() and FileAccess.file_exists(dir+"/%06d.jpg"%(cached.size()-1)):
   return [dir,cached]
 if DirAccess.make_dir_recursive_absolute(dir)!=OK:return []
 var bin="ffmpeg"
 for prefix in ["/opt/homebrew/bin/","/usr/local/bin/","/usr/bin/"]:
  if FileAccess.file_exists(prefix+bin):
   bin=prefix+bin
   break
 var log=[]
 var code=OS.execute(bin,["-nostdin","-hide_banner","-nostats","-y","-i",path,"-map","0:v:0","-vf","scale='min(960,iw)':-2,showinfo","-fps_mode","passthrough","-q:v","2","-start_number","0",dir+"/%06d.jpg"],log,true)
 if code!=0:return []
 var pattern=RegEx.new()
 pattern.compile("pts_time: *([-+0-9.eE]+)")
 var rows=[]
 var prev=PackedByteArray()
 var start=0.
 var index=0
 for match_ in pattern.search_all(log[0]):
  var t=match_.get_string(1).to_float()
  if index==0:start=t
  var img=Image.load_from_file(dir+"/%06d.jpg"%index)
  if not img or img.is_empty():return []
  img.resize(96,54,Image.INTERPOLATE_BILINEAR)
  img.convert(Image.FORMAT_RGB8)
  var data=img.get_data()
  var sum=0
  var whites=0
  var diff=0
  var sx=0
  var sy=0
  var rgb=[0,0,0]
  var weight=0
  if index==0:prev=data
  for j in range(0,data.size(),3):
   var lum=(54*data[j]+183*data[j+1]+19*data[j+2])>>8
   sum+=lum
   if lum>218:whites+=1
   var d=absi(data[j]-prev[j])+absi(data[j+1]-prev[j+1])+absi(data[j+2]-prev[j+2])
   diff+=d
   var w=maxi(0,d-48)
   sx+=w*((j/3)%96)
   sy+=w*(j/288)
   weight+=w
   for k in 3:rgb[k]+=data[j+k]*w
  prev=data
  var tint=Color.WHITE
  if weight>0:tint=Color.from_rgba8(rgb[0]/weight,rgb[1]/weight,rgb[2]/weight)
  rows.append({"frame":index,"time":t-start,"luma":snappedf(sum/5184.,.01),"bright_pct":snappedf(whites/51.84,.01),"change":snappedf(diff/15552.,.01),"x":snappedf((sx/float(weight)+.5)/96.,.001) if weight else .5,"y":snappedf((sy/float(weight)+.5)/54.,.001) if weight else .5,"tint":tint.to_html(false)})
  index+=1
 if rows.is_empty():return []
 var out=FileAccess.open(manifest,FileAccess.WRITE)
 if out:out.store_string(JSON.stringify(rows))
 return [dir,rows]
