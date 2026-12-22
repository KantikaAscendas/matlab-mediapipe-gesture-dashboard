# Validation record

This record distinguishes completed checks from the optional experiments that still need a live demonstration.

## Gesture dashboard

- Developed and run with MATLAB R2026b Update 3, MATLAB Agentic Toolkit MATK-2026.12.b, and MATLAB MCP Server v0.17.0.
- `check_matlab_code` reported zero Code Analyzer issues for `run_gesture_dashboard.m`; an MCP-driven MATLAB three-frame webcam smoke run completed.
- A visible MATLAB run logged `Thumb_Up -> APPROVED`, `Thumb_Down -> REJECTED`, and `Open_Palm -> RESET` actions. The event CSV remains local and is excluded from Git.
- A later live run loaded the person-segmentation model and replaced the camera background with a user-selected image in the MATLAB display. Its event log recorded an open-palm reset and thumbs-up approval.
- The dashboard is a virtual demonstration. It does not control a physical system or a real approval workflow.

## Optional shape classifier

- `train_shape_net` trained a MATLAB CNN on generated circle, square, and triangle images and saved `shape_net.mat` locally.
- `smoke_test` correctly classified one held-out synthetic example of each class. This is an integration check, not an accuracy estimate.
- `run_shape_sorter` completed a three-frame webcam display-loop check. A live paper-shape classification and gesture-confirmed bin selection have not been validated.

The pretrained MediaPipe models, trained MATLAB network, webcam video, and raw logs are excluded from Git. Reproduce the demo with the setup instructions in [README.md](README.md).
