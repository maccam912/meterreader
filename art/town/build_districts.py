"""Additional Blender districts. build_town.py supplies the vertex-painted house kit.

Named survey empties are exported with the art. Godot uses the same placements for
interaction, the paper map, address labels and collision proxies.
"""
import json

book = json.loads((ROOT / "data/route14.json").read_text())
accounts = {stop["id"]: stop for district in book["districts"] for stop in district["stops"]}


def survey(name, x, y, z, side=1, dimensions=None):
    marker = bpy.data.objects.new(name, None)
    scene.collection.objects.link(marker)
    marker.location = to_blender((x, y, z))
    marker.rotation_euler.z = 0 if side > 0 else math.pi
    marker.empty_display_size = .15
    if dimensions:
        w, h, d = dimensions
        marker.scale = (w, d, h)
    return marker


def obstacle(name, x, y, z, w, h, d):
    survey("Solid_" + name, x, y, z, dimensions=(w, h, d))


def equipment(builder, ward, ident, number, x, z, w, d, front, back=False, existing=False, porch=True):
    # Meters on the rear elevation can be reached from the shared service path.
    side = -front if back else front
    mx = x + w * .42
    mz = z + side * (d * .5 + .20)
    account = accounts[ident]
    kind = account["kind"]
    if existing:
        # Preserve the foreground kit's individually modelled enclosures.
        mx, mz = {"meter_elm": (-7.5,.71), "meter_dog": (7.8,.71), "meter_oak": (7.5,-26.79)}[ident]
    else:
        if account.get("utility") == "gas":
            # Cast regulator, diaphragm case, unions and return elbow.
            box(builder,mx,.95,mz,.64,.55,.31,"858e82")
            for dx in (-.30,.30):
                rod(builder,(mx+dx,.22,mz),(mx+dx,1.22,mz),.049,"848f83",8)
                rod(builder,(mx+dx,1.03,mz),(mx+dx,1.10,mz),.071,"717b71",6)
            box(builder,mx,1.40,mz,.49,.34,.23,"778477")
            box(builder,mx,1.46,mz+side*.132,.39,.17,.038,"d4d3b8")
            for k in range(4):
                xx=mx+(k-1.5)*.084
                rod(builder,(xx,1.47,mz+side*.149),(xx,1.47,mz+side*.163),.035,"647067",9)
                rod(builder,(xx,1.47,mz+side*.164),(xx+.012,1.49,mz+side*.166),.008,"d1d2ba",4)
        else:
            meter(builder, mx, 1.45, mz, side, kind, int(account.get("digits",4)))
    if "access" in account or (ward=="mill" and kind in ("dial","dial5")):
        access=account.get("access","snow")
        mask=Mesh(("Snow_" if access=="snow" else "Cover_")+ident)
        front_z=mz+side*.23
        if access == "brush":
            for cane in range(8):
                root=Vector((mx+(cane-3.5)*.083,.05,front_z+side*.15))
                tip=Vector((mx+(cane-3.5)*.066+rng.uniform(-.12,.12),rng.uniform(1.49,1.85),front_z))
                rod(mask,root,tip,.013,"72644a",5,.006)
                twig=tip.lerp(root,.20)
                end=twig+Vector((.15 if cane%2 else -.17,.18,side*.06))
                rod(mask,twig,end,.008,"796b4f",4)
                for i in range(3):
                    p=twig.lerp(end,(i+1)/4)
                    rock(mask,*p,.04,.029,.023,"9f7c50")
        elif access == "snow":
            rock(mask,mx,1.59,front_z,.23,.128,.054,"dce2de")
        else:
            cupboard=access=="knock"
            col="928674" if cupboard else "a4aaa0"
            # Service cupboards and sheet-metal rain shields hinge at the top.
            box(mask,mx,1.49,front_z,.64 if cupboard else .52,.71 if cupboard else .49,.063,col)
            box(mask,mx,1.49+(.35 if cupboard else .24),front_z,.66 if cupboard else .54,.05,.15,"6d796d")
            box(mask,mx+.16,1.39,front_z+side*.054,.09,.044,.07,"706b59")
        mask.finish()
    survey("Read_" + ward + "_" + ident, mx, 1.49, mz + .155 * side, side)
    if number in (1203, 1207, 1115, 1119):
        return
    px = x - w * .12
    pz = z + front * (d * .5 + (1.62 if porch else .13))
    py = 2.43 if porch else 2.63
    box(builder, px, py, pz, .85, .29, .10, "e3d7b8")
    survey("Plate_" + str(number), px, py, pz + .055 * front, front)


