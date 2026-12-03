"""Painted enamel, cast brass and stencilled house numbers for the Blender house kit."""
# Local pen paths for original sign-painter numerals, in units of letter height.
# The same paths can be set condensed, slanted, or finished with slab serifs.
digits = {
    '0': [[(.36,1),(.13,.95),(.04,.78),(.04,.24),(.13,.06),(.35,0),(.57,.06),(.66,.24),(.66,.78),(.57,.95),(.36,1)]],
    '1': [[(.12,.79),(.35,1),(.35,0)],[(.12,0),(.58,0)]],
    '2': [[(.05,.77),(.14,.95),(.36,1),(.56,.94),(.64,.80),(.61,.65),(.52,.52),(.06,.10),(.06,0),(.67,0)]],
    '3': [[(.06,.88),(.21,.98),(.43,1),(.59,.90),(.63,.72),(.53,.56),(.34,.50),(.19,.50)],[(.34,.50),(.55,.43),(.65,.27),(.61,.12),(.46,.02),(.24,0),(.06,.11)]],
    '4': [[(.49,0),(.49,1),(.05,.36),(.05,.29),(.68,.29)]],
    '5': [[(.64,1),(.10,1),(.07,.52),(.25,.58),(.48,.54),(.62,.41),(.64,.23),(.55,.07),(.37,0),(.16,.03),(.04,.13)]],
    '6': [[(.59,.96),(.40,1),(.22,.92),(.09,.74),(.05,.44),(.06,.21),(.18,.05),(.38,0),(.56,.07),(.64,.24),(.60,.41),(.45,.53),(.25,.54),(.07,.42)]],
    '7': [[(.03,1),(.65,1),(.65,.91),(.24,0)]],
    '8': [[(.36,.52),(.15,.62),(.07,.76),(.10,.91),(.26,1),(.46,1),(.60,.90),(.62,.76),(.53,.62),(.36,.52),(.15,.43),(.06,.27),(.11,.10),(.26,0),(.45,0),(.61,.10),(.66,.26),(.55,.42),(.36,.52)]],
    '9': [[(.10,.05),(.29,0),(.48,.06),(.60,.23),(.65,.53),(.62,.81),(.51,.96),(.31,1),(.14,.93),(.07,.77),(.10,.60),(.24,.49),(.45,.49),(.63,.60)]],
}


def address_fixture(mesh, x, z, width, depth, front, porch, address):
    number, street = address
    text = str(number)
    key = 'Address_' + street.replace(' ', '') + '_' + text
    if key in bpy.data.objects:
        raise ValueError('Duplicate house address: ' + key)
    # Different mounts appear among adjoining houses, independent of build order.
    style = (number//2 + number//7 + sum(map(ord,street))) % 5
    outside = z + front*depth*.5
    door_x = x - width*.12
    normal = Vector((0,0,front))
    vertical = style == 2
    h = .25 if vertical else .29
    digit_width = .83 if style in (1,4) else 1.0
    gap = .29
    serif = style in (1,3)
    slant = .11 if style == 3 else 0.0
    bg, ink = [('dfd5b8','273a39'), ('435348','f1dfb5'),
               ('e0d9be','323733'), ('433b32','edd19b'),
               ('ede2c9','293c46')][style]
    if style == 0 and porch:
        center = Vector((door_x,2.42,outside+front*1.67))
    elif vertical:
        center = Vector((door_x+.67,1.29,outside+front*.063))
    elif style == 3:
        # A little projecting corner bracket: drivers and walkers can read
        # the number from the approach as well as across the street.
        corner = 1 if number%4 in (0,1) else -1
        center = Vector((x+corner*(width*.5+.22),2.18,outside+front*.18))
        normal = Vector((corner*.69,0,front*.72)).normalized()
        bracket_x = x + corner*(width*.5+.04)
        bracket_z = outside - front*.20
        box(mesh,bracket_x,2.10,bracket_z,.10,.31,.12,'544d40')
        for y in (2.01,2.18):
            rod(mesh,(bracket_x,y,bracket_z),center-normal*.025,.031,'584f41',5)
    elif style == 4:
        center = Vector((door_x+.96,1.25,outside+front*2.18))
        box(mesh,center.x,.62,center.z-front*.065,.12,1.27,.13,'897659')
    else:
        center = Vector((x+width*.28,2.61,outside+front*.080))

    right = Vector((normal.z,0,-normal.x))
    up = Vector((0,1,0))
    advance = h*(.70*digit_width+gap)
    total = (len(text)-1)*advance+h*.70*digit_width
    board_w = .32 if vertical else total+.20
    board_h = len(text)*h*1.21+.10 if vertical else h+.12
    def surface(px, py, offset):
        return center + right*px + up*py + normal*offset

    # Thick backboard and its bevel are actual geometry, including when a
    # group of homes is turned to face a bend in its street.
    corners = [(-board_w/2,-board_h/2),(board_w/2,-board_h/2),
               (board_w/2,board_h/2),(-board_w/2,board_h/2)]
    for i,(xx,yy) in enumerate(corners):
        nx,ny=corners[(i+1)%4]
        mesh.face([surface(xx,yy,-.027),surface(nx,ny,-.027),surface(nx,ny,.017),surface(xx,yy,.017)],tint(bg,.70))
    mesh.face([surface(xx,yy,.017) for xx,yy in corners],bg)
    for i,char in enumerate(text):
        ox = -.35*h*digit_width if vertical else -total/2+i*advance
        oy = ((len(text)-1)*.605-i*1.21-.5)*h if vertical else -.5*h
        paths = digits[char]
        if serif and char == '7':
            paths = paths + [[(.27,.46),(.56,.46)]]
        if serif and char == '1':
            paths = paths + [[(.04,0),(.63,0)]]
        for path in paths:
            points=[Vector(((a+b*slant)*digit_width,b)) for a,b in path]
            edges=[]
            for j,p in enumerate(points):
                incoming=(p-points[j-1]).normalized() if j>0 else (points[1]-p).normalized()
                outgoing=(points[j+1]-p).normalized() if j+1<len(points) else incoming
                before=Vector((-incoming.y,incoming.x))
                after=Vector((-outgoing.y,outgoing.x))
                across=(before+after).normalized()
                step=across * ((.085 if serif else .076)/max(.52,across.dot(after)))
                edges.append([surface(ox+h*q.x,oy+h*q.y,.022) for q in (p-step,p+step)])
            for a,b in zip(edges,edges[1:]):
                mesh.face([a[0],b[0],b[1],a[1]],ink)
    marker = survey(key, *(center+normal*.022))
    marker.rotation_euler.z = math.atan2(normal.x,normal.z)
