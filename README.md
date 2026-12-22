# Touchless Gesture Dashboard with MATLAB and MediaPipe

A webcam demo that turns hand gestures into actions on a MATLAB dashboard. MediaPipe recognizes the hand gesture; MATLAB applies the decision logic, displays the live result, and can log actions. An optional virtual background keeps the presenter visible. MATLAB Agentic Toolkit and MATLAB MCP Server supported code analysis and live MATLAB runs during development.

**Suggested GitHub repository name:** `matlab-mediapipe-gesture-dashboard`

**Suggested GitHub description:** Touchless approval dashboard using MATLAB, MediaPipe Gesture Recognizer, optional virtual backgrounds, and an Agentic Toolkit/MCP development workflow.

## Main recording demo

`run_gesture_dashboard` uses a webcam and MediaPipe's pretrained Gesture Recognizer. MATLAB displays the annotated live feed and updates a virtual decision dashboard: `Thumb_Up` approves, `Thumb_Down` rejects, and `Open_Palm` resets the counts. Hold each gesture steadily, then return to a neutral pose for about one second before the next action. A plain white sheet behind the hand improves the camera background. No physical hardware is controlled.

In MATLAB, open this directory and run:

```matlab
run_gesture_dashboard
```

To log confirmed actions without saving webcam images, use:

```matlab
run_gesture_dashboard(fullfile(pwd,".venv","Scripts","python.exe"), ...
    fullfile(pwd,"gesture_recognizer.task"),0,inf, ...
    fullfile(pwd,"gesture_actions.csv"))
```

### Virtual background

