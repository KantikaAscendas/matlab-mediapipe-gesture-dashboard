function run_gesture_dashboard(pythonExe, modelPath, cameraIndex, maxFrames, eventLogPath, backgroundSpec)
%RUN_GESTURE_DASHBOARD Touchless approval demo with MediaPipe and MATLAB.
if nargin < 1, pythonExe = fullfile(pwd,".venv","Scripts","python.exe"); end
if nargin < 2, modelPath = fullfile(pwd,"gesture_recognizer.task"); end
if nargin < 3, cameraIndex = 0; end
if nargin < 4, maxFrames = inf; end
if nargin < 5, eventLogPath = ""; end
if nargin < 6, backgroundSpec = ""; end
assert(isfile(modelPath),"Download gesture_recognizer.task; see README.");
if string(backgroundSpec) == "choose"
    [file,folder] = uigetfile({'*.png;*.jpg;*.jpeg','Background images'});
    if isequal(file,0), return; end
    backgroundSpec = fullfile(folder,file);
end
env = pyenv;
if env.Status == "NotLoaded"
    pyenv(Version=pythonExe,ExecutionMode="OutOfProcess");
elseif ~strcmpi(char(env.Executable),char(pythonExe))
    error("Restart MATLAB and select the Python environment in the README.");
end
root = fileparts(mfilename("fullpath"));
insert(py.sys.path,int32(0),char(root));
segmenterModel = "";
if strlength(string(backgroundSpec)) > 0
    segmenterModel = fullfile(root,"selfie_segmenter.tflite");
    assert(isfile(segmenterModel),"Download selfie_segmenter.tflite; see README.");
end
camera = py.gesture_camera.GestureCamera(modelPath,int32(cameraIndex), ...
    char(backgroundSpec),char(segmenterModel));
cameraCleanup = onCleanup(@() camera.close());
framePath = fullfile(tempdir,"gesture_dashboard_frame.jpg");
frameCleanup = onCleanup(@() deleteFrame(framePath));
logFile = -1;
if strlength(string(eventLogPath)) > 0
    logFile = fopen(eventLogPath,"w");
    assert(logFile > 0,"Cannot open event log file.");
    logCleanup = onCleanup(@() fclose(logFile));
    fprintf(logFile,"frame,gesture,score,action,approved,rejected\n");
end
fig = figure("Name","Gesture decision dashboard","Color","w", ...
    "NumberTitle","off","Position",[100 100 1000 620]);
approved = 0; rejected = 0;
lastGesture = "None"; heldFrames = 0; neutralFrames = 0; armed = true;
frameCount = 0;
while isgraphics(fig)
    state = jsondecode(char(camera.next_frame(framePath)));
    frame = imread(framePath);
    gesture = string(state.gesture);
    if gesture == lastGesture && state.score >= 0.5
        heldFrames = heldFrames + 1;
    else
        heldFrames = 1;
    end
    if gesture == "None" || state.score < 0.5
        neutralFrames = neutralFrames + 1;
    else
        neutralFrames = 0;
    end
    if neutralFrames >= 10, armed = true; end
    action = "";
    if armed && heldFrames >= 3
        switch gesture
            case "Thumb_Up"
                approved = approved + 1; action = "APPROVED";
            case "Thumb_Down"
                rejected = rejected + 1; action = "REJECTED";
            case "Open_Palm"
                approved = 0; rejected = 0; action = "RESET";
        end
        if action ~= "", armed = false; end
    end
    lastGesture = gesture;
    frameCount = frameCount + 1;
    if logFile > 0 && action ~= ""
        fprintf(logFile,"%d,%s,%.3f,%s,%d,%d\n",frameCount, ...
            gesture,state.score,action,approved,rejected);
    end
    image(frame); axis image off;
    title("Gesture: " + gesture + " (" + string(round(state.score*100)) + ...
        "%)  |  Approved: " + string(approved) + ...
        "  Rejected: " + string(rejected));
    text(15,25,"Thumb up: approve   Thumb down: reject   Open palm: reset", ...
        "Color","k","BackgroundColor","w","FontSize",12);
    drawnow limitrate;
    if frameCount >= maxFrames, close(fig); end
end
end

function deleteFrame(path)
if isfile(path), delete(path); end
end
