const fs=require('fs'),z=require('zlib')
function png(w,h,rgba){
 function chunk(k,b){
  let c=Buffer.alloc(b.length+12); c.writeUInt32BE(b.length); c.write(k,4); b.copy(c,8); c.writeUInt32BE(z.crc32(c.subarray(4,-4)),8+b.length); return c
 }
 let head=Buffer.alloc(13); head.writeUInt32BE(w);head.writeUInt32BE(h,4);head[8]=8;head[9]=6
 let rows=Buffer.alloc((w*4+1)*h)
 for(let y=0;y<h;y++)rgba.copy(rows,1+(w*4+1)*y,4*w*y,4*w*(y+1))
 return Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',head),chunk('IDAT',z.deflateSync(rows)),chunk('IEND',Buffer.alloc(0))])
}
function pal(b,base,pal,w,h,mask=false){
 if(w*h>16777216||w<=0||h<=0||pal+768>b.length)throw Error('texture range')
 let rgba=Buffer.alloc(w*h*4)
 for(let i=0;i<w*h;i++){let p=b[base+i];b.copy(rgba,i*4,pal+p*3,pal+p*3+3);rgba[i*4+3]=mask&&p==255?0:255}
 return rgba
}
const str=(b,i,n)=>b.toString('ascii',i,i+n).split('\0')[0]
// Use only the supplied GoldSrc archive. Read loose files from .godot/hlu.
// Run "node tools/convert.cjs --check" to compare against the committed assets.
const src='.godot/hlu',out='assets/industrial/'
function emit(file,data){
 if(process.argv.includes('--check')){
  if(!fs.readFileSync(out+file).equals(data))throw Error('Different asset: '+file)
 }else if(!fs.existsSync(out+file)||!fs.readFileSync(out+file).equals(data))fs.writeFileSync(out+file,data)
}

