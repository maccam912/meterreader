"""Resolve street widths, bends and sidewalks into one continuous paved surface."""
from collections import defaultdict
from mathutils.geometry import delaunay_2d_cdt

streets = json.loads((ROOT / "data/streets.json").read_text())
junctions = defaultdict(list)
verts, outlines, surfaces = [], [], []
ASPHALT, CURB, WALK = range(3)
offsets = (0, .18, 1.52)


def outline(points, surface):
    # The triangulator reports which outlines cover each resulting triangle.
    base = len(verts)
    area = sum(p.cross(q) for p, q in zip(points, points[1:] + points[:1]))
    if area < 0:
        points.reverse()
    verts.extend(points)
    outlines.append(tuple(range(base, base + len(points))))
    surfaces.append(surface)


for street in streets:
    radius = street["width"] / 2
    for start, end in zip(street["points"], street["points"][1:]):
        a, b = Vector(start), Vector(end)
        along = (b-a).normalized()
        across = Vector((-along.y, along.x))
        junctions[tuple(a)].append((along, radius))
        junctions[tuple(b)].append((-along, radius))
        for surface, offset in enumerate(offsets):
            n = across * (radius + offset)
            outline([a+n, b+n, b-n, a-n], surface)

for at, arms in junctions.items():
    center = Vector(at)
    arms.sort(key=lambda arm: math.atan2(arm[0].y, arm[0].x))
    for surface, offset in enumerate(offsets):
        # Round the outside of a bend and transition between street widths.
        radius = max(arm[1] for arm in arms) + offset
        outline([center + Vector((math.cos(i*math.tau/24), math.sin(i*math.tau/24))) * radius
                 for i in range(24)], surface)
    for (u, ru), (v, rv) in zip(arms, arms[1:] + arms[:1]):
        if u.cross(v) < .025:
            continue
        nu, nv = Vector((-u.y, u.x)), Vector((v.y, -v.x))
        # A circular curb return is tangent to both sides of this corner.
        turn = 2.25
        p, q = center + nu*(ru+turn), center + nv*(rv+turn)
        arc_center = p + u*((q-p).cross(v)/u.cross(v))
        for surface, offset in enumerate(offsets):
            arc = [arc_center - nu.slerp(nv, i/8) * (turn-offset) for i in range(9)]
            outline([center] + arc, surface)

positions, _, triangles, _, _, sources = delaunay_2d_cdt(verts, [], outlines, 1, .0001)
paving = Mesh("Town asphalt")
walks = Mesh("Town curbs and sidewalks")
colors = ("666a66", "a7a18e", "b9b39f")
heights = (.0055, .083, .083)
edge_layers = defaultdict(set)
for tri, parents in zip(triangles, sources):
    if not parents:
        continue
    surface = min(surfaces[i] for i in parents)
    mesh = paving if surface == ASPHALT else walks
    mesh.face([(positions[i].x, heights[surface], positions[i].y) for i in reversed(tri)],
              colors[surface])
    for a, b in zip(tri, tri[1:] + tri[:1]):
        edge_layers[tuple(sorted((a,b)))].add(surface)

for (a,b), layers in edge_layers.items():
    if ASPHALT not in layers or len(layers) == 1:
        continue
    p, q = positions[a], positions[b]
    walks.face([(p.x,heights[0],p.y),(q.x,heights[0],q.y),
                (q.x,heights[1],q.y),(p.x,heights[1],p.y)], "948e7e")

# Saw cuts divide the walk into slabs, stopping before the corner returns.
for street in streets:
    radius = street["width"]/2
    for start, end in zip(street["points"], street["points"][1:]):
        a, b = Vector(start), Vector(end)
        along = (b-a).normalized()
        across = Vector((-along.y, along.x))
        for d in range(6, int((b-a).length)-5, 2):
            for side in (-1, 1):
                p = a + along*d + side*(radius+.86)*across
                n, t = across*.62, along*.012
                walks.face([(v.x,.085,v.y) for v in (p-n-t,p+n-t,p+n+t,p-n+t)], "a39d8a")
paving.finish()
walks.finish()
