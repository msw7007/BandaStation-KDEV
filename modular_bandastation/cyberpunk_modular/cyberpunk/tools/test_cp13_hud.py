"""Offline asset checks; these do not launch BYOND or replace runtime tests."""

import hashlib
import json
import unittest

import numpy as np
from PIL import Image

from build_cp13_hud import (
    DOLL_DMI, DOLL_FACE_MARKERS, DOLL_GROIN_FILL_ALPHA, DOLL_HIT_COLORS, DOLL_HOVER_HALO, DOLL_HOVER_INK,
    DOLL_OUTLINE_ALPHA,
    DOLL_SELECTED_INK, DOLL_SIZE, OUTPUT, VITAL_COLORS, VITAL_DMI, VITAL_PULSE_DMI, VITAL_TRACK_X,
    doll_interior, doll_marker_halo, vital_art,
)
from tools.dmi import Dmi


class HudAssetTests(unittest.TestCase):
    def test_each_glyph_uses_at_most_five_opaque_colors(self):
        for group in ("glyphs_16x16", "glyphs_32x32", "hands_32x32", "movement_32x16", "floor_16x32", "inventory_32x32"):
            for state in Dmi.from_file(OUTPUT / f"{group}.dmi").states:
                if state.name.endswith("handactive"):
                    continue  # Frame transparency is independent of glyph artwork.
                with self.subTest(group=group, state=state.name):
                    pixels = np.asarray(state.get_frame().convert("RGBA"))
                    self.assertTrue(set(np.unique(pixels[:, :, 3])) <= {0, 255})
                    visible = pixels[pixels[:, :, 3] != 0]
                    self.assertLessEqual(len({tuple(pixel) for pixel in visible}), 5)

    def test_dmi_states_match_manifest(self):
        manifest = json.loads((OUTPUT / "manifest.json").read_text())
        for name, info in manifest["dmi"].items():
            dmi = Dmi.from_file(OUTPUT / name)
            self.assertEqual((dmi.width, dmi.height), (info["width"], info["height"]))
            self.assertEqual([s.name for s in dmi.states], info["states"])
            for state in dmi.states:
                with self.subTest(dmi=name, state=state.name):
                    frames = [frame.convert("RGBA") for frame in state.frames]
                    animated = name == f"{VITAL_PULSE_DMI}.dmi" and state.name != "blank"
                    self.assertEqual((state.dirs, state.framecount), (1, 9 if animated else 1))
                    digest = hashlib.sha256(b"".join(frame.tobytes() for frame in frames)).hexdigest()
                    self.assertEqual(digest, info["rgba_sha256"][state.name])
                    blank = (name, state.name) in {
                        ("inventory_32x32.dmi", "occupied"),
                        (f"{DOLL_DMI}.dmi", "blank"),
                        (f"{VITAL_PULSE_DMI}.dmi", "blank"),
                    }
                    self.assertTrue(all((image.getbbox() is None) == blank for image in frames))
                    if animated:
                        self.assertEqual(len(set(frame.tobytes() for frame in frames)), 9)
                        self.assertEqual(state.delays, [1] * 9)

    def test_vitals_keep_source_frame_and_track_geometry(self):
        meters = Dmi.from_file(OUTPUT / f"{VITAL_DMI}.dmi")
        for kind, color in VITAL_COLORS.items():
            previous = -1
            full_color = np.array([*bytes.fromhex(color[1:]), 255])
            for percent in range(101):
                frame = meters.get_state(f"{kind}_{percent}").get_frame()
                track = frame.crop((VITAL_TRACK_X, 0, meters.width, meters.height))
                left, _, right, _ = track.getbbox()
                self.assertEqual(right - left, 32)
                filled = np.count_nonzero(np.all(np.asarray(track) == full_color, axis=2))
                self.assertGreaterEqual(filled, previous)
                if percent == 0:
                    self.assertEqual(filled, 0)
                previous = filled
            self.assertGreater(filled, 30)
        tracks, _, badge, _ = vital_art()
        for kind, y in (("experience", 0), ("health", 4)):
            empty = meters.get_state(f"{kind}_0").get_frame()
            track = empty.crop((18, y, 50, y + tracks[kind].height))
            source = Image.alpha_composite(Image.new("RGBA", track.size), tracks[kind])
            self.assertEqual(track.tobytes(), source.tobytes())
        source_badge = Image.alpha_composite(Image.new("RGBA", badge.size), badge)
        for percent in (0, 56, 100):
            frame = meters.get_state(f"health_{percent}").get_frame()
            self.assertEqual(frame.crop((0, 0, 17, 17)).tobytes(), source_badge.tobytes())
        left, top, right, bottom = meters.get_state("skull").get_frame().getbbox()
        self.assertTrue(0 < left < right < 17 and 0 < top < bottom < 17)

    def test_stamina_segments_stay_separate_at_full_stamina(self):
        meters = Dmi.from_file(OUTPUT / f"{VITAL_DMI}.dmi")
        for percent in (0, 59, 100):
            frame = np.asarray(meters.get_state(f"stamina_{percent}").get_frame())
            alpha_columns = np.any(frame[:, :, 3] > 0, axis=0)
            changes = np.diff(np.pad(alpha_columns.astype(int), 1))
            np.testing.assert_array_equal(np.flatnonzero(changes == 1), (18, 22, 26, 30, 35, 39, 43, 47))
            np.testing.assert_array_equal(np.flatnonzero(changes == -1), (21, 25, 29, 33, 38, 42, 46, 50))
            cyan = np.array([*bytes.fromhex(VITAL_COLORS["stamina"][1:]), 255])
            self.assertEqual(np.count_nonzero(np.all(frame[12] == cyan, axis=1)), 3 * round(percent * 8 / 100))

    def test_source_hashes(self):
        manifest = json.loads((OUTPUT / "manifest.json").read_text())
        for name, expected in manifest["sources"].items():
            self.assertEqual(hashlib.sha256((OUTPUT / "sources" / name).read_bytes()).hexdigest(), expected)

    def test_clean_symmetric_floor_arrows(self):
        floor = Dmi.from_file(OUTPUT / "floor_16x32.dmi").states[0].get_frame()
        up, down = floor.crop((0,0,16,16)), floor.crop((0,16,16,32))
        self.assertEqual(up.tobytes(), up.transpose(Image.Transpose.FLIP_LEFT_RIGHT).tobytes())
        self.assertEqual(up.tobytes(), down.transpose(Image.Transpose.FLIP_TOP_BOTTOM).tobytes())
        mask = np.array(up)[:,:,3] > 0
        self.assertEqual(mask.sum(axis=1).tolist(), [0,0,0,2,4,6,8,2,2,2,2,2,2,0,0,0])
        self.assertEqual(np.where(mask[7:13])[1].min(), 7)
        self.assertEqual(np.where(mask[7:13])[1].max(), 8)

    def test_floor_frame_cuts_face_outward(self):
        states = {state.name: state.get_frame() for state in Dmi.from_file(OUTPUT / "frames_16x32.dmi").states}
        split_alpha = np.asarray(states["split"].getchannel("A"))
        self.assertGreater(np.count_nonzero(split_alpha[:5, -1] == 0), 0)
        self.assertGreater(np.count_nonzero(split_alpha[-5:, -1] == 0), 0)
        self.assertTrue(np.all(split_alpha[:, 0] > 0))
        self.assertTrue(np.all(split_alpha[15:17, :] > 0))

    def test_status_frames_share_the_movement_button_corner_shape(self):
        states = {state.name: state.get_frame() for state in Dmi.from_file(OUTPUT / "frames_24x32.dmi").states}
        buff = np.asarray(states["buff"].getchannel("A")) > 0
        debuff = np.asarray(states["debuff"].getchannel("A")) > 0
        np.testing.assert_array_equal(buff, debuff)
        self.assertEqual(states["buff"].getbbox(), (1, 3, 23, 29))
        self.assertEqual((bool(buff[3, 1]), bool(buff[3, -2])), (False, True))
        self.assertEqual((bool(buff[-4, 1]), bool(buff[-4, -2])), (True, False))

    def test_no_detached_single_pixel_glyphs(self):
        dmi = Dmi.from_file(OUTPUT / "glyphs_16x16.dmi")
        for state in dmi.states:
            mask = np.array(state.get_frame())[:,:,3] > 0
            padded = np.pad(mask, 1)
            neighbors = np.zeros(mask.shape, dtype=np.uint8)
            for dy in range(3):
                for dx in range(3):
                    if dx != 1 or dy != 1:
                        neighbors += padded[dy:dy+16, dx:dx+16]
            with self.subTest(state=state.name):
                self.assertFalse(np.any(mask & (neighbors == 0)))

    def test_native_flick_and_scroll_contracts(self):
        glyphs = Dmi.from_file(OUTPUT / "glyphs_16x16.dmi")
        self.assertTrue({"act_throw", "act_throw_on", "act_resist_on", "act_sleep_flick", "arrow_up", "arrow_down"} <= {s.name for s in glyphs.states})
        frames = Dmi.from_file(OUTPUT / "frames_32x32.dmi")
        self.assertTrue({"scroll_up", "scroll_down", "reserved"} <= {s.name for s in frames.states})

    def test_precise_doll_regions_and_visible_size(self):
        doll = Dmi.from_file(OUTPUT / f"{DOLL_DMI}.dmi")
        frames = {state.name: state.get_frame() for state in doll.states}
        self.assertEqual((doll.width, doll.height), DOLL_SIZE)
        self.assertEqual(frames["silhouette"].getbbox(), (0, 0, 32, 38))
        silhouette = np.asarray(frames["silhouette"])
        body = silhouette[:, :, 3] > 0
        np.testing.assert_array_equal(body, body[:, ::-1])
        self.assertFalse(body[13:15, [9, 22]].any())
        self.assertTrue(body[19, [0, 31]].all())
        self.assertEqual(np.count_nonzero(body[24, :16]), 6)
        self.assertFalse(body[23:, 15:17].any())
        self.assertTrue(body[37].any())
        for leg in ("l_leg", "r_leg"):
            _, top, _, bottom = frames[f"{leg}_healthy"].getbbox()
            self.assertEqual(bottom - top, 15)
        for zone, points in DOLL_FACE_MARKERS.items():
            for point in points:
                self.assertEqual(frames["hit_mask"].getpixel(point)[:3], DOLL_HIT_COLORS[zone])
        hit = np.asarray(frames["hit_mask"])
        aim_surface = np.asarray(frames["aim_surface"])
        hit_area = hit[:, :, 3] > 0
        np.testing.assert_array_equal(aim_surface[:, :, 3] > 0, hit_area)
        self.assertTrue(np.all(aim_surface[hit_area, 3] == 1))
        external_colors = {tuple(rgb) for rgb in hit[hit_area & ~body, :3]}
        self.assertEqual(external_colors, {DOLL_HIT_COLORS["ears"], DOLL_HIT_COLORS["groin"]})
        healthy = Image.new("RGBA", (doll.width, doll.height))
        for zone in ("head", "chest", "r_arm", "l_arm", "r_leg", "l_leg"):
            healthy.alpha_composite(frames[f"{zone}_healthy"])
            for state in ("numb", "hurt", "severe", "missing"):
                self.assertEqual(frames[f"{zone}_{state}"].getchannel("A"), frames[f"{zone}_healthy"].getchannel("A"))
        self.assertEqual(healthy.tobytes(), frames["silhouette"].tobytes())
        for zone, color in DOLL_HIT_COLORS.items():
            with self.subTest(zone=zone):
                area = np.all(hit[:, :, :3] == color, axis=2)
                selected = np.asarray(frames[f"{zone}_selected"])
                hover = np.asarray(frames[f"{zone}_hover"])
                visible = selected[:, :, 3] > 0
                self.assertTrue(visible.any())
                self.assertTrue(area.any())
                np.testing.assert_array_equal(visible, hover[:, :, 3] > 0)
                if zone in DOLL_FACE_MARKERS:
                    hit_points = set(DOLL_FACE_MARKERS[zone])
                    for frame, ink in ((selected, DOLL_SELECTED_INK), (hover, DOLL_HOVER_INK)):
                        highlight = np.all(frame == ink, axis=2)
                        self.assertEqual({(x, y) for y, x in zip(*np.where(highlight))}, hit_points)
                    halo = np.all(hover == DOLL_HOVER_HALO, axis=2)
                    self.assertEqual({(x, y) for y, x in zip(*np.where(halo))}, doll_marker_halo(zone))
                else:
                    if zone != "groin":
                        self.assertFalse(np.any(visible & ~body))
                    expected_alpha = {DOLL_OUTLINE_ALPHA, DOLL_GROIN_FILL_ALPHA} if zone == "groin" else {DOLL_OUTLINE_ALPHA}
                    self.assertEqual(set(hover[visible, 3]), expected_alpha)
                    if zone in ("head", "l_arm", "r_arm", "l_leg", "r_leg"):
                        shape = np.asarray(frames[f"{zone}_healthy"].getchannel("A")) > 0
                        expected = shape & ~doll_interior(shape)
                        if zone == "head":
                            expected[7] &= shape[6]
                        np.testing.assert_array_equal(visible, expected)
                        if zone in ("l_arm", "r_arm"):
                            spans = [np.flatnonzero(row)[[0, -1]] for row in shape if row.any()]
                            self.assertTrue(np.all(np.abs(np.diff(spans, axis=0)) <= 1))
                    if zone == "groin":
                        self.assertFalse(np.any(visible & ~area))
                        column_edges = [np.flatnonzero(visible[:, x])[[0, -1]] for x in range(10, 22)]
                        np.testing.assert_array_equal(np.array(column_edges)[:, 1],
                                                      (21, 21, 22, 22, 23, 23, 23, 23, 22, 22, 21, 21))
                        self.assertEqual(frames["groin_hover"].getbbox(), (10, 19, 22, 24))
                        self.assertGreater(np.count_nonzero(visible), 24)
        self.assertEqual(DOLL_FACE_MARKERS["eyes"], ((13, 3), (18, 3)))
        self.assertEqual(doll_marker_halo("eyes"), {
            (13, 2), (13, 4), (12, 3), (14, 3),
            (18, 2), (18, 4), (17, 3), (19, 3),
        })
        self.assertEqual(DOLL_FACE_MARKERS["ears"], ((12, 3), (12, 4), (19, 3), (19, 4)))
        self.assertEqual(DOLL_FACE_MARKERS["nose"], ((15, 4), (16, 4), (15, 5), (16, 5)))
        self.assertEqual(DOLL_FACE_MARKERS["mouth"], ((15, 7), (16, 7)))
        self.assertTrue(np.all(hit[8:10, 12:20, :3] == DOLL_HIT_COLORS["neck"]))
        self.assertEqual(frames["neck_hover"].getbbox(), (12, 4, 20, 10))
        self.assertTrue(np.asarray(frames["neck_hover"])[4, 12:20, 3].all())
        jaw = np.asarray(frames["head_hover"])[7, :, 3] > 0
        np.testing.assert_array_equal(np.flatnonzero(jaw), np.arange(13, 19))
        chest = np.asarray(frames["chest_hover"])[:, :, 3] > 0
        abdomen = np.asarray(frames["abdomen_hover"])[:, :, 3] > 0
        np.testing.assert_array_equal(np.flatnonzero(chest[15]), (14, 15, 16, 17))
        np.testing.assert_array_equal(np.flatnonzero(abdomen[12]), (14, 15, 16, 17))
        np.testing.assert_array_equal(np.flatnonzero(chest[14]), (10, 11, 12, 13, 18, 19, 20, 21))
        np.testing.assert_array_equal(np.flatnonzero(abdomen[13]), (10, 11, 12, 13, 18, 19, 20, 21))

    def test_active_hand_outline_does_not_cover_items(self):
        hands = Dmi.from_file(OUTPUT / "hands_32x32.dmi")
        for state in hands.states:
            if state.name.endswith("handactive"):
                self.assertIsNone(state.get_frame().crop((4,4,28,28)).getbbox())


if __name__ == "__main__":
    unittest.main(verbosity=2)
