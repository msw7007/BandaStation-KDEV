"""Build native CP13 HUD states from project art, pixel lettering and TGUI frames."""

import argparse
import hashlib
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = next(path for path in Path(__file__).resolve().parents if (path / "tgstation.dme").is_file())
sys.path.insert(0, str(ROOT))
from tools.dmi import Dmi

OUTPUT = Path(__file__).resolve().parents[1] / "icons/hud/cp13"
REVIEW_OUTPUT = ROOT / "build/cp13-hud"
GLYPH = (155, 191, 201, 255)
ACCENT = (190, 72, 91, 255)
UTILITY = (118, 151, 163, 255)
SLOT_PALETTE = ((13,18,23,255), (16,23,29,255), (20,29,36,255), (24,35,43,255), (28,41,50,255))
TG_PALETTE = ((23,34,43,255), (44,62,77,255), (68,90,108,255), (95,121,140,255), (129,152,170,255))
COMBAT_PALETTE = ((36,15,24,255),(65,26,38,255),(109,43,58,255),(156,62,79,255),(190,84,100,255))
HAND_PALETTE = (*SLOT_PALETTE[:4], SLOT_PALETTE[3])  # Pockets do not use the fifth highlight.
GLYPH_PALETTE = (
    (28, 53, 64, 255),    # quiet surface
    (66, 97, 110, 255),   # broad structural planes
    (109, 144, 156, 255), # secondary divisions
    GLYPH,               # one-pixel silhouette boundary
    ACCENT,              # active/combat states only
)


def write_dmi(output, name, size, frames):
    dmi = Dmi(*size)
    for state, image in frames.items():
        dmi.state(state).frame(image)
    target = output / f"{name}.dmi"
    dmi.to_file(target)
    reopened = Dmi.from_file(target)
    assert (reopened.width, reopened.height) == size
    assert [state.name for state in reopened.states] == list(frames)
    for state in reopened.states:
        assert state.framecount == 1 and state.dirs == 1
        assert state.get_frame().tobytes() == frames[state.name].tobytes(), state.name


def contour_glyph(source_dir, settings):
    """Fit the selected generated contour without losing thin native-pixel strokes."""
    if settings.get("render") == "palette":
        return palette_glyph(source_dir, settings)
    pixels = np.asarray(Image.open(source_dir / settings["source"]).convert("RGBA"), dtype=np.int16)
    r, g, b, a = (pixels[:, :, i] for i in range(4))
    cyan = (a >= 200) & (r >= 60) & (g-r >= 8) & (b-r >= 8) & (g-r < 100)
    coverage = Image.fromarray((cyan * 255).astype(np.uint8))
    if not coverage.getbbox():
        raise ValueError(f"No usable cyan contour in {settings['source']}")
    coverage = coverage.crop(coverage.getbbox())
    canvas = tuple(settings["canvas"])
    width, height = settings["width"], settings["height"]
    sx, sy = coverage.width/width, coverage.height/height
    padx, pady = int(canvas[0]*sx), int(canvas[1]*sy)
    padded = Image.new("L", (coverage.width+2*padx, coverage.height+2*pady))
    padded.paste(coverage, (padx, pady))
    box = (padx-((canvas[0]-width)/2+settings["dx"])*sx,
           pady-((canvas[1]-height)/2+settings["dy"])*sy)
    box += (box[0]+canvas[0]*sx, box[1]+canvas[1]*sy)
    sampled = np.asarray(padded.resize(canvas, Image.Resampling.BOX, box=box))
    mask = sampled >= settings["threshold"]
    if not mask.any() or mask[0].any() or mask[-1].any() or mask[:, 0].any() or mask[:, -1].any():
        raise ValueError(f"Contour must leave a transparent margin: {settings['source']}")
    result = np.zeros((canvas[1], canvas[0], 4), dtype=np.uint8)
    result[mask] = UTILITY if canvas == (16,16) else GLYPH
    return Image.fromarray(result)