ashby_equipment = Mesh("Ashby book six services")
for number, street, x, z, w, d, front, back, special in [
    (1203,"elm",-10,-2.72,6.85,6.42,1,False,"meter_elm"),
    (1207,"elm",5,-2.72,7.08,6.42,1,False,"meter_dog"),
    (1211,"elm",10.2,19.1,6.9,7.6,-1,False,""),
    (1213,"elm",-2.1,19,7.3,6.8,-1,True,""),
    (1215,"elm",-16,18,6.8,6.6,-1,False,""),
    (1105,"oak",43,-24,7.2,6.7,-1,False,""),
    (1109,"oak",29,-24,7,7,-1,False,""),
    (1115,"oak",5,-23.25,7,6.62,-1,False,"meter_oak"),
    (1119,"oak",-11,-23.1,6.9,6.94,-1,False,""),
    (1123,"oak",-25,-23.7,7.4,6,-1,True,""),
]:
    ident = special or f"meter_{number}_{street}"
    equipment(ashby_equipment,"ashby",ident,number,x,z,w,d,front,back,bool(special))
ashby_equipment.finish()


def road_strip(b, start, end, width, sidewalk=True):
    p = Vector((start[0],0,start[1]))
    q = Vector((end[0],0,end[1]))
    along = (q-p).normalized()
    cross = Vector((-along.z,0,along.x))
    def strip(offset, spread, y, col):
        a = cross * (offset-spread*.5)
        c = cross * (offset+spread*.5)
        up = Vector((0,y,0))
        b.face([p+a+up,q+a+up,q+c+up,p+c+up], col)
    strip(0,width,.093,"666c69")
    for side in (-1,1):
        strip(side*(width/2+.11),.22,.105,"a49f8e")
        if sidewalk:
            strip(side*(width/2+.83),1.32,.115,"b3ad9b")
            for n in range(1,int((q-p).length/2)):
                base = p + along * (n*2) + cross * side * (width/2+.83) + Vector((0,.121,0))
                u = cross*.65
                v = along*.012
                b.face([base-u-v,base+u-v,base+u+v,base-u+v], "958f7e")


roads = Mesh("Mill Flats and Spur End streets")
for a,b,w in [
    ((-46,-61),(25,-61),5.6), ((-41,-90),(25,-90),4.7),
    ((-40,-90),(-40,-61),4.5), ((18,-95),(18,-74),5.9),
    ((56,9),(101,9),5.8), ((101,9),(113,13),5.8), ((113,13),(126,13),5.8),
    ((56,-32),(62,-27),5.4), ((62,-27),(126,-27),5.4),
    ((56,-32),(56,9),4.6), ((126,-27),(126,13),4.6)
]:
    road_strip(roads,a,b,w)
for x,z,w,d in [(-10,-75,61,2.75),(91,-9,68,2.5)]:
    box(roads,x,.012,z,w,.044,d,"a49a83")
    for i in range(220):
        px=x+rng.uniform(-w/2,w/2); pz=z+rng.uniform(-d/2,d/2)
        roads.face([(px-.041,.036,pz),(px,.036,pz+.035),(px+.048,.036,pz)],"877f6e")
# Timber boards at the 11th Street grade crossing make the route to Mill visible.
for z in [-53.4,-52.94,-52.25,-51.78,-51.31,-50.82,-50.36]:
    box(roads,18,.133,z,6.80,.064,.39,"8b8170")
roads.finish()

# Ordered left-to-right at Mill, then right-to-left on the return leg at Birch.
# The old railway cottages at Spur End follow a small dogleg in Pine Street.
rows = [
    ("mill","mill", [202,206,210,214,218],[-31,-21,-11,-.8,9.4],[-69,-68.3,-68.6,-67.8,-68.4],1),
    ("mill","birch",[301,305,309,313,317],[9,0,-10.8,-21,-31],[-82.5,-82.8,-82.3,-83,-82.6],-1),
    ("spur","pine",[402,406,410,414,418],[67,79,91,104,116],[-1,-.6,-1.6,-.2,2.8],1),
    ("spur","depot",[501,505,509,513,517],[116,104,92,80,68],[-18.4,-18.2,-18.8,-18,-18.5],-1),
]
hoods = {"mill":("9a9f87","a2a995","b68d73","b0a28a","a4a990"),
         "spur":("b8aa8d","9fa7a5","b8b3a7","a79078","b1b395")}
