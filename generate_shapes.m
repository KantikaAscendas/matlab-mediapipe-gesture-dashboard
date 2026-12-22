function [images, labels] = generate_shapes(perClass, seed)
%GENERATE_SHAPES Synthetic binary shape images for CNN training.
if nargin < 1, perClass = 400; end
if nargin < 2, seed = 42; end
rng(seed);
[x,y] = meshgrid(1:48,1:48);
names = ["circle","square","triangle"];
images = zeros(48,48,1,3*perClass,'single');
labelText = strings(3*perClass,1);
index = 0;
for classIndex = 1:3
    for sample = 1:perClass
        index = index + 1;
        cx = 24.5 + 3*randn; cy = 24.5 + 3*randn;
        radius = 12 + 3*rand;
        angle = (rand-0.5)*0.8;
        u = (x-cx)*cos(angle) + (y-cy)*sin(angle);
        v = -(x-cx)*sin(angle) + (y-cy)*cos(angle);
        switch classIndex
            case 1
                mask = u.^2 + v.^2 <= radius^2;
            case 2
                mask = abs(u) <= radius & abs(v) <= radius;
            otherwise
                mask = inpolygon(u,v,[-radius radius 0], ...
                    [radius radius -radius]);
        end
        images(:,:,1,index) = single(mask);
        labelText(index) = names(classIndex);
    end
end
order = randperm(index);
images = images(:,:,:,order);
labels = categorical(labelText(order),names);
end