def palette_glyph(source_dir, settings):
    """Reduce sparse source planes to exact inks and an opaque native-pixel edge."""
    pixels = np.asarray(Image.open(source_dir / settings["source"]).convert("RGBA"), dtype=np.int16)
    r, g, b, a = (pixels[:, :, i] for i in range(4))
    cyan = (a >= 224) & (r >= 12) & (g-r >= 4) & (b-r >= 8) & (g-r < 110)
    body = cyan
    bbox = Image.fromarray(body.astype(np.uint8)*255).getbbox()
    if not bbox:
        raise ValueError(f"No usable artwork in {settings['source']}")
    canvas, size = tuple(settings["canvas"]), tuple(settings["size"])
    if any(content <= 0 or content > cell-2 for content, cell in zip(size, canvas)):
        raise ValueError(f"Artwork must leave a transparent margin: {settings['source']}")

    def sample(values):
        image = Image.fromarray(values.astype(np.uint8)).crop(bbox).resize(size, Image.Resampling.BOX)
        return np.asarray(image, dtype=float)

    coverage = sample(body*255)/255
    occupied = coverage >= settings.get("coverage_threshold", .45)
    tone = sample(np.where(body, g, 0))/np.maximum(coverage, 1/255) + settings.get("tone_bias", 0)
    # Quantize after reduction: never leave blended colors, alpha fringes or dither.
    tg_material = settings.get("ink_palette") in ("tg", "hand")
    ink = np.digitize(tone, (39, 70, 104, 137) if tg_material else (73, 113))
    padded = np.pad(occupied, 1)
    interior = (padded[1:-1, :-2] & padded[1:-1, 2:]
                & padded[:-2, 1:-1] & padded[2:, 1:-1])
    ink[occupied & ~interior] = settings.get("boundary_ink", 0 if tg_material else 3)
    rgba = np.zeros((size[1], size[0], 4), dtype=np.uint8)
    palette = HAND_PALETTE if settings.get("ink_palette") == "hand" else TG_PALETTE if tg_material else GLYPH_PALETTE
    rgba[occupied] = np.asarray(palette, dtype=np.uint8)[ink[occupied]]
    result = Image.new("RGBA", canvas)
    result.alpha_composite(Image.fromarray(rgba), ((canvas[0]-size[0])//2, (canvas[1]-size[1])//2))
    return result


def fit(image, size, bounds=None):
    bounds = bounds or (size[0]-4, size[1]-4)
    ratio = min(bounds[0]/image.width, bounds[1]/image.height)
    resized = image.resize((max(1, round(image.width*ratio)), max(1, round(image.height*ratio))), Image.Resampling.NEAREST)
    result = Image.new("RGBA", size)
    result.paste(resized, ((size[0]-resized.width)//2, (size[1]-resized.height)//2))
    return result


def clean_pixels(image):
    """Drop detached one-pixel fringe without rounding connected stair-steps."""
    pixels = np.array(image)
    occupied = pixels[:,:,3] > 0
    padded = np.pad(occupied, 1)
    neighbors = np.zeros(occupied.shape, dtype=np.uint8)
    for dy in range(3):
        for dx in range(3):
            if dx != 1 or dy != 1:
                neighbors += padded[dy:dy+image.height,dx:dx+image.width]
    pixels[occupied & (neighbors == 0)] = (0,0,0,0)
    return Image.fromarray(pixels)


def vertical_arrow():
    """Native 16-pixel correction: symmetric head, straight two-pixel stem."""
    image = Image.new("RGBA", (16,16))
    rows = {3: range(7,9), 4: range(6,10), 5: range(5,11), 6: range(4,12)}
    rows.update({y: range(7,9) for y in range(7,13)})
    for y, xs in rows.items():
        for x in xs:
            image.putpixel((x,y), TG_PALETTE[4 if y <= 4 else 3 if y <= 6 else 2])
    return image


def wordmark(text, lettering, color=GLYPH):
    """Native square lettering with the same shadow and lit face as TG sprites."""
    letters = [lettering["letters"][character] for character in text]
    spacing = lettering["spacing"]
    width = sum(len(rows[0]) for rows in letters) + spacing*(len(letters)-1)
    height = len(letters[0])
    if width > 30 or height > 14:
        raise ValueError(f"Wordmark must leave a transparent margin: {text}")
    mask = Image.new("L", (32,16))
    x, top = (32-width)//2, (16-height)//2
    for rows in letters:
        if len(rows) != height or any(len(row) != len(rows[0]) for row in rows):
            raise ValueError(f"Inconsistent lettering grid: {text}")
        for y, row in enumerate(rows):
            for dx, pixel in enumerate(row):
                if pixel == "1":
                    mask.putpixel((x+dx, top+y), 255)
        x += len(rows[0]) + spacing
    inks = TG_PALETTE if color != ACCENT else COMBAT_PALETTE
    return relief(mask, inks)


def relief(mask, inks=TG_PALETTE):
    """Give a native filled pixel mask a dark lower edge and an upper lit face."""
    occupied = np.asarray(mask) > 0
    above = np.zeros_like(occupied)
    above[1:] = occupied[:-1]
    image = np.zeros((*occupied.shape,4), dtype=np.uint8)
    shadow = np.zeros_like(occupied)
    shadow[1:,1:] = occupied[:-1,:-1]
    image[shadow] = inks[0]
    image[occupied] = inks[2]
    image[occupied & ~above] = inks[4]
    return Image.fromarray(image)


def tg_extract(image, palette=TG_PALETTE, include_shadows=False):
    """Keep TG glyph pixels and their tonal ordering; discard the stock frame."""
    p = np.asarray(image.convert("RGBA"), dtype=np.int16)
    r,g,b,a = (p[:,:,i] for i in range(4))
    mask = (a > 0) & (g-r >= 8) & (b-r >= 16)
    if include_shadows:
        mask |= (a == 255)
    tones = np.digitize(g, (85,99,114,145))
    out = np.zeros(p.shape, dtype=np.uint8)
    out[mask] = np.asarray(palette, dtype=np.uint8)[tones[mask]]
    return Image.fromarray(out)


def center_native(image, canvas):
    image = image.crop(image.getbbox())
    if image.width > canvas[0]-2 or image.height > canvas[1]-2:
        return fit(image, canvas, (canvas[0]-2,canvas[1]-2))
    out = Image.new("RGBA", canvas)
    out.paste(image, ((canvas[0]-image.width)//2,(canvas[1]-image.height)//2))
    return out


def tg_item(image, canvas, palette=TG_PALETTE):
    """Recolour an original filled TG item sprite without tracing its outline."""
    image = center_native(image.convert("RGBA"), canvas)
    p = np.asarray(image,dtype=np.int16)
    values = p[:,:,:3].mean(axis=2)
    visible = p[:,:,3] >= 128
    low,high = np.percentile(values[visible], (5,95))
    tones = np.clip(((values-low)/max(1,high-low)*4).round(),0,4).astype(int)
    out = np.zeros(p.shape,dtype=np.uint8)
    out[visible] = np.asarray(palette,dtype=np.uint8)[tones[visible]]
    return Image.fromarray(out)


def combat_tint(image):
    pixels = np.array(image)
    visible = pixels[:,:,3] > 0
    tones = np.digitize(pixels[:,:,1], (48,76,106,137))
    pixels[visible] = np.asarray(COMBAT_PALETTE,dtype=np.uint8)[tones[visible]]
    return Image.fromarray(pixels)


def frame_axis(original, target):
    """Resize the middle of a frame and preserve its corners at native size."""
    edge = 5
    middle = np.linspace(edge, original - edge - 1, target - 2 * edge)
    return np.r_[np.arange(edge), middle.round().astype(int), np.arange(original - edge, original)]


def tint_frame(pixels, state, *, dim_idle=True):
    """Apply the HUD state palette to a frame while preserving its source alpha."""
    palette = {
        "idle": ((23, 24, 32), (133, 53, 72)),
        "hover": ((24, 34, 42), (88, 151, 173)),
        "active": ((23, 39, 49), (106, 218, 234)),
        "disabled": ((14, 17, 23), (63, 66, 77)),
    }
    if state in palette and (state != "idle" or dim_idle):
        dark, light = map(np.array, palette[state])
        intensity = np.clip((pixels[:, :, :1].astype(float) - 28) / 227, 0, 1)
        pixels[:, :, :3] = (dark + intensity * (light - dark)).round()


def frame(art, size, state, outline_only=False, *, dim_idle=True):
    """Use the supplied UI frame and keep hover, active and disabled distinct."""
    width, height = size
    tile = 16 if min(size) == 16 else 32
    source = art[tile, state == "combat"]
    pixels = np.array(source)[np.ix_(frame_axis(tile, height), frame_axis(tile, width))]
    cut = 2 if min(size) == 16 else 3
    tint_frame(pixels, state, dim_idle=dim_idle)
    if outline_only:
        pixels[cut+1:-(cut+1), cut+1:-(cut+1), 3] = 0
    return Image.fromarray(pixels)


def classic_frame(size, state, outline_only=False, *, cuts=("top_left", "bottom_right")):
    """Rasterize StyleGuide__cutButton geometry directly on the native grid."""
    w, h = size
    cut = 2 if min(size) == 16 else 3
    palette = {
        "idle": ((7,9,14,235), (61,30,41,210)),
        "hover": ((6,14,19,236), (42,77,88,235)),
        "active": ((5,16,21,240), (55,105,117,255)),
        "combat": ((24,8,13,238), (116,40,55,255)),
        "disabled": ((5,7,11,225), (25,31,37,190)),
    }
    fill, border = palette[state]
    image = Image.new("RGBA", size)
    top_left = cut if "top_left" in cuts else 0
    top_right = cut if "top_right" in cuts else 0
    bottom_right = cut if "bottom_right" in cuts else 0
    points = [
        (top_left, 0), (w-1-top_right, 0), (w-1, top_right),
        (w-1, h-1-bottom_right), (w-1-bottom_right, h-1), (0, h-1), (0, top_left),
    ]
    ImageDraw.Draw(image).polygon(points, fill=None if outline_only else fill, outline=border)
    return image


def shaped_frame(art, state):
    """Keep the atlas outline and dim the pinstripes beneath slot contents."""
    pixels = np.array(art)
    tint_frame(pixels, state)
    alpha = pixels[:, :, 3] > 0
    padded = np.pad(alpha, 1)
    inside = alpha & padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:]
    matte = np.array([11, 15, 21])
    contrast = np.where(inside[alpha], 0.24, 0.82)[:, None]
    pixels[alpha, :3] = np.rint(matte + contrast * (pixels[alpha, :3] - matte))
    return Image.fromarray(pixels)


def compose(frame_image, glyph):
    image = frame_image.copy()
    image.alpha_composite(glyph)
    return image


VITAL_COLORS = {"health": "#ff625c", "stamina": "#ffe637", "experience": "#41faff"}
VITAL_HEIGHTS = {"health": 8, "stamina": 6, "experience": 3}
PERCENT_GLYPHS = {
    "0": ("111", "101", "101", "101", "111"),
    "1": ("010", "110", "010", "010", "111"),
    "2": ("111", "001", "111", "100", "111"),
    "3": ("111", "001", "111", "001", "111"),
    "4": ("101", "101", "111", "001", "001"),
    "5": ("111", "100", "111", "001", "111"),
    "6": ("111", "100", "111", "101", "111"),
    "7": ("111", "001", "010", "010", "010"),
    "8": ("111", "101", "111", "101", "111"),
    "9": ("111", "101", "111", "001", "111"),
    "%": ("100", "001", "010", "100", "001"),
}


def add_health_readout(draw, percent):
    """Draw the percentage in a native 16x16 frame beside the bar."""
    draw.polygon([(0, 0), (12, 0), (15, 3), (15, 15), (0, 15)],
                 fill="#191b24", outline=VITAL_COLORS["health"])
    label = f"{percent}%"
    # Use a narrow '1' to keep 100% inside the border.
    letters = [("01", "11", "01", "01", "01") if character == "1" and percent == 100
               else PERCENT_GLYPHS[character] for character in label]
    x = (17 - sum(len(rows[0]) + 1 for rows in letters)) // 2
    for rows in letters:
        for y, row in enumerate(rows, 5):
            for dx, pixel in enumerate(row):
                if pixel == "1":
                    draw.point((x + dx, y), fill="#ffedea")
        x += len(rows[0]) + 1


def vital_meter(kind, fill_percent, show_readout=False):
    """Draw a 32-pixel track beside the optional health card or stamina bolt."""
    image = Image.new("RGBA", (56, 16))
    draw = ImageDraw.Draw(image)
    color = VITAL_COLORS[kind]
    height = VITAL_HEIGHTS[kind]
    top = (16 - height) // 2
    bottom = top + height - 1
    left, right = 24, 55
    track = [(left, top), (right, top), (right, bottom - 1),
             (right - 1, bottom), (left, bottom)]
    draw.polygon(track, fill="#141820", outline=color)
    width = round((right - left - 1) * fill_percent / 100)
    if width:
        draw.rectangle((left + 1, top + 1, left + width, bottom - 1), fill=color)
    if show_readout:
        add_health_readout(draw, fill_percent)
    elif kind == "stamina":
        draw.polygon([(19, 5), (22, 5), (20, 8), (22, 8),
                      (16, 12), (18, 9), (16, 9)], fill=color)
    return image


# Hit colors are mirrored in the CP13 zone selector.
DOLL_SIZE = (32, 64)  # DMI stores width before height.
DOLL_DMI = "health_doll_height64_width32"
DOLL_REFERENCE = ROOT / "icons/hud/HUB.dmi"
DOLL_HIT_COLORS = {
    "head": (17, 1, 1), "chest": (17, 1, 2), "l_arm": (17, 1, 3),
    "r_arm": (17, 1, 4), "l_leg": (17, 1, 5), "r_leg": (17, 1, 6),
    "neck": (17, 1, 7), "eyes": (17, 1, 8), "ears": (17, 1, 9),
    "nose": (17, 1, 10), "mouth": (17, 1, 11), "abdomen": (17, 1, 12),
    "groin": (17, 1, 13),
}
# Keep the visible aim points smaller than their clickable regions.
DOLL_FACE_MARKERS = {
    "eyes": ((13, 7), (17, 7)),
    "ears": ((10, 9), (10, 10), (20, 9), (20, 10)),
    "nose": ((15, 10), (15, 11)),
    "mouth": ((15, 14),),
    "neck": ((15, 17),),
}
DOLL_AIM_INK = (105, 226, 249, 255)
DOLL_AIM_HALO = (105, 226, 249, 128)
DOLL_AIM_SHADOW = (28, 64, 76, 192)


def doll_hit_zone(part, y):
    if part == "chest":
        if y >= 33:
            return "groin"
        if y >= 26:
            return "abdomen"
    return part


def doll_marker_halo(zone):
    points = DOLL_FACE_MARKERS[zone]
    halo = set()
    for x, y in points:
        halo.update(((x, y - 1), (x, y + 1), (x - 1, y), (x + 1, y)))
    if zone == "neck":
        halo.update(((14, 15), (16, 15), (14, 16), (16, 16), (14, 18), (16, 18)))
    return halo.difference(points)


def doll_interior(mask):
    padded = np.pad(mask, 1)
    return mask & padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:]


def doll_selection(mask, zone, outline_shape):
    selected = np.zeros((*mask.shape, 4), dtype=np.uint8)
    points = DOLL_FACE_MARKERS.get(zone)
    if points:
        for x, y in doll_marker_halo(zone):
            assert mask[y, x], f"Aim halo ({x}, {y}) is outside its hit zone."
            selected[y, x] = DOLL_AIM_HALO
        for x, y in points:
            assert mask[y, x], f"Aim point ({x}, {y}) is outside its hit zone."
            selected[y, x] = DOLL_AIM_INK
    else:
        interior = doll_interior(outline_shape)
        selected[mask & interior & ~doll_interior(interior)] = DOLL_AIM_SHADOW
        selected[mask & ~interior] = DOLL_AIM_INK
    return Image.fromarray(selected)


def doll_rows(first_row, spans):
    """Draw inclusive horizontal spans at the sprite's native pixel size."""
    mask = np.zeros((DOLL_SIZE[1], DOLL_SIZE[0]), dtype=bool)
    for row, (left, right) in enumerate(spans, start=first_row):
        mask[row, left:right + 1] = True
    return mask


def hub_doll_parts(reference):
    """Draw the widened silhouette with the reference aligned at its native scale."""
    source = Dmi.from_file(reference).get_state("usual").get_frame().convert("RGBA")
    if source.size != DOLL_SIZE:
        raise ValueError(f"{reference.name} needs a 32x64 neutral doll state")
    reference_pixels = Image.new("RGBA", DOLL_SIZE)
    reference_pixels.paste(source, (-1, -3))
    rgba = np.asarray(reference_pixels)
    reference_seams = (rgba[:, :, 3] == 125)
    head = doll_rows(4, [(13, 17), (12, 18)] + [(11, 19)] * 8
                     + [(12, 18), (13, 17), (14, 16), (14, 16)])
    chest = doll_rows(18, [(12, 18)] + [(11, 19)] * 9 + [(10, 20)] * 5
                      + [(9, 21)] * 2 + [(10, 20), (11, 19), (12, 18)])
    right_arm = doll_rows(16, [
        (8, 10), (7, 10), (6, 10), (6, 9), (5, 9),
        (5, 9), (4, 9), (4, 9), (4, 8), (3, 8),
        (3, 8), (3, 8), (2, 7), (2, 7), (2, 7),
        (2, 6), (1, 6), (1, 7), (1, 6), (2, 5),
    ])
    right_leg = doll_rows(37, [
        (8, 10), (7, 13), (7, 13), (7, 13), (7, 13), (7, 13),
        (7, 13), (7, 13), (7, 13), (7, 12), (7, 12), (8, 12),
        (8, 12), (8, 12), (8, 12), (8, 12), (8, 11), (8, 11),
        (8, 11), (7, 11), (6, 11), (4, 11), (4, 10),
    ])
    # Mirror around the central face pixel, leaving column 31 transparent.
    left_arm, left_leg = np.zeros_like(right_arm), np.zeros_like(right_leg)
    left_arm[:, :31] = right_arm[:, 30::-1]
    left_leg[:, :31] = right_leg[:, 30::-1]
    masks = {
        "head": head, "chest": chest,
        "l_arm": left_arm, "r_arm": right_arm,
        "l_leg": left_leg, "r_leg": right_leg,
    }
    parts = {}
    for zone, mask in masks.items():
        inside = doll_interior(mask)
        drawing = np.zeros_like(rgba)
        drawing[mask] = (40, 87, 118, 255)
        drawing[inside] = (76, 146, 182, 255)
        if zone != "head":
            drawing[inside & reference_seams] = (56, 111, 145, 255)
        else:
            crown = drawing[:9]
            crown[inside[:9]] = (90, 163, 198, 255)
        parts[zone] = Image.fromarray(drawing)
    return parts


def health_doll_states(reference):
    """Build the damage and targeting states from the same six body shapes."""
    size = DOLL_SIZE
    cuts = {
        "head": [(13, 8), (17, 12)], "chest": [(12, 23), (18, 30)],
        "l_arm": [(22, 18), (26, 27)], "r_arm": [(8, 18), (4, 27)],
        "l_leg": [(19, 42), (22, 52)], "r_leg": [(11, 42), (8, 52)],
    }
    inks = {
        "numb": (141, 157, 167),
        "hurt": (255, 210, 67),
        "severe": (255, 98, 92),
        "missing": (33, 33, 37),
    }
    blank = Image.new("RGBA", size)
    silhouette, hit_mask = blank.copy(), blank.copy()
    states = {"blank": blank, "silhouette": silhouette, "hit_mask": hit_mask}
    occupied = np.zeros((size[1], size[0]), dtype=bool)
    yy, xx = np.indices(occupied.shape)
    parts = hub_doll_parts(reference)
    for zone, part in parts.items():
        pixels = np.array(part)
        opaque = pixels[:, :, 3] > 0
        assert part.size == size and opaque.any() and not (occupied & opaque).any()
        occupied |= opaque
        silhouette.alpha_composite(part)
        for x, y in zip(xx[opaque], yy[opaque]):
            hit = doll_hit_zone(zone, y)
            hit_mask.putpixel((int(x), int(y)), (*DOLL_HIT_COLORS[hit], 255))

        states[f"{zone}_healthy"] = part
        luma = pixels[opaque, :3].mean(axis=1)
        light = np.clip((luma - 13) / 165, 0, 1)[:, None]
        for state, ink in inks.items():
            shaded = pixels.copy()
            shadow = np.array((5, 9, 13)) if state != "missing" else np.array((6, 7, 10))
            shaded[opaque, :3] = np.rint(shadow + light * (np.array(ink) - shadow))
            states[f"{zone}_{state}"] = Image.fromarray(shaded)

        disabled = np.zeros_like(pixels)
        disabled[opaque & ((xx - yy) % 4 == 0)] = (180, 204, 219, 220)
        states[f"{zone}_disabled"] = Image.fromarray(disabled)

        trauma = np.zeros_like(pixels)
        stripe = (xx + yy) % 5
        trauma[opaque & (stripe == 0)] = (13, 12, 16, 255)
        trauma[opaque & ((stripe == 1) | (stripe == 4))] = (245, 194, 54, 240)
        states[f"{zone}_trauma"] = Image.fromarray(trauma)

        cut = blank.copy()
        ImageDraw.Draw(cut).line(cuts[zone], fill="#901b2c")
        cut_pixels = np.array(cut)
        cut_pixels[~opaque] = 0
        assert np.count_nonzero(cut_pixels[:, :, 3]) >= 2, zone
        states[f"{zone}_cut"] = Image.fromarray(cut_pixels)
    left, top, right, bottom = silhouette.getbbox()
    assert 0 < left < right < size[0] and 0 < top < bottom < size[1], "The silhouette needs space around its edges."
    # Face markers and their halos are also the precise click areas.
    aim_surface = silhouette.copy()
    used_markers = set()
    for zone, points in DOLL_FACE_MARKERS.items():
        for x, y in set(points) | doll_marker_halo(zone):
            assert (x, y) not in used_markers, f"Overlapping face hit zones at ({x}, {y})."
            used_markers.add((x, y))
            hit_mask.putpixel((x, y), (*DOLL_HIT_COLORS[zone], 255))
            if not occupied[y, x]:
                assert zone == "ears", f"{zone} hit point ({x}, {y}) is outside the body."
                aim_surface.putpixel((x, y), (0, 0, 0, 1))
    states["aim_surface"] = aim_surface
    hit_pixels = np.asarray(hit_mask)[:, :, :3]
    for zone, color in DOLL_HIT_COLORS.items():
        precise = np.all(hit_pixels == color, axis=2)
        assert precise.any(), f"Missing targeting area: {zone}"
        outline_shape = np.asarray(parts["head"].getchannel("A")) > 0 if zone == "head" else precise
        states[f"{zone}_selected"] = doll_selection(precise, zone, outline_shape)
    return states


def inventory_glyphs(source_dir):
    """Keep familiar inventory silhouettes, independently of frames and items."""
    source = Dmi.from_file(source_dir / "inventory_base.dmi")
    states = {s.name: s.get_frame().convert("RGBA") for s in source.states}
    glyphs = {}
    for name in ("uniform", "suit", "back", "id", "belt", "mask", "glasses", "ears", "head", "suit_storage", "pocket", "gloves", "shoes", "neck"):
        glyphs[name] = tg_extract(states[name], SLOT_PALETTE)

    # Native CP13-only slots have no corresponding core HUD silhouette.
    shapes = {
        "pants": [(9,5),(22,5),(24,27),(17,27),(16,16),(14,27),(7,27)],
        "undershirt": [(10,5),(13,5),(13,10),(18,10),(18,5),(21,5),(23,14),(21,18),(22,27),(9,27),(10,18),(8,14)],
        "underwear": [(7,9),(24,9),(23,16),(19,22),(12,22),(8,16)],
        "tights": [(10,4),(21,4),(22,24),(26,25),(26,28),(19,28),(16,14),(14,27),(6,27),(6,24),(10,23)],
        "shoulder_left": [(5,11),(9,7),(21,7),(26,12),(24,21),(17,23),(8,20)],
    }
    for name, points in shapes.items():
        mask = Image.new("L", (32,32))
        ImageDraw.Draw(mask).polygon(points, fill=255)
        image = relief(mask, SLOT_PALETTE)
        draw = ImageDraw.Draw(image)
        # Broad shaded material and dark seams, like TG's filled slot sprites.
        interior = np.array(image)
        occupied = np.asarray(mask) > 0
        rows, cols = np.indices(occupied.shape)
        interior[occupied & (cols < 14) & (rows > 9)] = SLOT_PALETTE[1]
        image = Image.fromarray(interior)
        draw = ImageDraw.Draw(image)
        if name in ("pants", "underwear", "tights"):
            draw.line((10 if name != "underwear" else 8, 9 if name != "tights" else 8, 21 if name != "underwear" else 23, 9 if name != "tights" else 8), fill=SLOT_PALETTE[1])
        if name == "shoulder_left":
            draw.line([(9,12),(20,12),(23,15)], fill=SLOT_PALETTE[1])
        glyphs[name] = image
    glyphs["shoulder_right"] = glyphs["shoulder_left"].transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    glyphs["occupied"] = Image.new("RGBA", (32,32))
    return glyphs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", action="store_true", help="Write a reference catalogue under build/cp13-hud")
    parser.add_argument("--export-pngs", action="store_true", help="Export individual states under build/cp13-hud/native")
    args = parser.parse_args()
    source_dir = OUTPUT / "sources" / "contour"
    ui_sheet = Dmi.from_file(source_dir / "ui.dmi")
    # The artist's sheet has repeated state names. Use its authored cell order.
    frame_art = {
        (16, False): ui_sheet.states[22].get_frame().crop((8, 8, 24, 24)),
        (16, True): ui_sheet.states[15].get_frame().crop((8, 8, 24, 24)),
        (32, False): ui_sheet.states[21].get_frame(),
        (32, True): ui_sheet.states[5].get_frame(),
    }
    # The sheet has duplicate state names, so use the authored order of its corners.
    frame_shapes = {
        "cut_top_left": (11, 1),
        "cut_top_right": (12, 2),
        "cut_bottom_left": (13, 3),
        "cut_bottom_right": (14, 4),
        "square": (15, 5),
    }
    settings = json.loads((source_dir / "grid.json").read_text(encoding="utf-8"))
    contours = {name: contour_glyph(source_dir, spec) for name, spec in settings.items()}
    glyphs = dict.fromkeys((
        "language", "craft", "navigate", "area_create", "emote", "resist",
        "swap", "throw", "drop", "memories", "sleep",
    ))
    glyphs.update({name: contours[name] for name in ("swap", "throw", "drop", "sleep")})
    tg_states = {s.name:s.get_frame() for s in Dmi.from_file(source_dir / "inventory_base.dmi").states}
    for name, state in (("language","talk_wheel"),("craft","craft"),("navigate","navigate"),("area_create","area_edit"),("memories","memories")):
        glyphs[name] = center_native(tg_extract(tg_states[state], include_shadows=True), (16,16))
    for name in ("swap","throw","drop","sleep"):
        glyphs[name] = relief(glyphs[name].getchannel("A"))
    glyphs["resist"] = tg_item(Image.open(source_dir / "tg/handcuff.png"), (16,16))
    # A filled expression tile retains the familiar face instead of a wire icon.
    face = Image.new("L", (16,16))
    ImageDraw.Draw(face).polygon([(5,3),(10,3),(12,5),(12,10),(10,12),(5,12),(3,10),(3,5)], fill=255)
    glyphs["emote"] = relief(face)
    face_draw = ImageDraw.Draw(glyphs["emote"])
    face_draw.line((5,6,6,6), fill=TG_PALETTE[0])
    face_draw.line((9,6,10,6), fill=TG_PALETTE[0])
    face_draw.line([(5,9),(6,10),(9,10),(10,9)], fill=TG_PALETTE[0])
    glyphs["throw_combat"] = combat_tint(glyphs["throw"])
    glyphs["act_throw"] = glyphs["throw"].copy()
    glyphs["act_throw_on"] = glyphs["throw_combat"].copy()
    for alias, original in (("act_resist_on", "resist"), ("act_sleep_flick", "sleep")):
        glyphs[alias] = combat_tint(glyphs[original])
    glyphs = {name: clean_pixels(image) for name, image in glyphs.items()}
    glyphs["arrow_up"] = vertical_arrow()
    glyphs["arrow_down"] = glyphs["arrow_up"].transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    write_dmi(OUTPUT, "glyphs_16x16", (16,16), glyphs)

    large = {name: contours[name] for name in ("equipment", "underwear", "accessories")}
    large["memories"] = center_native(tg_extract(tg_states["memories"], include_shadows=True), (32,32))
    write_dmi(OUTPUT, "glyphs_32x32", (32,32), large)

    inventory = inventory_glyphs(source_dir)
    write_dmi(OUTPUT, "inventory_32x32", (32,32), inventory)

    meters = {
        f"{kind}_{percent}": vital_meter(kind, percent)
        for kind in ("health", "stamina", "experience")
        for percent in range(101)
    }
    meters.update({f"health_{percent}_hover": vital_meter("health", percent, show_readout=True)
                   for percent in range(101)})
    write_dmi(OUTPUT, "vital_meters_56x16", (56, 16), meters)

    doll = health_doll_states(DOLL_REFERENCE)
    write_dmi(OUTPUT, DOLL_DMI, DOLL_SIZE, doll)

    movement = {}
    lettering = json.loads((source_dir / "lettering.json").read_text(encoding="utf-8"))
    poses = {"walk": contours["walk"], "run": wordmark("RUN", lettering), "rest": wordmark("REST", lettering)}
    for body in ("human", "anthro"):
        for pose, image in poses.items():
            movement[f"{pose}_{body}"] = image.copy()
    movement["jump"] = wordmark("JUMP", lettering)
    movement["stealth"] = wordmark("STEALTH", lettering["compact"])
    movement["fight"] = wordmark("FIGHT", lettering, ACCENT)
    movement["fight_active"] = wordmark("FIGHT", lettering)
    write_dmi(OUTPUT, "movement_32x16", (32,16), movement)

    frames = {}
    for size in ((16,16), (32,16), (32,32), (16,32), (24,16), (24,32)):
        keys = ("idle", "hover", "active", "combat", "disabled")
        if size in ((32,16), (24,16)):
            states = {key: classic_frame(size, key) for key in keys}
        else:
            states = {key: frame(frame_art, size, key, dim_idle=size != (24,32)) for key in keys}
        if size == (32,32):
            states.update({f"classic_{key}": classic_frame(size, key) for key in ("idle", "hover", "active")})
        states.update({"outline": states["idle"].copy(), "grid": states["idle"].copy()})
        if size == (24,32):
            states["buff"] = classic_frame(size, "active")
            states["debuff"] = classic_frame(size, "combat")
        if size == (16,32):
            states["buff"] = states["hover"].copy()
            states["debuff"] = states["combat"].copy()
            states["split"] = Image.new("RGBA", size)
            states["split"].alpha_composite(classic_frame((16,16), "idle", cuts=("top_right",)), (0,0))
            states["split"].alpha_composite(classic_frame((16,16), "idle", cuts=("bottom_right",)), (0,16))
        if size in ((16,16), (32,32)):
            for shape, (small_cell, large_cell) in frame_shapes.items():
                art = ui_sheet.states[small_cell if size[0] == 16 else large_cell].get_frame()
                if size[0] == 16:
                    art = art.crop((8, 8, 24, 24))
                variants = ("idle", "hover") if size[0] == 16 else ("idle", "hover", "active")
                for state in variants:
                    states[f"{shape}_{state}"] = shaped_frame(art, state)
        frames[size] = states
        write_dmi(OUTPUT, f"frames_{size[0]}x{size[1]}", size, states)

    up = glyphs["arrow_up"]
    down = glyphs["arrow_down"]
    floor = Image.new("RGBA", (16,32))
    floor.alpha_composite(down, (0,16))
    floor.alpha_composite(up, (0,0))
    # DM's y-axis starts at the bottom, so the top image is the UP region.
    write_dmi(OUTPUT, "floor_16x32", (16,32), {"floor_change_v": floor})
    frames[(32,32)]["reserved"] = frames[(32,32)]["hover"].copy()
    frames[(32,32)]["scroll_up"] = compose(frames[(32,32)]["idle"], fit(up.crop(up.getbbox()), (32,32), (10,14)))
    frames[(32,32)]["scroll_down"] = compose(frames[(32,32)]["idle"], fit(down.crop(down.getbbox()), (32,32), (10,14)))
    write_dmi(OUTPUT, "frames_32x32", (32,32), frames[(32,32)])

    hands = {}
    for side in ("l", "r"):
        hands[f"hand_{side}"] = contours["hand"].transpose(Image.Transpose.FLIP_LEFT_RIGHT) if side == "l" else contours["hand"].copy()
        hands[f"{side}handactive"] = frame(frame_art, (32,32), "active", outline_only=True)
    write_dmi(OUTPUT, "hands_32x32", (32,32), hands)

    all_sets = {"glyphs_16x16": glyphs, "glyphs_32x32": large, "movement_32x16": movement, "hands_32x32": hands, "floor_16x32": {"floor_change_v": floor}}
    all_sets["inventory_32x32"] = inventory
    all_sets.update({f"frames_{size[0]}x{size[1]}": states for size, states in frames.items()})
    entries = []
    for group, states in all_sets.items():
        if args.export_pngs:
            group_dir = REVIEW_OUTPUT / "native" / group
            group_dir.mkdir(parents=True, exist_ok=True)
        for state, image in states.items():
            if args.export_pngs:
                image.save(group_dir / f"{state}.png")
            if not group.startswith("frames_"):
                entries.append((state, image))
    entries.extend((f"frame_{w}x{h}_{state}", states[state]) for (w,h), states in frames.items() for state in ("idle", "hover", "active"))
    if args.preview:
        REVIEW_OUTPUT.mkdir(parents=True, exist_ok=True)
        font = ImageFont.truetype("C:/Windows/Fonts/consola.ttf", 14)
        preview = Image.new("RGB", (960, ((len(entries)+5)//6)*148+50), "#05080d")
        draw = ImageDraw.Draw(preview)
        draw.text((16,12), "CP13 / native DMI states / enlarged 3x, nearest", font=font, fill="#91b8c2")
        for index, (name, image) in enumerate(entries):
            x, y = (index%6)*160+12, (index//6)*148+52
            draw.text((x,y), name, font=font, fill="#91b8c2")
            draw.text((x,y+19), f"{image.width}x{image.height}", font=font, fill="#78909a")
            preview.paste(image.resize((image.width*3, image.height*3), Image.Resampling.NEAREST), (x+24,y+40), image.resize((image.width*3,image.height*3), Image.Resampling.NEAREST))
        preview.save(REVIEW_OUTPUT / "catalogue.png")
    manifest = {
        "style_sources": ["tgui/packages/tgui/styles/interfaces/CyberpunkPanel.scss:.StyleGuide", "tgui/packages/tgui-panel/styles/themes/cyberpunk.scss"],
        "method": "TG Midnight filled sprite construction: original inventory pixels darkened, original TG small controls, shaded five-ink cyberpunk hands/equipment and relief pixel lettering; equipment frames from the supplied ui.dmi and original CP13 movement/action frames",
        "max_colors_per_glyph": 5,
        "glyph_palette": ["#%02x%02x%02x" % color[:3] for color in GLYPH_PALETTE],
        "hand_palette": ["#%02x%02x%02x" % color[:3] for color in HAND_PALETTE],
        "slot_palette": ["#%02x%02x%02x" % color[:3] for color in SLOT_PALETTE],
        "palette": {"accent": "#be485b", "panel": "#07090e", "idle_border": "#3d1e29", "active_border": "#376975"},
        "sources": {p.relative_to(OUTPUT / "sources").as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((OUTPUT / "sources").rglob("*")) if p.is_file()},
        "doll_reference": {"path": DOLL_REFERENCE.relative_to(ROOT).as_posix(), "sha256": hashlib.sha256(DOLL_REFERENCE.read_bytes()).hexdigest()},
        "dmi": {},
    }
    for path in sorted(OUTPUT.glob("*.dmi")):
        dmi = Dmi.from_file(path)
        manifest["dmi"][path.name] = {
            "width": dmi.width, "height": dmi.height,
            "states": [s.name for s in dmi.states],
            "rgba_sha256": {s.name: hashlib.sha256(s.get_frame().tobytes()).hexdigest() for s in dmi.states},
        }
    (OUTPUT / "manifest.json").write_text(json.dumps(manifest, indent=2)+"\n", encoding="utf-8", newline="\n")
    print(f"Built and RGBA-roundtrip-verified {len(manifest['dmi'])} DMI files")
    for name, info in manifest["dmi"].items():
        print(f"{name}: {info['width']}x{info['height']}, {len(info['states'])} states")


if __name__ == "__main__":
    main()