roof_paint = ("655c4f","62695c","84644e","646967","735b51")
backs = {1213,1123,206,218,313,406,509,517}
# Book-style fleet number tags appear on the brass band of each glass service.
for ward, street, numbers, xs, zs, front in rows:
    block = Mesh(street.title()+" Street houses")
    yard = Mesh(street.title()+" Street yard and utilities")
    for i,(num,x,z) in enumerate(zip(numbers,xs,zs)):
        w = (6.05 if ward=="mill" else 7.1) + (i%3)*.3
        d = (5.6 if ward=="mill" else 6.7) + .31*(i%2)
        floors = 2 if (i+int(front<0))%3 == 0 else 1
        has_porch = (i+int(front<0))%4 != 2
        house(block,x,z,w,d,hoods[ward][(i+int(front<0))%5],"ddd0b1",roof_paint[i],front,
              floors,has_porch,True, "z" if (i%3==1) == (ward=="mill") else "x")
        obstacle(street+str(num),x,2,z,w+.06,4,d+.06)
        if has_porch:
            obstacle(street+"porch"+str(num),x-w*.12,.23,z+front*(d*.5+.71),3.12,.46,1.40)
        ident = f"meter_{num}_{street}"
        equipment(yard,ward,ident,num,x,z,w,d,front,num in backs,porch=has_porch)
        # Distinctive stoops, yard lamps, ash cans, and worn paths from the alley.
        mail_z=z+front*(d*.5+2.1)
        mailbox(yard,x-w*.55,mail_z,("7e5144","4f695c","7e8580","aca898","50675b")[i])
        for j in range(2 if num in backs else 1):
            cx=x-w*.37+j*.55; cz=z-front*(d*.5+.44)
            rod(yard,(cx,0,cz),(cx,.74,cz),.223,"717a71",9)
            rod(yard,(cx,.74,cz),(cx,.81,cz),.248,"969b8e",9,.22)
        # Short garden-wall runs never close off a house or its back-door shortcut.
        if i in (0,3):
            side_x=x-w*.5-.85
            fence(yard,side_x,z-2.9,side_x,z+3.1, .82, "board" if ward=="mill" else "wire","8c8a72")
            obstacle(street+"fence"+str(num),side_x,.40,z+.1,.14,.82,6)
        if num in backs:
            box(yard,x+w*.42,.018,z-front*(d*.5+1.75),.96,.045,3.5,"a39d82")
        if ward=="spur" and i in (0,2,4):
            # Deep eaves on the railway worker cottages, with exposed rafter tails.
            for j in range(6):
                box(yard,x-w*.46+j*w*.18,2.88,z+front*(d*.5+.10),.11,.15,.48,"7d7865")
        # Remove ambiguity at the crossing by leaving the footway beside each pole clear.
        tx=x-w*.5-.67; tz=mail_z-front*.95
        if i%2==0:
            tree(yard,tx,tz,5.5+.62*i,ward=="mill" and i==2,i==0)
            obstacle(street+"tree"+str(num),tx,1.3,tz,.28,2.6,.28)
        if i%2==1:
            px=x+w*.5+1.2
            pole(yard,px,mail_z,6.8)
            wire(yard,(px,6.5,mail_z),(x+w*.47,3.2,z+front*(d*.5)),.28)
            obstacle(street+"pole"+str(num),px,1.5,mail_z,.19,3,.19)
    block.finish()
    yard.finish()

land = Mesh("Brick pumphouse and mill yard")
# Tall brick stack with corbel bands and a whitewashed crown.
box(land,-47,2.4,-74,9.2,4.8,8.3,"9b7563")
roof(land,-47,4.8,-74,9.8,8.9,1.2,"646861","x")
for row in range(15):
    y=.26+.30*row
    box(land,-47,y,-69.83,9.15,.025,.036,"8a6d5d")
for x in [-50.2,-48.6,-45.3,-43.8]:
    window(land,x,2.60,-69.81,1.0,2.25,1,"b9b198",False,False)
