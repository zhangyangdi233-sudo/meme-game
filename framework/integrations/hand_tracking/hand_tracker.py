#!/usr/bin/env python3
"""MediaPipe dual-hand tracker that streams normalized landmarks to Godot over UDP."""

from __future__ import annotations

import argparse
import functools
import json
import os
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path
from typing import Any


SCHEMA_VERSION = 1
RUNNING = True
PHONE_FALLBACK_INDICES = (1, 2, 3, 4, 5)
HOST_WATCH_INTERVAL_SECONDS = 0.25

_mpl_cache = Path(tempfile.gettempdir()) / "hand-tracker-mediapipe-matplotlib"
_mpl_cache.mkdir(parents=True, exist_ok=True)
os.environ.setdefault("MPLCONFIGDIR", str(_mpl_cache))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", type=Path)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=7001)
    parser.add_argument("--camera-index", type=int, default=0)
    parser.add_argument("--camera-source", choices=("computer", "phone"), default="computer")
    parser.add_argument("--width", type=int, default=960)
    parser.add_argument("--height", type=int, default=540)
    parser.add_argument("--fps", type=float, default=30.0)
    parser.add_argument("--preview", action="store_true")
    parser.add_argument("--probe", action="store_true")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--simulate", action="store_true")
    parser.add_argument("--max-frames", type=int, default=0)
    parser.add_argument("--host-pid", type=int, default=0)
    return parser.parse_args()


def _stop(_signum: int, _frame: Any) -> None:
    global RUNNING
    RUNNING = False


_SYNCHRONIZE = 0x00100000
_INFINITE = 0xFFFFFFFF
_WAIT_OBJECT_0 = 0
_ERROR_ACCESS_DENIED = 5


@functools.cache
def _kernel32() -> Any:
    """kernel32 with typed signatures, so a 64-bit HANDLE is never truncated."""
    import ctypes
    from ctypes import wintypes

    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel32.OpenProcess.argtypes = (wintypes.DWORD, wintypes.BOOL, wintypes.DWORD)
    kernel32.OpenProcess.restype = wintypes.HANDLE
    kernel32.WaitForSingleObject.argtypes = (wintypes.HANDLE, wintypes.DWORD)
    kernel32.WaitForSingleObject.restype = wintypes.DWORD
    kernel32.CloseHandle.argtypes = (wintypes.HANDLE,)
    kernel32.CloseHandle.restype = wintypes.BOOL
    return kernel32


def _open_for_wait(pid: int) -> tuple[Any, bool]:
    """(handle, exists) for a Windows process. Access denied means it exists
    but cannot be waited on; any other failure means there is no such process."""
    import ctypes

    handle = _kernel32().OpenProcess(_SYNCHRONIZE, False, pid)
    if handle:
        return handle, True
    return None, ctypes.get_last_error() == _ERROR_ACCESS_DENIED


def _process_exists(pid: int) -> bool:
    if pid <= 0:
        return False
    if os.name == "nt":
        # An open handle alone is not proof of life: a process that has exited
        # stays openable while anyone still holds a handle to it. A zero-time
        # wait asks whether it has terminated without touching it.
        handle, exists = _open_for_wait(pid)
        if handle is None:
            return exists
        try:
            # WAIT_FAILED is not proof of death either; the next check retries.
            return _kernel32().WaitForSingleObject(handle, 0) != _WAIT_OBJECT_0
        finally:
            _kernel32().CloseHandle(handle)
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    except OSError:
        return False
    return True


def _exit_when_host_dies(host_pid: int) -> None:
    if os.name == "nt":
        handle, exists = _open_for_wait(host_pid)
        if handle is not None:
            _kernel32().WaitForSingleObject(handle, _INFINITE)
            _kernel32().CloseHandle(handle)
            os._exit(0)
            return
        if not exists:
            os._exit(0)
            return
        # Access denied: the host is alive but cannot be waited on, so poll it.
    while _process_exists(host_pid):
        time.sleep(HOST_WATCH_INTERVAL_SECONDS)
    # The camera read may be blocked, so a flag or graceful signal is not
    # enough here. Exiting the orphaned process guarantees that the OS closes
    # its AVFoundation handle even when Godot could not run `_exit_tree()`.
    os._exit(0)


