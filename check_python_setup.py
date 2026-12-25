"""Check the Python environment and optionally run a camera-free bridge test."""
import argparse
from importlib.metadata import distributions
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", type=Path, help="Downloaded gesture_recognizer.task")
    args = parser.parse_args()

    opencv = [(d.metadata["Name"], d.version) for d in distributions()
              if d.metadata["Name"].lower().startswith("opencv-")]
    if len(opencv) != 1 or opencv[0][0].lower() != "opencv-contrib-python":
        raise RuntimeError(f"Expected only opencv-contrib-python, found {opencv}. Use a fresh venv.")

    import cv2
    import mediapipe as mp
    import numpy as np
    from gesture_camera import GestureCamera

    print(f"MediaPipe {mp.__version__}; OpenCV {cv2.__version__} ({opencv[0][1]})")
    assert hasattr(mp.tasks.vision, "GestureRecognizer")
    assert hasattr(mp.tasks.vision, "ImageSegmenter")
    blank = np.zeros((240, 320, 3), dtype=np.uint8)
    assert cv2.imencode(".jpg", blank)[0]
    print("Python imports and JPEG encoding: PASS")

    if args.model is None:
        return
    if not args.model.is_file():
        raise FileNotFoundError(args.model)

    class BlankCamera:
        def __init__(self):
            self.closed = False

        def isOpened(self):
            return True

        def read(self):
            return True, blank.copy()

        def release(self):
            self.closed = True

    fake = BlankCamera()
    with TemporaryDirectory() as tmp, patch("gesture_camera.cv2.VideoCapture", return_value=fake):
        frame = Path(tmp) / "frame.jpg"
        camera = GestureCamera(str(args.model.resolve()))
        try:
            for _ in range(3):
                state = json.loads(camera.next_frame(frame))
                assert state == {"gesture": "None", "score": 0.0}, state
                assert cv2.imread(str(frame)).shape == blank.shape
                assert not Path(str(frame) + ".pending.jpg").exists()
        finally:
            camera.close()
        assert fake.closed
    print("Real MediaPipe recognizer + three synthetic blank frames + JPEG/JSON bridge: PASS")


if __name__ == "__main__":
    main()
