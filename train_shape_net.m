function train_shape_net()
%TRAIN_SHAPE_NET Train and save a small convolutional classifier.
[images,labels] = generate_shapes();
layers = [
    imageInputLayer([48 48 1],Normalization="none")
    convolution2dLayer(3,12,Padding="same")
    reluLayer
    maxPooling2dLayer(2,Stride=2)
    convolution2dLayer(3,24,Padding="same")
    reluLayer
    maxPooling2dLayer(2,Stride=2)
    fullyConnectedLayer(3)
    softmaxLayer];
options = trainingOptions("adam",MaxEpochs=8,MiniBatchSize=64, ...
    InitialLearnRate=0.001,Shuffle="every-epoch", ...
    Verbose=false,Plots="none");
net = trainnet(images,labels,layers,"crossentropy",options);
classNames = ["circle","square","triangle"];
save("shape_net.mat","net","classNames");
disp("Saved shape_net.mat. Now run run_shape_sorter.");
end