def _start_host_watchdog(host_pid: int) -> None:
    if host_pid <= 0:
        return
    watchdog = threading.Thread(
        target=_exit_when_host_dies,
        args=(host_pid,),
        name="hand-tracker-host-watchdog",
        daemon=True,
    )
    watchdog.start()


def _load_cv2() -> Any:
    try:
        import cv2
    except ImportError as exc:
        raise RuntimeError(
            "OpenCV is unavailable. Run framework/integrations/hand_tracking/setup_macos.sh first."
        ) from exc
    return cv2


def _load_runtime() -> tuple[Any, Any, Any, Any]:
    try:
        import mediapipe as mp
        from mediapipe.tasks import python as mp_python
        from mediapipe.tasks.python import vision
    except ImportError as exc:
        raise RuntimeError(
            "MediaPipe/OpenCV are unavailable. Run framework/integrations/hand_tracking/setup_macos.sh first."
        ) from exc
    return _load_cv2(), mp, mp_python, vision


def _macos_camera_devices() -> list[dict[str, Any]]:
    if sys.platform != "darwin":
        return []
    try:
        completed = subprocess.run(
            ["system_profiler", "SPCameraDataType", "-json"],
            check=True,
            capture_output=True,
            text=True,
            timeout=8,
        )
        payload = json.loads(completed.stdout)
        devices = payload.get("SPCameraDataType", [])
        return devices if isinstance(devices, list) else []
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        return []


def _is_phone_camera(device: dict[str, Any]) -> bool:
    identity = " ".join(
        str(device.get(key, ""))
        for key in ("_name", "spcamera_model-id", "spcamera_unique-id")
    ).lower()
    return any(marker in identity for marker in ("iphone", "ipad", "continuity"))


