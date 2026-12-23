"""Flatten the Kestrel design SVG subset at build time."""
import math
import re
from pathlib import Path
from xml.etree import ElementTree

ICONS = Path(__file__).resolve().parents[1] / "assets" / "design" / "icons"
LOGO = Path(__file__).resolve().parents[1] / "assets" / "design" / "logo" / "kestrel-icon.svg"

# How far a straight piece may stray from the curve it stands for, in grid units: about a
# hundredth of a pixel on a 16-pixel icon. The points are then written to four decimal places,
# which can add a twentieth of a thousandth to that.
FLATNESS = 0.02

# An open line shorter than this is drawn as a dot. The icons write a dot as "h.01", a line too
# short to see, which SVG shows as its two round ends on top of each other.
DOT_LENGTH = 0.05


class IconError(Exception):
    """An icon file this script cannot turn into lines."""


def cubic_points(start, control_1, control_2, end):
    """The points after `start` of a cubic Bezier curve cut into straight pieces."""
    # How sharply the curve bends, from its second differences, decides how many pieces it needs.
    # The bound below needs the length of each second difference, not its larger part.
    bend = max(
        math.hypot(*(start[axis] - 2 * control_1[axis] + control_2[axis] for axis in (0, 1))),
        math.hypot(*(control_1[axis] - 2 * control_2[axis] + end[axis] for axis in (0, 1))),
    )
    pieces = max(1, math.ceil(math.sqrt(3 * bend / (4 * FLATNESS))))
    points = []
    for step in range(1, pieces + 1):
        t = step / pieces
        u = 1 - t
        points.append(
            tuple(
                u**3 * start[axis] + 3 * u * u * t * control_1[axis] + 3 * u * t * t * control_2[axis] + t**3 * end[axis]
                for axis in (0, 1)
            )
        )
    return points


def arc_points(start, radius_x, radius_y, rotation_degrees, large_arc, sweep, end):
    """The points after `start` of an SVG elliptical arc cut into straight pieces.

    SVG gives an arc by its two ends, its radii and two flags; drawing it needs its centre and its
    two angles. The conversion is the one in the SVG specification, "Conversion from endpoint to
    center parameterization".
    """
    if start == end:
        return []
    radius_x, radius_y = abs(radius_x), abs(radius_y)
    if radius_x == 0 or radius_y == 0:
        return [end]
    cos_r = math.cos(math.radians(rotation_degrees))
    sin_r = math.sin(math.radians(rotation_degrees))

    # The start, seen from the midpoint of the two ends, in the ellipse's own axes.
    half_x, half_y = (start[0] - end[0]) / 2, (start[1] - end[1]) / 2
    x1 = cos_r * half_x + sin_r * half_y
    y1 = -sin_r * half_x + cos_r * half_y

    # Radii too small to reach from one end to the other are grown until they just do.
    too_small = (x1 / radius_x) ** 2 + (y1 / radius_y) ** 2
    if too_small > 1:
        radius_x *= math.sqrt(too_small)
        radius_y *= math.sqrt(too_small)

    numerator = (radius_x * radius_y) ** 2 - (radius_x * y1) ** 2 - (radius_y * x1) ** 2
    denominator = (radius_x * y1) ** 2 + (radius_y * x1) ** 2
    factor = math.sqrt(max(numerator / denominator, 0))
    if large_arc == sweep:
        factor = -factor
    centre_x1 = factor * radius_x * y1 / radius_y
    centre_y1 = -factor * radius_y * x1 / radius_x
    centre_x = cos_r * centre_x1 - sin_r * centre_y1 + (start[0] + end[0]) / 2
    centre_y = sin_r * centre_x1 + cos_r * centre_y1 + (start[1] + end[1]) / 2

    first_angle = math.atan2((y1 - centre_y1) / radius_y, (x1 - centre_x1) / radius_x)
    last_angle = math.atan2((-y1 - centre_y1) / radius_y, (-x1 - centre_x1) / radius_x)
    turn = last_angle - first_angle
    if sweep and turn < 0:
        turn += 2 * math.pi
    if not sweep and turn > 0:
        turn -= 2 * math.pi

    # A chord of a circle of radius r strays from it by r * (1 - cos(half its angle)).
    largest_radius = max(radius_x, radius_y)
    step = 2 * math.acos(max(1 - FLATNESS / largest_radius, -1))
    pieces = max(1, math.ceil(abs(turn) / step))
    points = []
    for index in range(1, pieces + 1):
        angle = first_angle + turn * index / pieces
        x, y = radius_x * math.cos(angle), radius_y * math.sin(angle)
        points.append((cos_r * x - sin_r * y + centre_x, sin_r * x + cos_r * y + centre_y))
    points[-1] = end  # exactly, so that lines meet
    return points


