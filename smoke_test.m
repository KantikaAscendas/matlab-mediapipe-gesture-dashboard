function smoke_test()
%SMOKE_TEST Verify trained network, Python bridge, model, and webcam in MATLAB.
root = fileparts(mfilename("fullpath"));
data = load(fullfile(root,"shape_net.mat"),"net","classNames");
[images,labels] = generate_shapes(1,99);
for k = 1:numel(labels)
    score = extractdata(predict(data.net,images(:,:,:,k)));
    [~,index] = max(score(:));
    fprintf("Synthetic %s -> %s\n",string(labels(k)),data.classNames(index));
end
pythonExe = fullfile(root,".venv","Scripts","python.exe");
modelPath = fullfile(root,"gesture_recognizer.task");
env = pyenv;
if env.Status == "NotLoaded"
    pyenv(Version=pythonExe,ExecutionMode="OutOfProcess");
end
insert(py.sys.path,int32(0),char(root));
camera = py.gesture_camera.GestureCamera(modelPath,int32(0));
cameraCleanup = onCleanup(@() camera.close()); %#ok<NASGU>
framePath = fullfile(tempdir,"gesture_smoke_frame.jpg");
frameCleanup = onCleanup(@() deleteFrame(framePath)); %#ok<NASGU>
result = jsondecode(char(camera.next_frame(framePath)));
frame = imread(framePath);
fprintf("Webcam frame: %d x %d; gesture: %s; score: %.3f\n", ...
    size(frame,2),size(frame,1),string(result.gesture),result.score);
end

function deleteFrame(path)
if isfile(path), delete(path); end
end
