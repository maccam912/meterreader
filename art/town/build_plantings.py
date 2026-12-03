"""Late-November yard plantings, built with the town's vertex-painted Blender kit."""
import math
import random

garden_rng = random.Random(1857)


def leaf(mesh, start, tip, width, color):
    """Two folded halves catch light even when the leaf is turning edge-on."""
    base, end = Vector(start), Vector(tip)
    delta = end - base
    across = Vector((-delta.z, 0, delta.x)).normalized() * width
    mid = base + delta * .51
    keel = mid + Vector((0, -.32 * width, 0))
    for edge, shade in [(mid - across, .86), (mid + across, 1.06)]:
        mesh.face([base, edge, keel], tint(color, shade))
        mesh.face([keel, edge, end], tint(color, shade))


def mulch(mesh, x, z, rx, rz):
    # Outside the four original lawns the turf sits five centimetres lower.
    lawn = any(abs(x - cx) < w/2 and abs(z - cz) < d/2 for cx, cz, w, d in
               [(-10,-3,13.3,14), (5,-3,13.7,14), (-11,-22,13,13), (5,-22,13,13)])
    y = .003 if lawn else -.045
    ring = []
    for i in range(13):
        a = math.tau * i / 13
        r = garden_rng.uniform(.88, 1.05)
        ring.append((x + math.cos(a)*rx*r, y, z + math.sin(a)*rz*r))
    for a, b in zip(ring, ring[1:] + ring[:1]):
        mesh.face([(x, y+.002, z), b, a], garden_rng.choice(["776c50","7e7154","796d50"]))
    for _ in range(17):
        a = garden_rng.uniform(0, math.tau)
        r = garden_rng.uniform(.20, .92)
        xx, zz = x + math.cos(a)*rx*r, z + math.sin(a)*rz*r
        yaw = garden_rng.uniform(0, math.tau)
        leaf(mesh, (xx, y+.015, zz),
             (xx+.14*math.cos(yaw), y+.029, zz+.14*math.sin(yaw)), .032,
             garden_rng.choice(["aa8153","957548","aa8b5b","886a49"]))


def woody_patch(mesh, x, z, height, radius, kind):
    """Forking sumac, arching berry canes and broad, low blue-green juniper."""
    phase = garden_rng.uniform(0, math.tau)
    for i in range(6):
        a = phase + i * math.tau / 6
        outward = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-outward.z, 0, outward.x))
        h = height * garden_rng.uniform(.66, 1.04)
        root = Vector((x, -.05, z)) + outward * (.12 * radius)
        shoulder = root + outward * (.34 * radius) + Vector((0, h*.57, 0))
        tip = root + outward * (.80 * radius) + Vector((0, h, 0))
        bark = "866347" if kind == "sumac" else "785d49"
        if kind == "juniper":
            tip.y *= .66
            rod(mesh, root, shoulder, .043, "736c54", 5, .022)
            for j in (-1, 0, 1):
                fork = tip + side * (j * radius * .25)
                base = shoulder.lerp(root, .42)
                # Overlapping flat fans form the spreading scale-leaf sprays.
                for k in range(3):
                    foot = base.lerp(fork, k*.23)
                    width = radius * (.28 - k*.032)
                    end = fork + outward * (k*.045)
                    crest = foot + (end-foot)*.39 + Vector((0,.094,0))
                    col = garden_rng.choice(["536452","63745b","627864","6e7d64"])
                    mesh.face([foot-side*width, end, crest, foot], col)
                    mesh.face([foot, crest, end, foot+side*width], tint(col,.87))
            continue
        rod(mesh, root, shoulder, .037 if kind=="sumac" else .022, bark, 5, .017)
        rod(mesh, shoulder, tip, .020, bark, 4, .009)
        if kind == "sumac":
            if i % 2 == 0:
                base = tip - Vector((0,.02,0))
                belly = tip + Vector((0,.075,0))
                rod(mesh,base,belly,.027,"864c3e",6,.061)
                rod(mesh,belly,tip+Vector((.015,.23,0)),.061,"905543",6,.007)
            end = tip + outward*.23 - Vector((0,.065,0))
            rod(mesh,tip,end,.011,"976646",4,.006)
            for j in range(3):
                for sign in (-1,1):
                    start = tip.lerp(end,j*.30)
                    leaf(mesh,start,start+side*sign*.102+outward*.076-Vector((0,.030,0)),
                         .026, garden_rng.choice(["b58648","b67344","a45f37"]))
        else:
            hook = tip + outward*.10 - Vector((0,h*.23,0))
            rod(mesh,tip,hook,.011,"795c51",4,.005)
            bud = shoulder + side*radius*.34 + Vector((0,h*.13,0))
            rod(mesh,shoulder,bud,.012,"81634b",4,.006)
            if i%3:
                leaf(mesh,bud,bud+side*.10+outward*.07-Vector((0,.034,0)),.056,"926c4a")


