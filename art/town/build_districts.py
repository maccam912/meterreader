"""Additional Blender districts. build_town.py supplies the vertex-painted house kit.

Named survey empties are exported with the art. Godot uses the same placements for
interaction, the paper map, address labels and collision proxies.
"""
import json

book = json.loads((ROOT / "data/route14.json").read_text())
accounts = {stop["id"]: stop for district in book["districts"] for stop in district["stops"]}


def meter_brush(ident, x, z, side):
    # The Parted shape bends the same wood and leaves that cover the glass.
    spruce = ident == "meter_406_pine"
    raspberry = ident == "meter_313_birch"
    b = Mesh("Brush_" + ident)

    def point(along, height, depth):
        return Vector((along, height, depth * side))

    def leaf(start, end, width, color):
        mid = start.lerp(end, .48)
        across = Vector((0, width * .56, width * side))
        crease = mid + Vector((0, width * .34, 0))
        b.face([start, mid - across, end, crease], color)
        b.face([start, crease, end, mid + across], tint(color, .83))

    if spruce:
        rod(b, (0, 0, 0), (.03, 1.96, 0), .052, "695d4b", 7, .013)
        # Needled fans hang from the laterals of the sapling.
        for i, (length, height) in enumerate([(-.52, .68), (.56, .80), (-.65, 1.18),
                                              (1.12, 1.42), (.97, 1.59), (-.49, 1.64),
                                              (.36, 1.82)]):
            start = point(.017, height, 0)
            end = start + point(length, -.12, .12 if i % 2 else -.055)
            rod(b, start, end, .027, "756b52", 6, .008)
            for j in range(1, 8):
                joint = start.lerp(end, j / 8)
                for f in (-1, 1):
                    tip = joint + point(length * .18, -.11, f * (.16 - .010*j))
                    rod(b, joint, tip, .010, "626953", 5, .003)
                    for k in range(5):
                        base = joint.lerp(tip, k / 5)
                        for dy in (-.035, .038):
                            needle = base + point(length*.06, dy, f*.046)
                            leaf(base, needle, .012, "4f6857" if dy > 0 else "405946")
    else:
        # Sumac has upright copper seed heads and paired leaflets. The berry
        # canes arch back down, with sparse broad leaves and bare thorny tips.
        for i, tip_x in enumerate([.32, .52, .75, .94, .61]):
            height = [1.46, 1.76, 1.58, 1.66, 1.40][i]
            start = point((i-2)*.071, .012, .022*(i%3))
            tip = point(tip_x, height, -.12 + .036*(i%3))
            joints = []
            for j in range(5):
                t = j / 4
                pos = start.lerp(tip, t)
                pos.x -= .14 * math.sin(math.pi*t)
                pos.y += (.24 if raspberry else .055) * math.sin(math.pi*t)
                joints.append(pos)
                if j:
                    rod(b, joints[j-1], pos, .026-.003*j,
                        "85664d" if raspberry else "7c644b", 6, .023-.003*j)
            for j in range(3):
                f = 1 if (i+j)%2 else -1
                fork = joints[2+j//2].lerp(joints[3+j//2], .20+.35*(j%2))
                end = fork + point(f*(.21+.027*j), .14+.023*i, .073*f)
                rod(b, fork, end, .011, "846d4e", 5, .004)
                for k in range(2 if raspberry else 4):
                    base = fork.lerp(end, .27+k*.17)
                    for hand in (-1, 1):
                        blade = base + point(.052*f, hand*.062, hand*.053)
                        leaf(base, blade, .030 if raspberry else .019,
                             ("95814e", "997449", "ac7547")[(i+j+k)%3])
            if not raspberry and i in (1, 3):
                rod(b, tip, tip+point(.013,.10,0), .034, "92563f", 7, .009)

    obj = b.finish()
    root_offset = .85 if spruce else .57
    obj.location = to_blender((x - root_offset, 0, z + side*.16))
    obj.shape_key_add(name="Basis")
    parted = obj.shape_key_add(name="Parted")
    for vertex in parted.data:
        along, depth, height = vertex.co
        if spruce:
            # Flex the projecting boughs down from their junction with the trunk.
            weight = min(1.0, max(0.0, (along-.06)/.90))
            vertex.co.z -= .74 * weight**1.5
            vertex.co.y -= side*.14 * weight
        else:
            # Little displacement at the root, a broad sweep near the glass.
            angle = .92 * min(1.0, height/1.60)
            vertex.co.x = along*math.cos(angle) - height*math.sin(angle)
            vertex.co.z = along*math.sin(angle) + height*math.cos(angle)


def meter_snow(ident, x, z, side, ground_y):
    snow = Mesh("Snow_" + ident)
    clumps = []
    # A bank over the glass, made of loose pieces that can fall independently.
    for i, (dx, y, width, height) in enumerate([
        (-.110,1.59,.125,.092), (.025,1.61,.143,.096), (.140,1.58,.105,.084),
        (-.055,1.53,.115,.075), (.075,1.52,.09,.066), (-.15,1.49,.048,.039),
        (.115,1.47,.037,.034),
    ]):
        first = len(snow.vertices)
        depth = side * (.028 + (i % 3)*.012)
        rock(snow,dx,y,depth,width,height,.049,("dce2de","cdd8d6","e4e8e3")[i%3])
        clumps.append((range(first,len(snow.vertices)), Vector(to_blender((dx,y,depth)))))
        if i == 0:
            # Keep the subsequent neighborhood generation on its original seed sequence.
            next_layout_state = rng.getstate()
    rng.setstate(next_layout_state)
    obj = snow.finish()
    obj.location = to_blender((x,0,z))
    obj.shape_key_add(name="Basis")
    swept = obj.shape_key_add(name="Swept")
    settled = obj.shape_key_add(name="Settled")
    for i, (indices, center) in enumerate(clumps):
        edge = Vector(to_blender((.19 + i*.023, 1.51 - i*.008, side*(.11 + i*.016))))
        bottom = min(snow.vertices[j][2] - center.z for j in indices) * .38
        ground = Vector(to_blender((.15 + (i%4)*.065, ground_y - bottom, side*(.23 + i*.058))))
        for j in indices:
            delta = Vector(snow.vertices[j]) - center
            swept.data[j].co = edge + Vector((delta.x*.7, delta.y*1.14, delta.z*.88))
            settled.data[j].co = ground + Vector((delta.x*1.16, delta.y*1.42, delta.z*.38))


def equipment(builder, ward, ident, x, z, w, d, front, back):
    # Meters on the rear elevation can be reached from the shared service path.
    side = -front if back else front
    mx = x + w * .42
    mz = z + side * (d * .5 + .20)
    account = accounts[ident]
    kind = account["kind"]
    # Three individually detailed meters use their original mounting offsets.
    mounts = {"meter_elm": (2.5,.22), "meter_dog": (2.8,.22), "meter_oak": (2.5,.23)}
    if ident in mounts:
        dx, stand_off = mounts[ident]
        mx, mz = x+dx, z+side*(d*.5+stand_off)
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
    if account.get("access") == "knock":
        wall_z = z + side*d*.5
        door_x = x-w*.12
        if back:
            # Lindqvist's kitchen opens into the service yard beside her cupboard.
            door_x = x+w*.04
            box(builder,door_x,1.22,wall_z+side*.065,1.10,2.16,.13,"d3c7ac")
            box(builder,door_x,1.21,wall_z+side*.14,.93,1.99,.07,"5c695b")
            box(builder,door_x,1.70,wall_z+side*.184,.69,.65,.020,"4c5951")
            box(builder,door_x,1.70,wall_z+side*.197,.60,.57,.015,"b6aa85")
            for height in (1.63,1.81):
                box(builder,door_x,height,wall_z+side*.21,.60,.028,.02,"697565")
            rod(builder,(door_x+.33,1.14,wall_z+side*.18),
                (door_x+.33,1.14,wall_z+side*.26),.049,"b29a66",8)
            box(builder,door_x,.055,wall_z+side*.44,1.24,.11,.70,"9b9180")
        survey("Knock_"+ident, door_x,1.45,wall_z+side*.25,side)
    if account.get("access") == "brush":
        meter_brush(ident, mx, mz + side*.23, side)
    elif "access" in account or (ward=="mill" and kind in ("dial","dial5")):
        access=account.get("access","snow")
        front_z=mz+side*.23
        if access == "snow":
            meter_snow(ident, mx, front_z, side, .0405 if back else -.05)
        else:
            cupboard=access=="knock"
            col="928674" if cupboard else "a4aaa0"
            hinge_y = 1.49 + (.35 if cupboard else .24)
            mask=Mesh("Cover_"+ident, (mx, hinge_y, front_z))
            box(mask,mx,1.49,front_z,.64 if cupboard else .52,.71 if cupboard else .49,.063,col)
            box(builder,mx,hinge_y,front_z,.66 if cupboard else .54,.05,.15,"6d796d")
            box(mask,mx+.16,1.39,front_z+side*.054,.09,.044,.07,"706b59")
            mask.finish()
    survey("Read_" + ward + "_" + ident, mx, 1.49, mz + .155 * side, side)


ashby_equipment = Mesh("Ashby book six services")
for stop in next(ward["stops"] for ward in book["districts"] if ward["id"] == "ashby"):
    number, street = stop["address"].split()
    site = house_sites[(int(number), street.title())]
    equipment(ashby_equipment, "ashby", stop["id"], *site, back=stop["side"]=="BK")
ashby_equipment.finish()

# The wet sumac at the unlisted post bends away from the face on Tuesday.
meter_brush("service_drop", -3, -16.24, 1)

roads = Mesh("Mill and Spur service alleys")
for x1,x2,z,width in [(-39,18,-75,2.75),(56,126,-9,2.5)]:
    gravel_lane(roads,(x1,z),(x2,z),width,"a49a83")
    for i in range(220):
        px=rng.uniform(x1,x2); pz=z+rng.uniform(-width/2,width/2)
        if public_edge(px,pz)[0] > .05:
            roads.face([(px-.041,.028,pz),(px,.028,pz+.035),(px+.048,.028,pz)],"877f6e")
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
              floors,has_porch,True, "z" if (i%3==1) == (ward=="mill") else "x", address=(num,street.title()))
        obstacle(street+str(num),x,2,z,w+.06,4,d+.06)
        if has_porch:
            obstacle(street+"porch"+str(num),x-w*.12,.23,z+front*(d*.5+.71),3.12,.46,1.40)
        ident = f"meter_{num}_{street}"
        equipment(yard,ward,ident,x,z,w,d,front,num in backs)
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
        tx=x-w*.5-2.10; tz=z+front*(d*.5+1.35)
        if i%2==0:
            # The Mill Court corner and Depot's narrow paired lots have smaller trees.
            height = 4.55 if num in (202,509) else 5.5+.62*i
            yard_tree(yard,tx,tz+(.85 if num==202 else 0),height,ward=="mill" and i==2,i==0)
        if i%2==1:
            px=x+w*.5+1.2
            pole_z=z+front*(d*.5-1.05)
            px,pole_z = verge_point(px,pole_z,.32)
            pole(yard,px,pole_z,6.8)
            wire(yard,(px,6.5,pole_z),(x+w*.47,3.2,z+front*(d*.5)),.28)
    block.finish()
    yard.finish()

