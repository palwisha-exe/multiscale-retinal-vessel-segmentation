
clc;
clear;
close all;

%% STEP 59: VISUAL FN VERIFICATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

step58File = fullfile(projectFolder, ...
    'Results', 'STEP58_Local_Contrast_Analysis', ...
    'STEP58_Local_Contrast_Results.mat');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP59_Visual_FN_Verification');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 59: VISUAL FN VERIFICATION =====\n');

%% 1. LOAD DATA

I = imread(imageFile);

GT_raw = imread(gtFile);
FOV_raw = imread(fovFile);

if ndims(GT_raw) == 3
    GT_raw = GT_raw(:,:,1);
end

if ndims(FOV_raw) == 3
    FOV_raw = FOV_raw(:,:,1);
end

GT = GT_raw > 0;
FOV = FOV_raw > 0;

GT_FOV = GT & FOV;

S = load(step58File);

TP = S.TP;
FN = S.FN;

greenDarkContrast = S.greenDarkContrast;
enhancedDarkContrast = S.enhancedDarkContrast;

%% 2. RECREATE IMAGE PROCESSING STAGES

I_double = im2double(I);

greenChannel = I_double(:,:,2);

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

invertedInput = imcomplement(enhancedImage);

fiberResponse = mat2gray( ...
    fibermetric(invertedInput, 4:2:20));

segmentation = (fiberResponse >= 0.80) & FOV;

fprintf('TP pixels: %d\n', nnz(TP));
fprintf('FN pixels: %d\n', nnz(FN));

%% 3. SELECT LARGE FN REGIONS

CC = bwconncomp(FN, 8);

stats = regionprops(CC, ...
    'Area', 'Centroid', 'BoundingBox');

if isempty(stats)
    error('No FN components found.');
end

areas = [stats.Area];

[sortedAreas, order] = sort(areas, 'descend');

numberToShow = min(6, numel(order));

selectedIndices = order(1:numberToShow);

fprintf('\nLargest %d FN components:\n', numberToShow);

for k = 1:numberToShow
    fprintf('Region %d: Area = %d pixels\n', ...
        k, sortedAreas(k));
end

%% 4. FIGURE: OVERALL ERROR DISTRIBUTION

figure('Name', 'STEP 59 - Overall Error Map', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,3,1);
imshow(I);
title('Original Retinal Image');

subplot(1,3,2);
imshow(GT_FOV);
title('Ground Truth Vessels');

subplot(1,3,3);

errorMap = zeros([size(FN), 3]);

errorMap(:,:,1) = FN;
errorMap(:,:,2) = TP;

imshow(errorMap);
title('TP Green / FN Red');

sgtitle('Overall Vessel Segmentation Errors');

%% 5. FIGURE: SELECTED FN COMPONENTS

figure('Name', 'STEP 59 - Largest FN Regions', ...
    'NumberTitle', 'off', 'Color', 'white');

for k = 1:numberToShow

    componentNumber = selectedIndices(k);

    componentMask = false(size(FN));

    componentMask(CC.PixelIdxList{componentNumber}) = true;

    bbox = stats(componentNumber).BoundingBox;

    x1 = max(1, floor(bbox(1)) - 30);
    y1 = max(1, floor(bbox(2)) - 30);

    x2 = min(size(I,2), ...
        ceil(bbox(1) + bbox(3)) + 30);

    y2 = min(size(I,1), ...
        ceil(bbox(2) + bbox(4)) + 30);

    originalCrop = I(y1:y2, x1:x2, :);

    gtCrop = GT_FOV(y1:y2, x1:x2);
    fnCrop = componentMask(y1:y2, x1:x2);

    responseCrop = fiberResponse(y1:y2, x1:x2);

    contrastCrop = enhancedDarkContrast(y1:y2, x1:x2);

    % Red highlight for selected FN component
    redOverlay = cat(3, ...
        ones(size(fnCrop)), ...
        zeros(size(fnCrop)), ...
        zeros(size(fnCrop)));

    subplot(2,3,k);

    imshow(originalCrop);
    hold on;

    h = imshow(redOverlay);
    set(h, 'AlphaData', double(fnCrop) * 0.65);

    hold off;

    title(sprintf('FN Region %d | Area %d', ...
        k, stats(componentNumber).Area));

end

sgtitle('Largest Missed Vessel Regions (Red)');

%% 6. FIGURE: IMAGE RESPONSE AND CONTRAST

figure('Name', 'STEP 59 - FN Contrast Verification', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(2,2,1);
imshow(enhancedImage, []);
title('CLAHE Enhanced Image');

subplot(2,2,2);
imshow(enhancedDarkContrast, []);
title('Local Dark Contrast');

subplot(2,2,3);
imshow(fiberResponse, []);
title('FiberMetric Response');

subplot(2,2,4);

imshow(FN);
title('False Negative Mask');

sgtitle('Processing Evidence for Missed Vessels');

%% 7. SAVE COMPONENT INFORMATION

RegionNumber = (1:numberToShow)';

ComponentArea = zeros(numberToShow,1);
CentroidX = zeros(numberToShow,1);
CentroidY = zeros(numberToShow,1);
MeanFiberResponse = zeros(numberToShow,1);
MeanLocalContrast = zeros(numberToShow,1);

for k = 1:numberToShow

    idx = selectedIndices(k);

    pixels = CC.PixelIdxList{idx};

    ComponentArea(k) = stats(idx).Area;

    CentroidX(k) = stats(idx).Centroid(1);
    CentroidY(k) = stats(idx).Centroid(2);

    MeanFiberResponse(k) = mean(fiberResponse(pixels));

    MeanLocalContrast(k) = mean( ...
        enhancedDarkContrast(pixels));

end

componentTable = table( ...
    RegionNumber, ...
    ComponentArea, ...
    CentroidX, ...
    CentroidY, ...
    MeanFiberResponse, ...
    MeanLocalContrast);

disp(componentTable);

writetable(componentTable, ...
    fullfile(outputFolder, ...
    'STEP59_FN_Visual_Components.csv'));

save(fullfile(outputFolder, ...
    'STEP59_FN_Visual_Results.mat'), ...
    'componentTable', ...
    'selectedIndices', ...
    'numberToShow', ...
    'TP', 'FN');

fprintf('\n===== STEP 59 COMPLETED =====\n');

fprintf('Output folder:\n%s\n', outputFolder);