def seed_heads(mesh, x, z, size):
    """Dry garden grasses with bowed blades and tawny seed spikes."""
    for i in range(13):
        a = i * 2.40
        reach = size * garden_rng.uniform(.24,.54)
        direction = Vector((math.cos(a), 0, math.sin(a)))
        cross = Vector((-direction.z,0,direction.x))*.026
        base = Vector((x,-.05,z)) + direction * reach*.30
        rise = size * garden_rng.uniform(.48, .96)
        knee = base + direction * reach*.46 + Vector((0,rise*.75,0))
        tip = base + direction * reach + Vector((0,rise*.57,0))
        color = garden_rng.choice(["9e8e65","af9f72","927c53","b3a17a"])
        mesh.face([base-cross,knee-cross*.72,knee+cross*.72,base+cross],color)
        mesh.face([knee-cross*.72,tip,knee+cross*.72],tint(color,1.05))
        if i%4 == 0:
            end = knee + Vector((.03,rise*.40,0))
            mesh.face([knee-cross*.38,end-cross*.29,end+cross*.29,knee+cross*.38],"a18d63")
            plume = end+direction*.045+Vector((0,.14*size,0))
            mesh.face([end,end+cross*.95+Vector((0,.045,0)),plume,end-cross*.95+Vector((0,.033,0))],"ac9168")


def yard_birch(mesh, x, z, height):
    """A group of paper-birch stems with dark lenticels and a few hanging leaves."""
    phase = garden_rng.uniform(0, math.tau)
    for stem in range(3):
        a = phase + stem * 2.1
        out = Vector((math.cos(a),0,math.sin(a)))
        h = height * (1 - .13*stem)
        root = Vector((x,-.05,z)) + out*.10
        fork = root + out*(h*.066) + Vector((0,h*.42,0))
        peak = root + out*(h*.17) + Vector((0,h,0))
        r = h*.018
        rod(mesh,root,fork,r,"b3b09a",7,r*.75)
        rod(mesh,fork,peak,r*.75,"c5c2aa",6,.014)
        for j in range(4):
            band = root.lerp(fork,.22+j*.19)
            rod(mesh,band,band+Vector((.008,.035,0)),r*(.98-j*.045),"716c5c",6)
        for j in range(6):
            direction = Vector((math.cos(a+j*2.4),0,math.sin(a+j*2.4)))
            base = fork.lerp(peak,.115*j)
            length = h*(.225-j*.018)
            elbow = base + direction*(.55*length) + Vector((0,length*.48,0))
            end = elbow + direction*(.59*length) + Vector((0,length*.46,0))
            rod(mesh,base,elbow,.041,"a6a28d",5,.021)
            rod(mesh,elbow,end,.023,"867e69",4,.008)
            for sign in (-1,1):
                cross = Vector((-direction.z,0,direction.x)) * sign
                twig = end + cross*(length*.28) + Vector((0,length*.2,0))
                rod(mesh,end,twig,.012,"82745e",4,.004)
                if (j+stem)%3 == 0:
                    for k in range(3):
                        pos = end.lerp(twig,.30*k)
                        leaf(mesh,pos,pos+cross*.13+direction*.073-Vector((0,.12,0)),.059,
                             ["b59450","aa8648","b69a5b"][k])