land = Mesh("Brick pumphouse and mill yard")
# Tall brick stack with corbel bands and a whitewashed crown.
box(land,-48.2,2.4,-74,9.2,4.8,8.3,"9b7563")
roof(land,-48.2,4.8,-74,9.8,8.9,1.2,"646861","x")
for row in range(15):
    y=.26+.30*row
    box(land,-48.2,y,-69.83,9.15,.025,.036,"8a6d5d")
for x in [-51.4,-49.8,-46.5,-45.0]:
    window(land,x,2.60,-69.81,1.0,2.25,1,"b9b198",False,False)
box(land,-48.2,1.26,-69.79,1.65,2.52,.15,"556a62")
rod(land,(-48,0,-81.3),(-48,14.5,-81.3),1.05,"956d58",12,.68)
for y in [2.1,6.7,10.9,13.6,14.42]:
    rod(land,(-48,y,-81.3),(-48,y+.18,-81.3),1.08-y*.023,"b7a185",12)
for x in [-52,-49]:
    rod(land,(x,.44,-66.8),(x,.44,-63.4),.34,"767d74",12)
    for z in [-66.2,-64.2]:
        rod(land,(x,.44,z),(x,.44,z+.09),.40,"939588",12)
obstacle("pumpmill",-48.2,2.4,-74,9.2,4.8,8.3)
obstacle("millstack",-48,7,-81.3,1.9,14,1.9)
box(land,-48.2,4.04,-69.74,6.05,.86,.12,"cac6af")
survey("Letter_PumpHouse",-48.2,4.03,-69.664)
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
for x, z, along, cross in [
    (13.2,-54.0,"Mill St","11th St"), (13.35,-86.5,"Birch St","11th St"),
    (60.8,3.9,"Pine St","Spur Rd"), (60.8,-26.5,"Depot Rd","Spur Rd"),
    (23.6,30.7,"Garden St","11th St"), (120.6,7.5,"Pine St","Railway Ave"),
]:
    intersection_sign(signs,x,z,along,cross)