def _in_opencv_index_order(devices: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """OpenCV's AVFoundation backend numbers cameras by sorting their uniqueID strings
    (cap_avfoundation_mac.mm), not in system_profiler's order. A Continuity Camera's random
    UUID can sort before the built-in camera's, so profiler slot 0 (the Mac) would open the
    iPhone. Sort the same way; without every unique id the order cannot be matched, so keep it."""
    unique_ids = [str(device.get("spcamera_unique-id", "")) for device in devices]
    if not all(unique_ids):
        return devices
    return sorted(devices, key=lambda device: str(device.get("spcamera_unique-id", "")))


def _camera_candidates(source: str, requested_index: int) -> list[int]:
    if source == "phone":
        forced_phone_index = os.environ.get("BABEL_PHONE_CAMERA_INDEX", "").strip()
        if forced_phone_index:
            try:
                parsed_index = int(forced_phone_index)
            except ValueError:
                parsed_index = -1
            if parsed_index >= 0:
                return [parsed_index]
    devices = _in_opencv_index_order(_macos_camera_devices())
    if sys.platform == "darwin":
        if devices:
            matching = [
                index
                for index, device in enumerate(devices)
                if _is_phone_camera(device) == (source == "phone")
            ]
            if source == "computer":
                return matching if matching else [requested_index]
            known_computer_indices = {
                index for index, device in enumerate(devices) if not _is_phone_camera(device)
            }
            fallback = [
                index
                for index in PHONE_FALLBACK_INDICES
                if index not in known_computer_indices and index not in matching
            ]
            return matching + fallback
        # `system_profiler` can return an empty list even while AVFoundation can
        # open cameras. Keep index 0 reserved for the computer button and probe
        # likely Continuity/virtual-camera slots for the phone button.
        return [requested_index] if source == "computer" else list(PHONE_FALLBACK_INDICES)
    if source == "phone":
        return list(PHONE_FALLBACK_INDICES)
    return [requested_index]


def _open_camera(cv2: Any, source: str, index: int, width: int, height: int, fps: float) -> tuple[Any, int]:
    backend = cv2.CAP_AVFOUNDATION if sys.platform == "darwin" else cv2.CAP_ANY
    for candidate in _camera_candidates(source, index):
        capture = cv2.VideoCapture(candidate, backend)
        capture.set(cv2.CAP_PROP_FRAME_WIDTH, width)
        capture.set(cv2.CAP_PROP_FRAME_HEIGHT, height)
        capture.set(cv2.CAP_PROP_FPS, fps)
        if capture.isOpened():
            return capture, candidate
        capture.release()
    raise RuntimeError(f"Unable to open {source} camera (requested index {index}).")


def _make_packet(
    result: Any,
    frame_id: int,
    timestamp_ms: int,
    width: int,
    height: int,
    camera_source: str,
    selected_index: int,
) -> dict[str, Any]:
    hands: list[dict[str, Any]] = []
    for index, landmarks in enumerate(result.hand_landmarks):
        handedness = result.handedness[index][0] if index < len(result.handedness) else None
        hands.append(
            {
                "handedness": handedness.category_name if handedness else "Unknown",
                "score": float(handedness.score) if handedness else 0.0,
                "landmarks": [
                    {"x": float(point.x), "y": float(point.y), "z": float(point.z)}
                    for point in landmarks
                ],
            }
        )
    return {
        "schema_version": SCHEMA_VERSION,
        "frame_id": frame_id,
        "timestamp_ms": timestamp_ms,
        "image_size": [width, height],
        "mirrored": True,
        "camera_source": camera_source,
        "selected_index": selected_index,
        "hands": hands,
    }


def _send_status_packet(args: argparse.Namespace, status_code: str, message: str) -> None:
    packet = {
        "schema_version": SCHEMA_VERSION,
        "frame_id": -1,
        "timestamp_ms": int(time.monotonic() * 1000),
        "image_size": [0, 0],
        "mirrored": True,
        "status_code": status_code,
        "message": message,
        "camera_source": args.camera_source,
        "selected_index": -1,
        "hands": [],
    }
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp:
            udp.sendto(json.dumps(packet, separators=(",", ":")).encode("utf-8"), (args.host, args.port))
    except OSError:
        pass


def _synthetic_hand(handedness: str, thumb: tuple[float, float], index: tuple[float, float]) -> dict[str, Any]:
    landmarks = [{"x": (thumb[0] + index[0]) * 0.5, "y": (thumb[1] + index[1]) * 0.5, "z": 0.0} for _ in range(21)]
    landmarks[4] = {"x": thumb[0], "y": thumb[1], "z": 0.0}
    landmarks[8] = {"x": index[0], "y": index[1], "z": 0.0}
    return {"handedness": handedness, "score": 0.99, "landmarks": landmarks}


def run_simulator(args: argparse.Namespace) -> int:
    target = (args.host, args.port)
    frame_interval = 1.0 / max(args.fps, 1.0)
    started = time.monotonic()
    frame_id = 0
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp:
        while RUNNING and (args.max_frames <= 0 or frame_id < args.max_frames):
            if args.host_pid > 0 and not _process_exists(args.host_pid):
                break
            phase = (time.monotonic() - started) * 1.2
            drift = 0.018 * __import__("math").sin(phase)
            packet = {
                "schema_version": SCHEMA_VERSION,
                "frame_id": frame_id,
                "timestamp_ms": int(time.monotonic() * 1000),
                "image_size": [args.width, args.height],
                "mirrored": True,
                "camera_source": args.camera_source,
                "selected_index": args.camera_index,
                "hands": [
                    _synthetic_hand("Left", (0.24 + drift, 0.64), (0.29 + drift, 0.28)),
                    _synthetic_hand("Right", (0.76 + drift, 0.64), (0.71 + drift, 0.28)),
                ],
            }
            udp.sendto(json.dumps(packet, separators=(",", ":")).encode("utf-8"), target)
            frame_id += 1
            time.sleep(frame_interval)
    return 0


def run_probe(args: argparse.Namespace) -> int:
    cv2 = _load_cv2()
    try:
        capture, selected_index = _open_camera(cv2, args.camera_source, args.camera_index, args.width, args.height, args.fps)
    except RuntimeError as exc:
        print(json.dumps({"camera_source": args.camera_source, "camera_index": args.camera_index, "available": False, "error": str(exc)}))
        return 2
    ok, frame = capture.read()
    capture.release()
    print(
        json.dumps(
            {
                "camera_index": args.camera_index,
                "camera_source": args.camera_source,
                "selected_index": selected_index,
                "available": bool(ok),
                "frame_size": [int(frame.shape[1]), int(frame.shape[0])] if ok else [0, 0],
            }
        )
    )
    return 0 if ok else 2


def run_self_test(args: argparse.Namespace) -> int:
    if args.model is None or not args.model.is_file():
        raise RuntimeError("--model must point to hand_landmarker.task")
    _, _, mp_python, vision = _load_runtime()
    options = vision.HandLandmarkerOptions(
        base_options=mp_python.BaseOptions(model_asset_path=str(args.model)),
        running_mode=vision.RunningMode.VIDEO,
        num_hands=2,
    )
    with vision.HandLandmarker.create_from_options(options):
        pass
    print(json.dumps({"mediapipe": "ok", "model": str(args.model), "num_hands": 2}))
    return 0


def run_tracker(args: argparse.Namespace) -> int:
    if args.model is None or not args.model.is_file():
        raise RuntimeError("--model must point to hand_landmarker.task")
    cv2, mp, mp_python, vision = _load_runtime()
    capture, selected_index = _open_camera(cv2, args.camera_source, args.camera_index, args.width, args.height, args.fps)
    options = vision.HandLandmarkerOptions(
        base_options=mp_python.BaseOptions(model_asset_path=str(args.model)),
        running_mode=vision.RunningMode.VIDEO,
        num_hands=2,
        min_hand_detection_confidence=0.55,
        min_hand_presence_confidence=0.55,
        min_tracking_confidence=0.55,
    )
    target = (args.host, args.port)
    frame_id = 0
    max_hands = 0
    two_hand_frames = 0
    started = time.monotonic()
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp, vision.HandLandmarker.create_from_options(options) as landmarker:
        while RUNNING and (args.max_frames <= 0 or frame_id < args.max_frames):
            ok, frame = capture.read()
            if not ok:
                time.sleep(0.02)
                continue
            frame = cv2.flip(frame, 1)
            rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            timestamp_ms = int((time.monotonic() - started) * 1000)
            mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
            result = landmarker.detect_for_video(mp_image, timestamp_ms)
            packet = _make_packet(
                result,
                frame_id,
                timestamp_ms,
                frame.shape[1],
                frame.shape[0],
                args.camera_source,
                selected_index,
            )
            hand_count = len(packet["hands"])
            max_hands = max(max_hands, hand_count)
            if hand_count >= 2:
                two_hand_frames += 1
            udp.sendto(json.dumps(packet, separators=(",", ":")).encode("utf-8"), target)
            if args.preview:
                cv2.imshow("Babel Hand Tracker", frame)
                if cv2.waitKey(1) & 0xFF in (27, ord("q")):
                    break
            frame_id += 1
    capture.release()
    if args.preview:
        cv2.destroyAllWindows()
    print(json.dumps({"frames": frame_id, "camera_source": args.camera_source, "selected_index": selected_index, "max_hands": max_hands, "two_hand_frames": two_hand_frames}))
    return 0


def main() -> int:
    args = parse_args()
    signal.signal(signal.SIGINT, _stop)
    signal.signal(signal.SIGTERM, _stop)
    _start_host_watchdog(args.host_pid)
    try:
        if args.simulate:
            return run_simulator(args)
        if args.probe:
            return run_probe(args)
        if args.self_test:
            return run_self_test(args)
        return run_tracker(args)
    except Exception as exc:  # Sidecar errors must be visible to Godot/editor logs.
        status_code = "camera_open_failed" if "camera" in str(exc).lower() else "tracker_error"
        _send_status_packet(args, status_code, str(exc))
        print(json.dumps({"error": str(exc), "type": type(exc).__name__}), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