# How many numbers each path command takes.
NUMBERS = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "A": 7, "Z": 0}


def path_lines(path):
    """The lines of an SVG path: a list of (points, is_closed)."""
    tokens = re.findall(r"[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?", path)
    if "".join(tokens) != re.sub(r"[\s,]+", "", path):
        raise IconError(f"the path has something that is neither a command nor a number: '{path}'")

    lines = []
    points = []  # the line being drawn
    current = (0.0, 0.0)
    last_control = None  # the second control point of the cubic just drawn, for S
    started = False  # an M has been seen
    position = 0

    def finish(closed):
        nonlocal points
        if len(points) > 1 or (closed and points):
            lines.append((points, closed))
        points = []

    while position < len(tokens):
        command = tokens[position]
        position += 1
        if command.upper() not in NUMBERS:
            raise IconError(f"the path command '{command}' is not one this script knows")
        relative = command.islower()
        kind = command.upper()
        count = NUMBERS[kind]

        if kind == "Z":  # back to where the line started
            if not started:
                raise IconError("the path closes a line before it has a starting point")
            if points:
                current = points[0]
            finish(closed=True)
            last_control = None
            continue

        # A command's numbers may repeat without the letter: "l6 6 6-6" is two lines.
        while True:
            numbers = tokens[position : position + count]
            if len(numbers) < count or any(number.isalpha() for number in numbers):
                raise IconError(f"the path command '{command}' has too few numbers")
            values = [float(number) for number in numbers]
            position += count
            base = current if relative else (0.0, 0.0)

            # Any other command needs a starting point. After a Z it starts from where that
            # line began, as SVG says.
            if kind != "M":
                if not started:
                    raise IconError("the path draws before it has a starting point")
                if not points:
                    points = [current]

            if kind == "M":
                started = True
                finish(closed=False)
                current = (base[0] + values[0], base[1] + values[1])
                points = [current]
                kind = "L"  # numbers after the first pair of an M are lines
            elif kind == "L":
                current = (base[0] + values[0], base[1] + values[1])
                points.append(current)
            elif kind == "H":
                current = (base[0] + values[0], current[1])
                points.append(current)
            elif kind == "V":
                current = (current[0], base[1] + values[0])
                points.append(current)
            elif kind in ("C", "S"):
                if kind == "C":
                    control_1 = (base[0] + values[0], base[1] + values[1])
                    values = values[2:]
                elif last_control is not None:  # S: the last control point, mirrored in the current point
                    control_1 = (2 * current[0] - last_control[0], 2 * current[1] - last_control[1])
                else:
                    control_1 = current
                control_2 = (base[0] + values[0], base[1] + values[1])
                end = (base[0] + values[2], base[1] + values[3])
                points.extend(cubic_points(current, control_1, control_2, end))
                current = end
                last_control = control_2
            else:  # A
                if values[3] not in (0, 1) or values[4] not in (0, 1):
                    raise IconError("an arc's two flags must each be 0 or 1")
                end = (base[0] + values[5], base[1] + values[6])
                points.extend(arc_points(current, values[0], values[1], values[2], values[3] == 1, values[4] == 1, end))
                current = end

            if kind not in ("C", "S"):
                last_control = None
            if position == len(tokens) or tokens[position].isalpha():
                break

    finish(closed=False)
    return lines


def is_convex(points):
    """Whether a closed line turns the same way at every corner."""
    signs = set()
    for index in range(len(points)):
        a, b, c = points[index], points[(index + 1) % len(points)], points[(index + 2) % len(points)]
        cross = (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])
        if abs(cross) > 1e-9:
            signs.add(cross > 0)
    return len(signs) <= 1


SVG_NAMESPACE = "{http://www.w3.org/2000/svg}"


def signed_area(points):
    """A closed line's area: above zero if it runs clockwise on screen, where y grows downwards."""
    return sum(
        points[index][0] * points[(index + 1) % len(points)][1] - points[(index + 1) % len(points)][0] * points[index][1]
        for index in range(len(points))
    ) / 2


