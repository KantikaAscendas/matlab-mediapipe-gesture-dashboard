function run_shape_sorter(pythonExe, modelPath, cameraIndex, maxFrames, eventLogPath)
%RUN_SHAPE_SORTER MATLAB shape model + MediaPipe gesture confirmation.
if nargin < 1, pythonExe = fullfile(pwd,".venv","Scripts","python.exe"); end
if nargin < 2, modelPath = fullfile(pwd,"gesture_recognizer.task"); end
if nargin < 3, cameraIndex = 0; end
if nargin < 4, maxFrames = inf; end
if nargin < 5, eventLogPath = ""; end
assert(isfile("shape_net.mat"),"Run train_shape_net first.");
assert(isfile(modelPath),"Download gesture_recognizer.task; see README.");
data = load("shape_net.mat","net","classNames");
env = pyenv;
if env.Status == "NotLoaded"
    pyenv(Version=pythonExe,ExecutionMode="OutOfProcess");
elseif ~strcmpi(char(env.Executable),char(pythonExe))
    error("Restart MATLAB and select the Python environment in the README.");
end
projectDir = fileparts(mfilename("fullpath"));
insert(py.sys.path,int32(0),char(projectDir));
camera = py.gesture_camera.GestureCamera(modelPath,int32(cameraIndex));
cameraCleanup = onCleanup(@() camera.close());
framePath = fullfile(tempdir,"shape_sorter_frame.jpg");
frameCleanup = onCleanup(@() deleteFrame(framePath));
fig = figure("Name","Touchless shape sorter","Color","w","NumberTitle","off");
selectedBin = "none";
previousGesture = "None";
heldFrames = 0;
actionLatched = false;
frameCount = 0;
lastLogged = "";
logFile = -1;
if strlength(string(eventLogPath)) > 0
    logFile = fopen(eventLogPath,"w");
    assert(logFile > 0,"Cannot open event log file.");
    logCleanup = onCleanup(@() fclose(logFile));
    fprintf(logFile,"frame,prediction,gesture,gesture_score,selected_bin\n");
end
while isgraphics(fig)
    state = jsondecode(char(camera.next_frame(framePath)));
    frame = imread(framePath);
    leftWidth = floor(size(frame,2)*0.55);
    [crop,box] = findShape(frame(:,1:leftWidth,:));
    prediction = "none";
    if ~isempty(crop)
        scores = extractdata(predict(data.net,reshape(single(crop),48,48,1,1)));
        [confidence,classIndex] = max(scores(:));
        if confidence >= 0.75, prediction = data.classNames(classIndex); end
    end
    gesture = string(state.gesture);
    if gesture == previousGesture && state.score >= 0.7
        heldFrames = heldFrames + 1;
    else
        heldFrames = 1;
        actionLatched = false;
    end
    if heldFrames >= 3 && ~actionLatched
        if gesture == "Thumb_Up" && prediction ~= "none"
            selectedBin = prediction;
            actionLatched = true;
        elseif gesture == "Open_Palm"
            selectedBin = "none";
            actionLatched = true;
        end
    end
    previousGesture = gesture;
    signature = prediction + "|" + gesture + "|" + selectedBin;
    if logFile > 0 && signature ~= lastLogged
        fprintf(logFile,"%d,%s,%s,%.3f,%s\n",frameCount+1, ...
            prediction,gesture,state.score,selectedBin);
        lastLogged = signature;
    end
    image(frame); axis image off; hold on;
    xline(leftWidth,"y--","LineWidth",2);
    rectangle("Position",[5 5 leftWidth-10 size(frame,1)-10], ...
        "EdgeColor","y","LineWidth",2);
    if ~isempty(box), rectangle("Position",box,"EdgeColor","g","LineWidth",3); end
    title("LEFT: dark shape on white | RIGHT: hand | Shape: " + prediction + " | Gesture: " + gesture + ...
        " | Selected bin: " + selectedBin);
    hold off;
    drawnow limitrate;
    frameCount = frameCount + 1;
    if frameCount >= maxFrames, close(fig); end
end
end

function [crop,box] = findShape(frame)
gray = rgb2gray(frame);
small = imresize(gray,0.5);
mask = ~imbinarize(small);
mask = imopen(mask,strel("disk",2));
mask = imclose(mask,strel("disk",3));
stats = regionprops(mask,"Area","BoundingBox","Image");
crop = []; box = [];
if isempty(stats), return; end
[height,width] = size(mask);
valid = false(1,numel(stats));
for k = 1:numel(stats)
    bounds = stats(k).BoundingBox;
    x = bounds(1); y = bounds(2); w = bounds(3); h = bounds(4);
    aspect = w / max(h,eps);
    valid(k) = stats(k).Area >= 350 && ...
        stats(k).Area <= 0.20*numel(mask) && ...
        x > 4 && y > 4 && x+w < width-4 && y+h < height-4 && ...
        aspect >= 0.6 && aspect <= 1.6 && ...
        stats(k).Area / (w*h) >= 0.4;
end
candidate = find(valid);
if isempty(candidate), return; end
[~,position] = max([stats(candidate).Area]);
index = candidate(position);
box = 2*stats(index).BoundingBox;
shape = stats(index).Image;
side = max(size(shape));
padded = false(side,side);
row = floor((side-size(shape,1))/2)+1;
col = floor((side-size(shape,2))/2)+1;
padded(row:row+size(shape,1)-1,col:col+size(shape,2)-1) = shape;
crop = imresize(single(padded),[48 48]);
end

function deleteFrame(path)
if isfile(path), delete(path); end
end