const chosen={
 barney:{flood_warning:'sign_flood', lift_control:'sign_lift_contr', lift_access:'sign_elev_01', hot_pipes:'ba_sign_dan_01',
  auxiliary:'sign_aux_gen_01', pumps:'sign_cool_pmp', power_unit:'ba_telesign1', junction:'sign_gen_y', delivery:'ba_sign_12',
  cables:'crete_wires2', trunk:'crete_wires1', drawer:'drawer_metal', bench:'table_01',
  console_wave:'+0~screen_01', source:'ba_fgen_05', hazard:'caution_org_02', steel:'ba_steel_01', metal:'metal_a_02',
  silo:'ba_silo5', ventsteel:'ba_telepanel1', cargo_rail:'blk_trk_bed', blue_long:'crate_06', blue_end:'crate_04',
  amber_light:'ba_lamp01', machinery:'SIGN_machinery', route:'tram_map_01', gauge_power:'ba_c2a4d_panel',
  contact:'+0hand_lock', bluebox:'ba_crate_03', data:'ba_books', 
  barrel_cap:'barrel_top_01', barrel_red:'barrel_red_01', barrel_blue:'barrel_blu_01', barrel_yellow:'barrel_org_01', barrel_green:'barrel_grn_01',
  coolant:'brrl_cool_01', fluid:'!coolant5', buttons:'+0~ba_elev_pan',
  red:'pipe_red_01', rust:'pipe_rusty_01', breaker:'ba_dr_cntrl_01', panel:'ba_telepanel2', console:'ele_panel_01'},
 opfor:{room_sign:'SIGN_STORAGE04', elevator_return:'SIGN_ELV_LEFT', infirmary:'SIGN_INFIRMARY', work_safe:'SIGN_SPILLS',
  flammable:'SIGN_FLAMMABLE', intake:'SIGN_INTAKE', overflow:'SIGN_OVERFLOW', tank:'H2OTANK_FRONT', tank_side:'H2OTANK_SIDE', tank_top:'H2OTANK_TOP', fabric:'BEDDING', plank:'PALLET_02', crt:'+0COMP_A', chart:'SCREEN_01', optic:'TUBE_01', hazard_sign:'SIGN_DANGER_01', monitor:'+0WALL_GRN_CMP', amber_gate:'DOOR_GARAGE_02', green_gate:'DOOR_GREEN', shutter:'DOOR_SPLIT_01',
  gauge:'SNACK_MACH_01', living:'WALL_GRN01', instrument:'WALL_GRN02', vent:'WALL_GRN06'},
 op4ctf:{snow:'snow_01',snowtrack:'snow_flr_01',icewall:'snow_wall_og_02',iceplate:'mtl_snw_a_01',crag:'rock_snowy_02',maintenance:'bm_sign_mnt_01', air_system:'sign_vent_org', pipe_room:'sign_pipe_01', military:'box_snw_02', military_end:'box_snw_03', military_lid:'box_snw_01', casefront:'bm_crate_01a',
  case_top:'bm_crate_01b', case_end:'bm_crate_01c', steelcase:'bm_crate_02a', steelcase_end:'bm_crate_02c', steelcase_top:'bm_crate_02b',
  loading:'crate_org_04', loading_end:'crate_org_02', greenbox:'crate_grn_01', orangebox:'crate_org_01',
  warning:'light6a', glowgreen:'light_green', tube:'light2a', shaft:'concrete_grn_01', shaft_panel:'concrete_grn_08', service:'concrete_org_01', service_panel:'concrete_org_08',
  housing:'mtlwall_gry_01', worn:'conc_wall_06', lift:'elev_door_01', gray:'pipe_gray_01'},
 tfc:{elevator:'SIGN_ELEV',rack:'COMP9ABLU', bank:'COMP9CBLU', redbank:'COMP9DRED', lightcover:'+0~TNNL_LGT5', lab:'C1A1A_W4B', transducer:'COMP9BBLU', blue_gate:'DOOR_BLUE1', grille:'DOUBLE_CEIL1'},
 tfc2:{wood:'EASTWOOD01', flake:'IN_WALL22', tiles:'I_FLOOR2', stone:'OUT_CONCRETE1'}
}
for(const [file,items] of Object.entries(chosen)){
 const b=fs.readFileSync(src+'/'+file+'.wad'),u=i=>b.readUInt32LE(i)
 const n=u(4),t=u(8),offsets=new Map()
 if(str(b,0,4)!=='WAD3'||t+n*32>b.length)throw Error('Invalid WAD3: '+file)
 for(let i=0;i<n;i++){
  const p=t+32*i
  if(b[p+12]===67&&!b[p+13])offsets.set(str(b,p+16,16),u(p))
 }
 for(const [id,name] of Object.entries(items)){
  if(!offsets.has(name))throw Error('Missing texture: '+name)
  const o=offsets.get(name),w=u(o+16),h=u(o+20)
  const rgba=pal(b,o+u(o+24),o+u(o+36)+w*h/64+2,w,h)
  emit(id+'.png',png(w,h,rgba))
 }
 console.log(file,Object.keys(items).length,'textures')
}

