# Verification results

The project was developed and checked on Windows with MATLAB R2026b Update 3, MATLAB Agentic Toolkit MATK-2026.12.b, and MATLAB MCP Server v0.17.0.

## Gesture dashboard

- MATLAB Code Analyzer reported zero issues for `run_gesture_dashboard.m` through the MCP `check_matlab_code` tool.
- An MCP-driven three-frame webcam run completed in MATLAB.
- A live MATLAB run recorded the three dashboard actions: thumbs up increased **Approved**, thumbs down increased **Rejected**, and open palm reset the counters.
- A live run with the MediaPipe person-segmentation model displayed a selected image behind the presenter in the MATLAB figure. The action log for that run recorded an open-palm reset and thumbs-up approval.

## Shape classifier

- `train_shape_net` trained a CNN on generated circle, square, and triangle images and saved `shape_net.mat` locally.
- `smoke_test` classified one held-out synthetic image from each class correctly. This verifies the code path, not generalization accuracy.
- `run_shape_sorter` completed a three-frame webcam integration check. Classification accuracy on physical paper shapes has not been measured.

Downloaded models, the trained network, webcam recordings, and event logs are local files excluded from this repository. See the [README](README.md) for setup and usage.

## Dependency correction (2026-12-25)

- The original `opencv-python==5.1.0` pin failed pip resolution. The corrected requirements pin `mediapipe==1.5.0` and its required OpenCV variant, `opencv-contrib-python==5.1.0.95`.
- A fresh Linux x64 Python 3.11.18 virtual environment installed the corrected requirements; `pip check` and `check_python_setup.py` passed. With the official gesture model and synthetic blank frames, the real MediaPipe recognizer and existing Python JPEG/JSON bridge processed three frames correctly without a physical webcam.
- A Windows x64 CPython 3.11 wheel-resolution dry run passed. This checks package availability, not installation or execution on Windows. The dependency correction has not been rerun in MATLAB or with a physical webcam; the previous Windows verification above remains separate.
