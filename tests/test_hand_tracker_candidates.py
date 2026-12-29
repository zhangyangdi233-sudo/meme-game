#!/usr/bin/env python3
"""Deterministic camera-source candidate tests without opening camera hardware."""

from __future__ import annotations

import importlib.util
import os
import unittest
from pathlib import Path
from unittest import mock


PROJECT_DIR = Path(__file__).resolve().parents[1]
TRACKER_PATH = PROJECT_DIR / "framework" / "integrations" / "hand_tracking" / "hand_tracker.py"
SPEC = importlib.util.spec_from_file_location("babel_hand_tracker", TRACKER_PATH)
assert SPEC is not None and SPEC.loader is not None
TRACKER = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(TRACKER)


class CameraCandidateTests(unittest.TestCase):
    def test_empty_macos_profiler_still_probes_phone_slots(self) -> None:
        with mock.patch.object(TRACKER.sys, "platform", "darwin"), mock.patch.object(
            TRACKER, "_macos_camera_devices", return_value=[]
        ), mock.patch.dict(os.environ, {}, clear=True):
            self.assertEqual(TRACKER._camera_candidates("computer", 0), [0])
            self.assertEqual(TRACKER._camera_candidates("phone", 0), [1, 2, 3, 4, 5])

    def test_macos_phone_match_is_first_and_computer_zero_is_excluded(self) -> None:
        devices = [
            {"_name": "FaceTime HD Camera"},
            {"_name": "Zhang's iPhone Camera", "spcamera_model-id": "Continuity Camera"},
        ]
        with mock.patch.object(TRACKER.sys, "platform", "darwin"), mock.patch.object(
            TRACKER, "_macos_camera_devices", return_value=devices
        ), mock.patch.dict(os.environ, {}, clear=True):
            candidates = TRACKER._camera_candidates("phone", 0)
            self.assertEqual(candidates[0], 1)
            self.assertNotIn(0, candidates)

    def test_macos_indices_follow_opencv_unique_id_order(self) -> None:
        # system_profiler lists the Mac first, but OpenCV sorts by uniqueID: this iPhone is its slot 0.
        devices = [
            {
                "_name": "MacBook Pro的相机",
                "spcamera_model-id": "MacBook Pro的相机",
                "spcamera_unique-id": "6C707041-05AC-0010-0001-000000000001",
            },
            {
                "_name": "测试的iPhone相机",
                "spcamera_model-id": "iPhone17,1",
                "spcamera_unique-id": "1B2C3D4E-0000-4000-8000-00000000ABCD",
            },
        ]
        with mock.patch.object(TRACKER.sys, "platform", "darwin"), mock.patch.object(
            TRACKER, "_macos_camera_devices", return_value=devices
        ), mock.patch.dict(os.environ, {}, clear=True):
            self.assertEqual(TRACKER._camera_candidates("computer", 0), [1])
            phone = TRACKER._camera_candidates("phone", 0)
            self.assertEqual(phone[0], 0)
            self.assertNotIn(1, phone)

    def test_macos_order_is_kept_when_a_unique_id_is_missing(self) -> None:
        devices = [
            {"_name": "FaceTime HD Camera", "spcamera_unique-id": "9F000000-0000-0000-0000-000000000000"},
            {"_name": "Zhang's iPhone Camera"},
        ]
        self.assertEqual(TRACKER._in_opencv_index_order(devices), devices)

    def test_explicit_phone_index_override_is_respected(self) -> None:
        with mock.patch.dict(os.environ, {"BABEL_PHONE_CAMERA_INDEX": "0"}, clear=True):
            self.assertEqual(TRACKER._camera_candidates("phone", 4), [0])


if __name__ == "__main__":
    unittest.main()