def icon_lines(svg):
    """An icon's lines: dictionaries with points, is_closed, is_dot, is_stroked and is_filled."""
    try:
        root = ElementTree.fromstring(svg)
    except ElementTree.ParseError as failure:
        raise IconError(f"it is not well-formed XML: {failure}") from failure
    if root.tag != SVG_NAMESPACE + "svg":
        raise IconError("it is not one <svg> element")
    # Exactly the attributes the design system's icons have. Another one, a transform or an
    # opacity for instance, would change the picture in a way this script does not carry out.
    expected = {
        "width": "24",
        "height": "24",
        "viewBox": "0 0 24 24",
        "stroke": "currentColor",
        "stroke-width": "1.75",
        "stroke-linecap": "round",
        "stroke-linejoin": "round",
    }
    for name, value in expected.items():
        if root.get(name) != value:
            raise IconError(f"its {name} is '{root.get(name)}', not '{value}'")
    if root.get("fill") not in ("none", "currentColor"):
        raise IconError(f"its fill is '{root.get('fill')}', not 'none' or 'currentColor'")
    unknown = set(root.keys()) - set(expected) - {"fill"}
    if unknown:
        raise IconError(f"its <svg> has an attribute this script does not know: '{sorted(unknown)[0]}'")

    lines = []
    for path in root:
        if path.tag != SVG_NAMESPACE + "path":
            raise IconError("it has something other than <path> elements")
        if set(path.keys()) - {"d", "fill", "stroke"} or len(path) > 0:
            raise IconError(f"a path has an attribute or a child this script does not know: {sorted(path.keys())}")
        fill = path.get("fill", root.get("fill"))
        stroke = path.get("stroke", "currentColor")
        if fill not in ("none", "currentColor") or stroke not in ("none", "currentColor"):
            raise IconError(f"a path's fill '{fill}' or stroke '{stroke}' is not 'none' or 'currentColor'")
        is_filled = fill == "currentColor"
        is_stroked = stroke == "currentColor"
        if not is_filled and not is_stroked:
            raise IconError("a path is neither filled nor stroked")

        lines_of_path = path_lines(path.get("d", ""))
        if not lines_of_path:
            raise IconError("a path draws nothing")
        for points, is_closed in lines_of_path:
            length = sum(math.dist(points[index], points[index + 1]) for index in range(len(points) - 1))
            is_dot = not is_closed and length < DOT_LENGTH
            if is_closed and len(points) > 1 and math.dist(points[0], points[-1]) < 1e-9:
                points = points[:-1]  # the closing point repeats the first
            if is_closed and len(points) < 2:
                raise IconError("a closed line has fewer than two points")
            if is_filled:
                if not (is_closed and is_convex(points)) or signed_area(points) == 0:
                    raise IconError("a filled shape must be closed, convex and not flat, which is all Kestrel can fill")
                # Dear ImGui smooths a filled shape's edge correctly only if it runs clockwise on screen.
                if signed_area(points) < 0:
                    points = points[::-1]
            lines.append(
                {
                    "points": points[:1] if is_dot else points,
                    "is_closed": is_closed,
                    "is_dot": is_dot,
                    "is_stroked": is_stroked,
                    "is_filled": is_filled,
                }
            )
    if not lines:
        raise IconError("it draws nothing")
    for line in lines:
        for x, y in line["points"]:
            if not (0 <= x <= 24 and 0 <= y <= 24):
                raise IconError(f"a point ({x:.2f}, {y:.2f}) lies outside its 24 by 24 grid")
    return lines

def logo_shapes(svg):
    """The logo's shapes: its tile's corner radius, where its ground starts, and its bird's outline.

    The logo is drawn on a 32 by 32 grid: a blue tile with rounded corners, a sand-coloured ground
    across its foot, and a white bird. The file gives the tile as a rounded rectangle that clips
    two plain ones, and the bird as a path of straight lines. Its colours are the brand colours
    in the design tokens, which is where Kestrel takes them from.
    """
    try:
        root = ElementTree.fromstring(svg)
    except ElementTree.ParseError as failure:
        raise IconError(f"it is not well-formed XML: {failure}") from failure
    if root.get("viewBox") != "0 0 32 32":
        raise IconError(f"its viewBox is '{root.get('viewBox')}', not '0 0 32 32'")

    tile = root.find(f"{SVG_NAMESPACE}defs/{SVG_NAMESPACE}clipPath/{SVG_NAMESPACE}rect")
    rectangles = root.findall(f"{SVG_NAMESPACE}g/{SVG_NAMESPACE}rect")
    birds = root.findall(f"{SVG_NAMESPACE}path")
    if tile is None or len(rectangles) != 2 or len(birds) != 1:
        raise IconError("it is not a clipped tile, a ground and one bird, the form this script knows")
    if (tile.get("width"), tile.get("height")) != ("32", "32") or rectangles[1].get("width") != "32":
        raise IconError("its tile or its ground does not span the 32 by 32 grid")

    lines = path_lines(birds[0].get("d", ""))
    if len(lines) != 1 or not lines[0][1]:
        raise IconError("its bird is not one closed outline")
    bird = lines[0][0]
    if math.dist(bird[0], bird[-1]) < 1e-9:
        bird = bird[:-1]
    return {"radius": float(tile.get("rx")), "ground_top": float(rectangles[1].get("y")), "bird": bird}