The optional [MediaPipe Selfie Segmenter](https://developers.google.com/edge/mediapipe/solutions/vision/image_segmenter) keeps the person and replaces the camera background **inside the MATLAB demo window**. It does not change the webcam feed in Teams or Zoom. Download its model as `selfie_segmenter.tflite` to use this feature; see setup below.

Pass a hex color as the sixth argument, for example:

```matlab
run_gesture_dashboard(fullfile(pwd,".venv","Scripts","python.exe"), ...
    fullfile(pwd,"gesture_recognizer.task"),0,inf,"","#1766A3")
```

For an image, use `"choose"` as the sixth argument to open a file picker, or pass the full path to a PNG or JPEG. Gesture recognition still uses the original camera frame; segmentation changes the displayed background. Hair and fast hand motion may show imperfect edges.

### Technical breakdown and toolbox functions

| Part | Functions and algorithm in this project | Where it runs |
| --- | --- | --- |
| Gesture recognition | MediaPipe `GestureRecognizer.recognize_for_video` returns a pretrained-model gesture label, confidence score, and hand landmarks. | Python/MediaPipe, not a MATLAB toolbox |
| Person segmentation and background replacement | MediaPipe `ImageSegmenter.segment_for_video` produces a person mask; OpenCV/NumPy blend the selected image or color behind the presenter. | Python/MediaPipe/OpenCV, not a MATLAB toolbox |
| MATLAB dashboard and gesture rules | `pyenv` connects MATLAB to Python; `imread` reads each annotated frame; `image`, `title`, and `drawnow` update a MATLAB figure. MATLAB accepts a gesture after three frames with score >= 0.5, applies approve/reject/reset, and rearms after ten neutral frames. | Base MATLAB in `run_gesture_dashboard.m` |
| MATLAB Image Processing Toolbox | `rgb2gray`, `imresize`, `imbinarize`, `imopen`, `imclose`, `strel`, and `regionprops` isolate a dark paper shape and prepare a 48 x 48 crop. | **Optional shape sorter only** in `run_shape_sorter.m` |
| MATLAB Deep Learning Toolbox | `imageInputLayer`, `convolution2dLayer`, `reluLayer`, `maxPooling2dLayer`, `fullyConnectedLayer`, `softmaxLayer`, `trainingOptions`, and `trainnet` train a three-class CNN; `predict` classifies a shape crop. | **Optional shape sorter only** in `train_shape_net.m` and `run_shape_sorter.m` |

The main gesture dashboard does **not** use MATLAB Image Processing Toolbox or Deep Learning Toolbox for inference. Gesture recognition and virtual-background segmentation use pretrained MediaPipe models. The optional shape CNN is trained in MATLAB on synthetic circle, square, and triangle images; its three-frame integration smoke test passed, but a live paper-shape classification has not been validated.

## Optional shape sorter

An optional demo combines a MATLAB-trained shape classifier with MediaPipe's pretrained [Gesture Recognizer](https://developers.google.com/edge/mediapipe/solutions/vision/gesture_recognizer). Show a dark paper circle, square, or triangle in the **left side** of the webcam view. MATLAB predicts the shape. Show `Thumb_Up` in the **right side** to confirm its virtual bin; show `Open_Palm` to reset. No physical sorting hardware is controlled.

MediaPipe supplies hand landmarks and gesture labels; the shape CNN is trained in MATLAB. The demo does **not** train a new gesture model.

## Agentic AI development workflow

The development workflow uses a coding agent and the MATLAB MCP Server associated with [MATLAB Agentic Toolkit](https://www.mathworks.com/products/matlab-agentic-toolkit.html). In this project, MCP `evaluate_matlab_code` ran MATLAB code and `check_matlab_code` checked scripts with Code Analyzer. See [validation.md](validation.md) for verified results. The Toolkit and MCP Server are development tools; a customer can run the demo in MATLAB without them.

This project was developed with MATLAB R2026b Update 3, MATLAB Agentic Toolkit MATK-2026.12.b, and MATLAB MCP Server v0.17.0. The Toolkit's named skill catalogs cover app building, image processing, Python integration, and network training; those named skill files were not separately invoked in this project. The recorded agent workflow used the MCP tools above.

## Requirements

- Main dashboard: MATLAB R2024a or newer, Python 3.11, a webcam, and the packages in `requirements.txt`.
- Optional shape sorter: Image Processing Toolbox, Deep Learning Toolbox, and dark paper shapes on a plain light background.

## Setup and run on Windows

On a Windows machine, from this directory in PowerShell:

```powershell
py -3.11 -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
```

Download Google's [Gesture Recognizer model](https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task) to this directory as `gesture_recognizer.task`. For a virtual background, also download the [Selfie Segmenter model](https://huggingface.co/litert-community/MediaPipe-ImageSegmenter-Selfie-Square/resolve/main/selfie_segmenter.tflite) to this directory as `selfie_segmenter.tflite`. Both model files are excluded from Git. To select a background image, run:

```matlab
run_gesture_dashboard(fullfile(pwd,".venv","Scripts","python.exe"), ...
    fullfile(pwd,"gesture_recognizer.task"),0,inf,"","choose")
```

Use a PNG or JPEG. Close the MATLAB figure to stop the camera loop.

### Optional shape sorter setup

Printable examples are in [`props/`](props/). Print one shape per sheet, or display it large on a separate screen. Keep the shape inside the yellow **left** box in the MATLAB view and make gestures to the **right** of the dashed line. Use the MATLAB view to judge left and right; webcam previews can be mirrored by other apps.

In MATLAB, open this directory and run:

```matlab
train_shape_net
run_shape_sorter
```

The Python webcam index defaults to `0`. If needed, use `run_shape_sorter(fullfile(pwd,".venv","Scripts","python.exe"),fullfile(pwd,"gesture_recognizer.task"),1)` for camera index `1`. Restart MATLAB if a different Python interpreter is already loaded. Close the figure to stop.

For a short integration check without keeping the window open, pass `3` as the fourth argument to process three frames.

## What to test before publishing

For the main dashboard, record a take that visibly shows thumbs up, thumbs down, and open palm changing the MATLAB counters. If using a virtual background, check the presenter and hands remain visible at the edges. Report only results you observed.

For the optional shape sorter, try each shape under several lighting conditions and verify the prediction before giving a thumbs up. Check that an open palm resets the bin and that a single accidental gesture frame does not trigger an action. The shape model is trained on clean synthetic examples, so real paper shapes may need additional training data.

For a validation run, pass a fifth argument such as `fullfile(pwd,"validation_events.csv")` to `run_shape_sorter`. It logs changes in the shape prediction, gesture label, and selected bin without saving webcam images. Close the figure to finish the run.

The webcam feed and generated `shape_net.mat` stay local. MediaPipe's model runs locally once downloaded.
