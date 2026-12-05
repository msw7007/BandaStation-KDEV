"""Offline asset checks; these do not launch BYOND or replace runtime tests."""

import hashlib
import json
import unittest

import numpy as np
from PIL import Image

from build_cp13_hud import (
    DOLL_AIM_HALO, DOLL_AIM_INK, DOLL_DMI, DOLL_FACE_MARKERS, DOLL_HIT_COLORS,
    DOLL_SIZE, OUTPUT, doll_marker_halo,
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
                    image = state.get_frame().convert("RGBA")
                    self.assertEqual((state.dirs, state.framecount), (1, 1))
                    self.assertEqual(hashlib.sha256(image.tobytes()).hexdigest(), info["rgba_sha256"][state.name])
                    if (name, state.name) in {("inventory_32x32.dmi", "occupied"), (f"{DOLL_DMI}.dmi", "blank")}:
                        self.assertIsNone(image.getbbox())
                    else:
                        self.assertIsNotNone(image.getbbox())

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
        self.assertEqual((bool(buff[0, 0]), bool(buff[0, -1])), (False, True))
        self.assertEqual((bool(buff[-1, 0]), bool(buff[-1, -1])), (True, False))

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
        self.assertEqual(frames["silhouette"].getbbox(), (1, 4, 30, 60))
        silhouette = np.asarray(frames["silhouette"])
        body = silhouette[:, :, 3] > 0
        np.testing.assert_array_equal(body[:, :31], body[:, 30::-1])
        self.assertTrue(body[6:14, 11:20].all())
        self.assertTrue(body[16:18, 14:17].all())
        self.assertFalse(body[19:24, [10, 20]].any())
        self.assertEqual(np.count_nonzero(body[25, :10]), 6)
        self.assertEqual(np.count_nonzero(body[40, :15]), 7)
        hit = np.asarray(frames["hit_mask"])
        aim_surface = np.asarray(frames["aim_surface"])
        hit_area = hit[:, :, 3] > 0
        np.testing.assert_array_equal(aim_surface[:, :, 3] > 0, hit_area)
        np.testing.assert_array_equal(aim_surface[body], silhouette[body])
        self.assertTrue(np.all(aim_surface[hit_area & ~body, 3] == 1))
        external_colors = {tuple(rgb) for rgb in hit[hit_area & ~body, :3]}
        self.assertEqual(external_colors, {DOLL_HIT_COLORS["ears"]})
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
                visible = selected[:, :, 3] > 0
                self.assertTrue(visible.any())
                self.assertFalse(np.any(visible & ~area))
                if zone in DOLL_FACE_MARKERS:
                    highlight = np.all(selected == DOLL_AIM_INK, axis=2)
                    halo = np.all(selected == DOLL_AIM_HALO, axis=2)
                    self.assertEqual({(x, y) for y, x in zip(*np.where(highlight))}, set(DOLL_FACE_MARKERS[zone]))
                    self.assertEqual({(x, y) for y, x in zip(*np.where(halo))}, doll_marker_halo(zone))
                    np.testing.assert_array_equal(visible, area)
        self.assertEqual(DOLL_FACE_MARKERS["eyes"], ((13, 7), (17, 7)))
        self.assertEqual(doll_marker_halo("eyes"), {
            (13, 6), (13, 8), (12, 7), (14, 7),
            (17, 6), (17, 8), (16, 7), (18, 7),
        })
        self.assertEqual(tuple(hit[7, 15, :3]), DOLL_HIT_COLORS["head"])
        self.assertEqual(DOLL_FACE_MARKERS["nose"], ((15, 10), (15, 11)))
        self.assertEqual(len(DOLL_FACE_MARKERS["ears"]), 4)
        self.assertEqual(DOLL_FACE_MARKERS["mouth"], ((15, 14),))
        self.assertTrue(np.all(hit[15, [14, 16], :3] == DOLL_HIT_COLORS["neck"]))
        self.assertTrue(np.all(hit[18, 14:17, :3] == DOLL_HIT_COLORS["neck"]))

    def test_active_hand_outline_does_not_cover_items(self):
        hands = Dmi.from_file(OUTPUT / "hands_32x32.dmi")
        for state in hands.states:
            if state.name.endswith("handactive"):
                self.assertIsNone(state.get_frame().crop((4,4,28,28)).getbbox())


if __name__ == "__main__":
    unittest.main(verbosity=2)