for key,x,z in [("MillFlats",21.6,-53.9),("OakStreet",14.3,-55.1),
                ("SpurEnd",56.9,13.1),("ElmStreet",62.2,13.1)]:
    x,z = verge_point(x,z,1.16)
    obstacle("DirectionBoard_"+key,x,.89,z,2.20,1.78,.12)
    for t in (-.73,.73):
        box(signs,x+t,.77,z,.12,1.54,.12,"847963")
    box(signs,x,1.50,z,2.2,.55,.12,"475e50")
    survey("Board_"+key,x,1.50,z+.066)
signs.finish()

# The trail belongs to the previous reader. It follows the fourth morning's
# service order through Mill Flats and continues across the tracks into 1117.
snowtrail=Mesh("MorningTreads")
trail=[(9,-55.7),(-31,-55.7)]
for street,addresses,xs,zs,front in [(r[1],r[2],r[3],r[4],r[5]) for r in rows if r[0]=="mill"]:
    curb=-60.7 if street=="mill" else -89.9
    for i,(n,x,z) in enumerate(zip(addresses,xs,zs)):
        mx=x+2.65
        approach=z+front*4.65
        if n in backs:
            trail.extend([(x+4.25,curb),(x+4.25,z-front*4.55),(mx,z-front*4.55),(x+4.25,z-front*4.55),(x+4.25,curb)])
        else:
            trail.extend([(mx,curb),(mx,approach),(mx,curb)])
    if street=="mill":
        trail.extend([(14.9,curb),(14.9,-89.9)])
trail.extend([(-36,-89.9),(-36,-58.5),(-38,-56),(16,-55),(16,-39),(15,-32),(13,-13),(-3,-13),(-3,-19)])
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

padlock=Mesh("TrapPadlock",(-2.98,.38,-19.12))
box(padlock,-2.98,.265,-19.12,.112,.12,.076,"bab295")
for off in (-.039,.039):
    rod(padlock,(-2.98+off,.31,-19.12),(-2.98+off,.38,-19.12),.013,"a4a89b",6)
rod(padlock,(-3.019,.38,-19.12),(-2.941,.38,-19.12),.013,"a4a89b",6)
padlock.finish()

# The yard plantings are added last so their silhouettes can follow the surveyed lots.
runpy.run_path(str(ROOT / "art/town/build_plantings.py"), init_globals=globals())
west_context = runpy.run_path(str(ROOT / "art/town/build_west.py"), init_globals=globals())
runpy.run_path(str(ROOT / "art/town/build_outskirts.py"),
               init_globals={**globals(), "build_street_lot":west_context["build_street_lot"]})