box(land,-47,1.26,-69.79,1.65,2.52,.15,"556a62")
rod(land,(-48,0,-81.3),(-48,14.5,-81.3),1.05,"956d58",12,.68)
for y in [2.1,6.7,10.9,13.6,14.42]:
    rod(land,(-48,y,-81.3),(-48,y+.18,-81.3),1.08-y*.023,"b7a185",12)
for x in [-52,-49]:
    rod(land,(x,.44,-66.8),(x,.44,-63.4),.34,"767d74",12)
    for z in [-66.2,-64.2]:
        rod(land,(x,.44,z),(x,.44,z+.09),.40,"939588",12)
obstacle("pumpmill",-47,2.4,-74,9.2,4.8,8.3)
obstacle("millstack",-48,7,-81.3,1.9,14,1.9)
box(land,-47,4.04,-69.74,6.05,.86,.12,"cac6af")
survey("Letter_PumpHouse",-47,4.03,-69.664)
land.finish()

depot = Mesh("Spur End freight platform and station")
# Timber loading platform, baggage shutters, lean-to canopy and semaphore.
box(depot,97,.75,-37.6,21,.95,4.3,"786e59")
for i in range(49):
    box(depot,86.9+i*.419,1.245,-37.6,.4,.07,4.36,("9a8c72","96886d","a49375")[i%3])
box(depot,97,2.55,-38.2,13,2.65,2.82,"c1b393")
roof(depot,97,4.0,-37.72,18.5,5.8,1.26,"69594e","x")
for x in [89.3,93.5,100.5,104.7]:
    box(depot,x,2.60,-35.58,.14,2.72,.14,"8a765f")
    for f in (-1,1):
        rod(depot,(x,3.28,-35.58),(x+f*.58,3.89,-35.58),.07,"8a765f",4)
for x in [93,101]:
    box(depot,x,2.39,-36.74,2.15,2.20,.09,"747f6e")
    for i in range(8):
        box(depot,x-.96+i*.27,2.39,-36.68,.025,2.13,.021,"627362")
box(depot,97,3.19,-36.71,3.5,.70,.11,"e5dab8")
survey("Letter_Freight",97,3.17,-36.635)
for z in [-40.4,-41.8]:
    box(depot,92,.17,z,57,.14,.10,"766655")
for i in range(70):
    box(depot,63+i*.8,.08,-41.1,.21,.15,2.15,"695c50")
rod(depot,(112,0,-39.8),(112,7.1,-39.8),.095,"a6a993",8)
box(depot,112.62,6.44,-39.81,1.48,.26,.12,"9f5946")
box(depot,113.08,6.44,-39.73,.14,.25,.05,"d5d0b2")
obstacle("freightplatform",97,.66,-37.6,21,1.32,4.3)
depot.finish()

# Road-name signs and short wayfinding boards face the connecting road.
signs = Mesh("Road plates and district direction boards")
for key, x, z, line, crossline in [
    ("Mill",14.25,-57.1,"Mill","11th"), ("Birch",14.1,-86.4,"Birch","11th"),
    ("Pine",59.5,5.4,"Pine","Spur"), ("Depot",59.4,-26.2,"Depot","Spur")
]:
    signpost(signs,x,z)
    survey("Street_"+line,x,2.61,z+.045)
    survey("Cross_"+crossline+"_"+key,x+.045,2.92,z)
for key,x,z in [("MillFlats",21.6,-53.9),("OakStreet",14.3,-55.1),
                ("SpurEnd",56.9,13.1),("ElmStreet",62.2,13.1)]:
    for t in (-.73,.73):
        box(signs,x+t,.77,z,.12,1.54,.12,"847963")
    box(signs,x,1.50,z,2.2,.55,.12,"475e50")
    survey("Board_"+key,x,1.50,z+.066)
signs.finish()

# The trail belongs to the previous reader. It follows the fourth morning's
# service order through Mill Flats and continues across the tracks into 1117.
snowtrail=Mesh("MorningTreads")
trail=[(9,-58.2),(-31,-58.2)]
for street,addresses,xs,zs,front in [(r[1],r[2],r[3],r[4],r[5]) for r in rows if r[0]=="mill"]:
    curb=-63.2 if street=="mill" else -87.9
    for i,(n,x,z) in enumerate(zip(addresses,xs,zs)):
        mx=x+2.65
        approach=z+front*4.65
        if n in backs:
            trail.extend([(x+4.25,curb),(x+4.25,z-front*4.55),(mx,z-front*4.55),(x+4.25,z-front*4.55),(x+4.25,curb)])
        else:
            trail.extend([(mx,curb),(mx,approach),(mx,curb)])
    if street=="mill":
        trail.extend([(14.9,curb),(14.9,-87.9)])
