"""One webcam feed shared with MATLAB, plus MediaPipe gesture results."""
import json
import os
import time
import cv2
import mediapipe as mp
import numpy as np

class GestureCamera:
    def __init__(self, model_path, camera_index=0, background_spec="", segmenter_model=""):
        options = mp.tasks.vision.GestureRecognizerOptions(
            base_options=mp.tasks.BaseOptions(model_asset_path=str(model_path)),
            running_mode=mp.tasks.vision.RunningMode.VIDEO,
            num_hands=1)
        self.recognizer = mp.tasks.vision.GestureRecognizer.create_from_options(options)
        self.segmenter = None
        self.background_color = None
        self.background_image = None
        if background_spec:
            if not segmenter_model:
                raise ValueError("A segmentation model is required for virtual backgrounds")
            segment_options = mp.tasks.vision.ImageSegmenterOptions(
                base_options=mp.tasks.BaseOptions(model_asset_path=str(segmenter_model)),
                running_mode=mp.tasks.vision.RunningMode.VIDEO,
                output_confidence_masks=True,
            )
            self.segmenter = mp.tasks.vision.ImageSegmenter.create_from_options(segment_options)
            spec = str(background_spec)
            if spec.startswith("#") and len(spec) == 7:
                red, green, blue = (int(spec[i:i+2], 16) for i in (1, 3, 5))
                self.background_color = (blue, green, red)
            else:
                self.background_image = cv2.imread(spec)
                if self.background_image is None:
                    raise FileNotFoundError(f"Cannot read background image: {spec}")
        self.camera = cv2.VideoCapture(int(camera_index))
        if not self.camera.isOpened():
            self.recognizer.close()
            raise RuntimeError(f"Cannot open camera {camera_index}")
        self.started = time.monotonic()
        self.last_timestamp = -1

    def next_frame(self, image_path):
        ok, frame = self.camera.read()
        if not ok:
            raise RuntimeError("Webcam capture failed")
        rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
        timestamp = max(self.last_timestamp + 1, int((time.monotonic() - self.started) * 1000))
        self.last_timestamp = timestamp
        result = self.recognizer.recognize_for_video(image, timestamp)
        if self.segmenter is not None:
            segmented = self.segmenter.segment_for_video(image, timestamp)
            person = np.squeeze(segmented.confidence_masks[0].numpy_view())
            person = cv2.resize(person, (frame.shape[1], frame.shape[0]))
            person = np.clip(cv2.GaussianBlur(person, (9, 9), 0), 0, 1)[..., None]
            if self.background_image is not None:
                background = cv2.resize(self.background_image,
                                        (frame.shape[1], frame.shape[0]))
            else:
                background = np.empty_like(frame)
                background[:] = self.background_color
            frame = np.uint8(frame * person + background * (1 - person))
        gesture, score = "None", 0.0
        if result.gestures and result.gestures[0]:
            category = result.gestures[0][0]
            gesture, score = category.category_name, float(category.score)
        if result.hand_landmarks:
            height, width = frame.shape[:2]
            for point in result.hand_landmarks[0]:
                cv2.circle(frame, (int(point.x * width), int(point.y * height)),
                           3, (255, 160, 0), -1)
        pending_path = str(image_path) + ".pending.jpg"
        if not cv2.imwrite(pending_path, frame):
            raise RuntimeError(f"Cannot encode frame at {pending_path}")
        for attempt in range(5):
            try:
                os.replace(pending_path, str(image_path))
                break
            except PermissionError:
                if attempt == 4:
                    raise RuntimeError(f"Cannot replace frame at {image_path}")
                time.sleep(0.05)
        return json.dumps({"gesture": gesture, "score": score})

    def close(self):
        self.camera.release()
        self.recognizer.close()
        if self.segmenter is not None:
            self.segmenter.close()