# Roots, bed edges and crowns are placed in yard pockets outside the public
# footways. Separate district meshes keep distant plantings out of the draw.
planting_layout = {
    "ashby": {
        "beds": [
            (-15.1,1.4,1.25,.76,"juniper"), (-5.7,-4.6,.50,.82,"grass"),
            (-22.0,-6.1,.60,.48,"grass"), (-29.4,2.58,1.18,.56,"canes"),
            (-19.6,14.2,1.15,.37,"grass"), (4.65,17.4,.62,.50,"juniper"),
            (48.05,-25.6,.78,.44,"grass"), (24.1,-19.48,.93,.65,"juniper"),
            (-30.3,-22.7,.63,.61,"juniper"), (-10.9,22.7,1.4,.70,"canes"),
            (35.1,17.1,.65,.85,"grass"), (-32.04,24.2,1.4,.72,"juniper"),
        ],
        "trees": [(-22.0,17.5,5.7,"birch"),(-4.75,25.4,5.1,"spruce"),
                  (-32.6,-17.85,5.4,"birch"),(37.0,21.9,6.5,"spruce")],
    },
    "mill": {
        "beds": [
            (-26.0,-71.9,.87,.54,"grass"), (-15.93,-68,1.05,.60,"juniper"),
            (-10.5,-72.45,.80,.5,"canes"), (8.9,-72.42,.98,.51,"juniper"),
            (4.42,-79.0,.67,.90,"grass"), (-26.7,-84.6,.78,.46,"grass"),
            (-26.1,-80.65,.77,.51,"juniper"),(-8.4,-78.8,.88,.48,"canes"),
        ],
        "trees": [(-27.65,-54.4,5.4,"birch"),(-25.75,-101.3,6.8,"spruce"),
                  (-13.0,-94.5,5.4,"birch"),(-27.0,-95.5,6.2,"spruce")],
    },
    "spur": {
        "beds": [
            (62.0,1.6,1.07,.54,"grass"), (83.81,-1.8,.75,.96,"juniper"),
            (93.1,-5.79,.98,.52,"juniper"),(111.1,2.9,.89,.66,"canes"),
            (117.8,-14.15,.80,.54,"grass"), (99.0,-20.3,1.05,.54,"juniper"),
            (87.1,-20.9,.93,.56,"grass"), (62.98,-17.2,.89,.54,"canes"),
        ],
        "trees": [(61.85,-3.9,6.6,"spruce"),(98.0,-4.5,5.6,"birch"),
                  (110.3,-15.5,5.0,"spruce"),(74.4,-15.2,6.1,"birch")],
    },
}
for ward, layout in planting_layout.items():
    plants = Mesh(ward.title() + " November garden beds and yard trees")
    for x,z,rx,rz,kind in layout["beds"]:
        mulch(plants,x,z,rx,rz)
        if kind != "grass":
            woody_patch(plants,x-rx*.20,z,.76 if kind=="juniper" else .93,
                        min(rx*.75,rz*.92),kind)
        for j in range(3 if kind=="grass" else 2):
            offset = [-.47,.09,.52][j] if kind=="grass" else [.42,.68][j]
            seed_heads(plants,x+offset*rx,z+(-1)**j*.21*rz, garden_rng.uniform(.40,.75))
    for index,(x,z,h,kind) in enumerate(layout["trees"]):
        x,z = verge_point(x,z,h*(.22 if kind=="spruce" else .13)+.2)
        first = len(plants.vertices)
        if kind == "birch":
            yard_birch(plants,x,z,h)
        else:
            tree(plants,x,z,h,True)
        mark_low_branches(plants,first,x,z)
        obstacle(ward+"GardenTree"+str(index),x,1.35,z,.34,2.70,.34)
        mulch(plants,x,z,.80,.74)
        seed_heads(plants,x+.40,z+.17,.46)

    # Persistent plants extend sideways from the three service covers.
    # The player can part the outer growth and approach the glass head-on.
    if ward=="ashby":
        mulch(plants,-.81,23.14,1.70,.58)
        for x,z,h,r in [(-1.95,23.32,1.16,.57),(-1.14,23.28,1.27,.46),(-.22,23.37,1.21,.66)]:
            woody_patch(plants,x,z,h,r,"sumac")
    elif ward=="mill":
        mulch(plants,-20.17,-79.26,1.50,.44)
        for x,z,h in [(-21.20,-79.33,.99),(-20.29,-79.23,1.21),(-19.56,-79.36,1.08)]:
            woody_patch(plants,x,z,h,.52,"canes")
    else:
        mulch(plants,80.25,-5.0,1.35,.69)
        first = len(plants.vertices)
        tree(plants,80.30,-5.02,2.76,True)
        mark_low_branches(plants,first,80.30,-5.02)
        obstacle("pineGardenSpruce",80.30,1.0,-5.02,.19,2.0,.19)
        woody_patch(plants,81.05,-4.98,.83,.54,"juniper")
    plants.finish()