const add=(a,b)=>a.map((v,i)=>v+b[i]), sub=(a,b)=>a.map((v,i)=>v-b[i])
const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d]
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0)
function mdl(name,part=0,output=name){
 const b=fs.readFileSync(src+'/'+name+'.mdl')
 const u=i=>b.readInt32LE(i),s=i=>b.readInt16LE(i),vec=i=>[0,4,8].map(j=>b.readFloatLE(i+j))
 if(str(b,0,4)!='IDST'||u(4)!=10||u(204)!=1)throw Error('expected studio v10')
 // Some GoldSrc MDLs store their textures and skin table in a sibling *T.mdl.
 const atlas=u(180)>0?b:fs.readFileSync(src+'/'+name+'t.mdl')
 const read=i=>atlas.readInt32LE(i)
 const bones=[]
 for(let j=0;j<u(140);j++){
  const a=u(144)+112*j, parent=bones[u(a+32)], pos=vec(a+64),[rx,ry,rz]=vec(a+76)
  function apply(v,normal){
   let [x,y,z]=v
   for(let angle of [rx,ry,rz]){
    let p=Math.cos(angle),q=Math.sin(angle)
    ;[x,y,z]=[y*p-z*q,y*q+z*p,x]
   }
   const p=normal?[x,y,z]:add([x,y,z],pos)
   return parent?parent(p,normal):p
  }
  bones.push(apply)
 }
 const glb={asset:{version:'2.0'},scene:0,scenes:[{nodes:[0]}],nodes:[{mesh:0,name:output}],meshes:[{primitives:[]}],buffers:[],bufferViews:[],accessors:[],materials:[],textures:[],images:[]}
 const parts=[],align=n=>(4-n%4)%4
 let size=0
 function append(buf){
  const idx=glb.bufferViews.length
  glb.bufferViews.push({buffer:0,byteOffset:size,byteLength:buf.length})
  parts.push(buf,Buffer.alloc(align(buf.length))); size+=buf.length+align(buf.length)
  return idx
 }
 const bounds=(a,fn)=>a[0].map((_,i)=>fn(...a.map(p=>p[i])))
 function attr(a){
  let data=Buffer.from(Float32Array.from(a.flat()).buffer)
  return glb.accessors.push({bufferView:append(data),componentType:5126,count:a.length,type:'VEC'+a[0].length,min:bounds(a,Math.min),max:bounds(a,Math.max)})-1
 }
 if(part>=u(u(208)+64))throw Error('Missing submodel: '+name)
 let m=u(u(208)+72)+part*112,groups=[],vertices=[]
 function transform(idx,norm){
  const p=vec(u(m+(norm?100:88))+12*idx)
  const bone=b[u(m+(norm?96:84))+idx]
  const [x,y,z]=bones[bone](p,norm)
  return [x,z,-y]
 }
 for(let j=0;j<u(m+72);j++){
  let mesh=u(m+76)+20*j,cursor=u(mesh+4)
  const id=atlas.readInt16LE(read(200)+2*u(mesh+8)),tx=read(184)+id*80
  if(name=='forklift'&&id>=8)continue // vehicle only, no driver
  const w=read(tx+68),h=read(tx+72),base=read(tx+76),mask=!!(read(tx+64)&64)
  const tex=png(w,h,pal(atlas,base,base+w*h,w,h,mask))
  const index=glb.images.push({bufferView:append(tex),mimeType:'image/png',name:output+'_'+id})-1
  glb.textures.push({source:index})
  glb.materials.push({doubleSided:true,alphaMode:mask?'MASK':'OPAQUE',pbrMetallicRoughness:{baseColorTexture:{index},metallicFactor:0,roughnessFactor:.8}})
  const group={index,pos:[],norm:[],uv:[]}
  while(s(cursor)){
   let count=s(cursor),run=[];cursor+=2
   for(let q=0;q<Math.abs(count);q++,cursor+=8){
    run.push([transform(s(cursor),false),transform(s(cursor+2),true),[s(cursor+4)/w,s(cursor+6)/h]])
    if(q<2)continue
    const tri=[run[count<0?0:q-2],run[q-1],run[q]]
    const [a,c,d]=tri.map(v=>v[0])
    if(dot(cross(sub(c,a),sub(d,a)),tri[0][1])<0)tri.reverse()
    for(let [v,n,uv] of tri){group.pos.push(v);vertices.push(v);group.norm.push(n);group.uv.push(uv)}
   }
  }
  if(group.pos.length)groups.push(group)
 }
 let lo=bounds(vertices,Math.min),hi=bounds(vertices,Math.max),center=add(lo,hi).map(v=>v/2)
 center[1]=lo[1]
 console.log(output,vertices.length/3,'tris',sub(hi,lo).map(v=>+(v*.0254).toFixed(3)))
 for(let g of groups)glb.meshes[0].primitives.push({material:g.index,attributes:{POSITION:attr(g.pos.map(p=>sub(p,center).map(v=>v*.0254))),NORMAL:attr(g.norm),TEXCOORD_0:attr(g.uv)}})
 glb.buffers.push({byteLength:size})
 const json=Buffer.from(JSON.stringify(glb)),padded=Buffer.concat([json,Buffer.alloc(align(json.length),32)])
 let word=i=>{let r=Buffer.alloc(4);r.writeUInt32LE(i);return r}
 emit(output+'.glb',Buffer.concat([Buffer.from('glTF'),word(2),word(28+padded.length+size),word(padded.length),Buffer.from('JSON'),padded,word(size),word(0x004e4942),...parts]))
}
for(let name of ['snow_tree','chair','filecabinet','forklift','plant_cactus','tool_box','w_pipe_wrench','stretcher','qmeal','can','w_medkit','w_battery','w_flashlight','tool_box_sm','w_isotopebox'])mdl(name)
// mil_crate contains fragments and supplies, not an assembled crate.
mdl('mil_crate',11,'canteen')
mdl('mil_crate',6,'ration')
mdl('mil_crate',15,'bedroll')






