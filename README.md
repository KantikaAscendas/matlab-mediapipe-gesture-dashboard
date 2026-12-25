# Touchless Gesture Dashboard with MATLAB and MediaPipe

Control a MATLAB dashboard with hand gestures from a webcam. [MediaPipe Gesture Recognizer](https://developers.google.com/edge/mediapipe/solutions/vision/gesture_recognizer) detects the gesture and hand landmarks; MATLAB interprets the result and updates the dashboard. The project also includes optional virtual backgrounds and an experimental MATLAB shape classifier.

## Gesture dashboard

| Gesture | Dashboard action |
| --- | --- |
| Thumbs up | Increase **Approved** |
| Thumbs down | Increase **Rejected** |
| Open palm | Reset both counters |

The dashboard shows the live camera frame, hand landmarks, recognized gesture, confidence score, and counters. A gesture must be recognized for three consecutive frames with a score of at least 0.5. After an action, the system waits for ten neutral frames before accepting another. Closing the MATLAB figure stops the camera loop.

## How it works

| Component | Implementation |
| --- | --- |
| Webcam and gesture inference | `gesture_camera.py` captures frames with OpenCV and calls MediaPipe `GestureRecognizer.recognize_for_video`. MediaPipe's pretrained model supplies the gesture label, score, and hand landmarks. |
| MATLAB dashboard | `run_gesture_dashboard.m` uses `pyenv` to connect to Python, `imread` to load the annotated frame, and `image`, `title`, and `drawnow` to update the figure. MATLAB applies the gesture rules and optionally logs actions to CSV. |
| Virtual background | MediaPipe `ImageSegmenter.segment_for_video` produces a person mask. OpenCV and NumPy blend a selected PNG/JPEG or solid color into the displayed frame. This changes the MATLAB display, not the camera feed in Teams or Zoom. |

The main gesture dashboard uses base MATLAB and pretrained MediaPipe models. The optional shape classifier below demonstrates MATLAB Image Processing Toolbox and Deep Learning Toolbox functions.

## Requirements and setup

- Windows, MATLAB R2024a or newer, Python 3.11, and a webcam.
- For the optional shape classifier: Image Processing Toolbox and Deep Learning Toolbox.

From the repository directory in PowerShell (for an existing setup, close MATLAB and rename the old `.venv` directory first so the following creates a fresh environment):

```powershell
py -3.11 -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
.venv\Scripts\python -m pip check
.venv\Scripts\python check_python_setup.py
```

The requirements use `opencv-contrib-python` (which provides `cv2`), not the separate `opencv-python` package. Use a fresh virtual environment if an older setup installed both variants; they share the same module name.

Download the [Gesture Recognizer model](https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task) to the repository directory as `gesture_recognizer.task`. The model file is excluded from Git. Optionally verify the actual Python recognition and frame bridge without opening a webcam:

```powershell
.venv\Scripts\python check_python_setup.py --model gesture_recognizer.task
```

This checks blank synthetic frames, not gesture recognition accuracy or MATLAB integration.

Open the repository directory in MATLAB and run:

```matlab
run_gesture_dashboard
```

To save confirmed actions to a local CSV file:

```matlab
run_gesture_dashboard(fullfile(pwd,".venv","Scripts","python.exe"), ...
    fullfile(pwd,"gesture_recognizer.task"),0,inf, ...
    fullfile(pwd,"gesture_actions.csv"))
```

### Virtual background

Download the [Selfie Segmenter model](https://huggingface.co/litert-community/MediaPipe-ImageSegmenter-Selfie-Square/resolve/main/selfie_segmenter.tflite) to the repository directory as `selfie_segmenter.tflite`. To select a PNG or JPEG background:

```matlab
run_gesture_dashboard(fullfile(pwd,".venv","Scripts","python.exe"), ...
    fullfile(pwd,"gesture_recognizer.task"),0,inf,"","choose")
```

The final argument can also be an image path or a hex color such as `"#1766A3"`. The sample image is in [`backgrounds/`](backgrounds/).

## Optional shape classifier

The experimental shape sorter combines a MATLAB-trained CNN with MediaPipe gestures. It looks for a dark circle, square, or triangle on a light background in the left side of the camera frame. A thumbs-up selects the predicted virtual bin; an open palm clears it. Printable shapes are in [`props/`](props/).

- **Image Processing Toolbox:** `rgb2gray`, `imresize`, `imbinarize`, `imopen`, `imclose`, `strel`, and `regionprops` isolate and normalize the shape.
- **Deep Learning Toolbox:** `imageInputLayer`, `convolution2dLayer`, `reluLayer`, `maxPooling2dLayer`, `fullyConnectedLayer`, `softmaxLayer`, `trainingOptions`, and `trainnet` train the three-class CNN; `predict` classifies a shape crop.

Run in MATLAB:

```matlab
train_shape_net
run_shape_sorter
```

The CNN is trained on synthetic shapes. Live paper-shape accuracy has not been measured; see [verification results](validation.md).

## MATLAB Agentic Toolkit workflow

During development, an AI coding agent used [MATLAB Agentic Toolkit](https://www.mathworks.com/products/matlab-agentic-toolkit.html) with MATLAB MCP Server. The MCP tools `check_matlab_code` and `evaluate_matlab_code` checked the MATLAB scripts and ran the application in MATLAB. This workflow supports development; the dashboard itself runs with MATLAB, Python, and MediaPipe. See [verification results](validation.md).