trail.extend([(-37,-87.9),(-37,-61),(-38,-56),(16,-55),(16,-39),(15,-32),(13,-13),(-3,-13),(-3,-19)])
boot_outline=[(-.078,-.13),(-.086,-.055),(-.069,.082),(-.045,.14),(.041,.14),(.079,.082),(.083,-.052),(.069,-.13)]
step_count=0
for (ax,az),(bx,bz) in zip(trail,trail[1:]):
    leg=Vector((bx-ax,bz-az)); length=leg.length
    if length<.1:
        continue
    leg.normalize(); normal=Vector((-leg.y,leg.x))
    count=max(1,int(length/.77))
    for step_no in range(count):
        sgn=1 if step_count%2 else -1; step_count+=1
        mid=Vector((ax,az))+leg*((step_no+.55)*length/count)+normal*sgn*.094
        high=.222 if -53.7<mid.y<-50.0 else .141
        def pt(u,v,yy):
            p=mid+normal*(u*sgn)+leg*v
            return (p.x,yy,p.y)
        snowtrail.face([pt(u,v,high) for u,v in boot_outline],"808c8b")
        for v in [-.084,-.037,.012,.066,.108]:
            snowtrail.face([pt(u,y,high+.003) for u,y in [(-.048,v),(.048,v+.006),(.043,v+.021),(-.04,v+.018)]],"a3aead")
snowtrail.finish()
# Floorboards and the next hatch sit below each reveal. The floor is open in
# the middle, so the player can look down through the successive sets of joists.
dirt=Mesh("UndisturbedLot")
box(dirt,-3,-.017,-19.65,1.43,.04,1.37,"898562")
for k in range(15):
    rock(dirt,-3+rng.uniform(-.59,.59),.009,-19.65+rng.uniform(-.54,.54),
         .047,.014,.04,"958658")
dirt.finish()
for level in (1,2,3):
    detail=Mesh("BelowLift"+str(level))
    scale=(1,.76,.53)[level-1]
    y=(-.31,-.70,-1.13)[level-1]
    z=-19.65
    for side in (-1,1):
        box(detail,-3+side*.54*scale,y,z,.17*scale,.12*scale,1.24*scale,"9a876b")
        box(detail,-3,y,z+side*.49*scale,1.17*scale,.12*scale,.19*scale,"8e795e")
        for i in range(3):
            box(detail,-3+side*.54*scale,y+.061*scale,z+(i-1)*.35*scale,
                .13*scale,.006,.019*scale,"79654e")
    # A brass register screwed to a floor joist faces the opening overhead.
    box(detail,-3+.54*scale,y+.08*scale,z,.18*scale,.054,.29*scale,"aaa997")
    for n in range(4):
        rod(detail,(-3+(.49+n*.036)*scale,y+.11*scale,z),
            (-3+(.49+n*.036)*scale,y+.13*scale,z),.014*scale,"4d554d",7)
    if level==3:
        box(detail,-3,y-.25,z,.83*scale,.03,.82*scale,"2e3930")
    detail.finish()
    if level<3:
        pivot=(-3,y+.05,z-.38*scale)
        cover=Mesh("InnerHatch"+str(level),pivot)
        for i in range(5):
            box(cover,-3+(i-2)*.174*scale,y+.055,z,.17*scale,.075*scale,.80*scale,
                tint("948267",1-i*.031))
        box(cover,-3,y+.106,z+.24*scale,.19*scale,.033,.047,"77776a")
        cover.finish()

padlock=Mesh("TrapPadlock")
box(padlock,-2.98,.265,-19.12,.112,.12,.076,"bab295")
for off in (-.039,.039):
    rod(padlock,(-2.98+off,.31,-19.12),(-2.98+off,.38,-19.12),.013,"a4a89b",6)
rod(padlock,(-3.019,.38,-19.12),(-2.941,.38,-19.12),.013,"a4a89b",6)
padlock.finish()
