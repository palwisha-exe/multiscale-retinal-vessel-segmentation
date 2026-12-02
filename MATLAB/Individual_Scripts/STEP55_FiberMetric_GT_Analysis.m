
clc;
clear;
close all;

%% STEP 55: FIBERMETRIC RESPONSE VS GROUND TRUTH

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP55_FiberMetric_GT_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 55: FIBERMETRIC VS GROUND TRUTH =====\n');

%% 1. LOAD ORIGINAL IMAGE, GT AND FOV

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

if ~isequal(size(GT), size(FOV), size(I(:,:,1)))
    error('Image, GT and FOV dimensions do not match.');
end

fprintf('\nImage dimensions: %d x %d\n', ...
    size(I,1), size(I,2));

%% 2. GREEN CHANNEL EXTRACTION

I_double = im2double(I);

greenChannel = I_double(:,:,2);

%% 3. CLAHE ENHANCEMENT

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

%% 4. INVERT ENHANCED IMAGE

invertedInput = imcomplement(enhancedImage);

%% 5. FIBERMETRIC RESPONSE

scales = 4:2:20;

fiberResponseRaw = fibermetric(invertedInput, scales);

fiberResponse = mat2gray(fiberResponseRaw);

%% 6. APPLY FIXED THRESHOLD

threshold = 0.80;

segmentation = fiberResponse >= threshold;

segmentation = segmentation & FOV;

GT_FOV = GT & FOV;

TP = segmentation & GT_FOV;
FP = segmentation & ~GT & FOV;
FN = ~segmentation & GT_FOV;
TN = ~segmentation & ~GT & FOV;

%% 7. CALCULATE RESPONSE DISTRIBUTIONS

responseTP = fiberResponse(TP);
responseFN = fiberResponse(FN);
responseFP = fiberResponse(FP);
responseTN = fiberResponse(TN);

classNames = {
    'True Positive'
    'False Negative'
    'False Positive'
    'True Negative'
    };

classCounts = [
    nnz(TP)
    nnz(FN)
    nnz(FP)
    nnz(TN)
    ];

meanResponse = [
    mean(responseTP)
    mean(responseFN)
    mean(responseFP)
    mean(responseTN)
    ];

medianResponse = [
    median(responseTP)
    median(responseFN)
    median(responseFP)
    median(responseTN)
    ];

maxResponse = [
    max(responseTP)
    max(responseFN)
    max(responseFP)
    max(responseTN)
    ];

minResponse = [
    min(responseTP)
    min(responseFN)
    min(responseFP)
    min(responseTN)
    ];

responseTable = table( ...
    classNames, ...
    classCounts, ...
    meanResponse, ...
    medianResponse, ...
    minResponse, ...
    maxResponse, ...
    'VariableNames', { ...
    'Class', 'PixelCount', 'MeanResponse', ...
    'MedianResponse', 'MinimumResponse', ...
    'MaximumResponse'});

fprintf('\n===== RESPONSE STATISTICS =====\n');

disp(responseTable);

%% 8. CHECK TOP 10 FN COMPONENTS

CC = bwconncomp(FN, 8);

stats = regionprops(CC, ...
    'Area', 'PixelIdxList', 'Centroid');

if CC.NumObjects == 0
    error('No FN components found.');
end

areas = [stats.Area]';

[sortedAreas, sortOrder] = sort(areas, 'descend');

topCount = min(10, CC.NumObjects);

topIndices = sortOrder(1:topCount);

topRank = (1:topCount)';
topArea = zeros(topCount,1);
topMeanResponse = zeros(topCount,1);
topMedianResponse = zeros(topCount,1);
topMaxResponse = zeros(topCount,1);
topCentroidX = zeros(topCount,1);
topCentroidY = zeros(topCount,1);

for k = 1:topCount

    idx = topIndices(k);

    pixelIndices = stats(idx).PixelIdxList;

    values = fiberResponse(pixelIndices);

    topArea(k) = stats(idx).Area;

    topMeanResponse(k) = mean(values);
    topMedianResponse(k) = median(values);
    topMaxResponse(k) = max(values);

    topCentroidX(k) = stats(idx).Centroid(1);
    topCentroidY(k) = stats(idx).Centroid(2);

end

topFNTable = table( ...
    topRank, topArea, ...
    topCentroidX, topCentroidY, ...
    topMeanResponse, topMedianResponse, ...
    topMaxResponse, ...
    'VariableNames', { ...
    'Rank', 'Area', 'CentroidX', 'CentroidY', ...
    'MeanResponse', 'MedianResponse', 'MaxResponse'});

fprintf('\n===== TOP 10 FN COMPONENT RESPONSE =====\n');

disp(topFNTable);

%% 9. FIGURE 1: PROCESSING STAGES

figure('Name', 'STEP 55 - Processing Stages', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(2,3,1);
imshow(I);
title('Original Image');

subplot(2,3,2);
imshow(greenChannel, []);
title('Green Channel');

subplot(2,3,3);
imshow(enhancedImage, []);
title('CLAHE Enhanced');

subplot(2,3,4);
imshow(invertedInput, []);
title('Inverted Image');

subplot(2,3,5);
imshow(fiberResponse, []);
title('Normalized FiberMetric Response');

subplot(2,3,6);
imshow(segmentation);
title('Final Segmentation');

sgtitle('STEP 55: Image Processing Pipeline');

drawnow;

%% 10. FIGURE 2: GT AND FN COMPARISON

figure('Name', 'STEP 55 - Ground Truth Comparison', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,3,1);
imshow(GT_FOV);
title('Ground Truth');

subplot(1,3,2);
imshow(fiberResponse, []);
title('FiberMetric Response');

subplot(1,3,3);

errorMap = zeros(size(GT));

errorMap(TP) = 1;
errorMap(FP) = 2;
errorMap(FN) = 3;

imshow(errorMap, []);

title('Error Map: TP=1, FP=2, FN=3');

sgtitle('Ground Truth vs FiberMetric Segmentation');

drawnow;

%% 11. FIGURE 3: RESPONSE DISTRIBUTION

figure('Name', 'STEP 55 - Response Distribution', ...
    'NumberTitle', 'off', 'Color', 'white');

hold on;

histogram(responseTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

histogram(responseFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

histogram(responseFP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

xline(threshold, '--k', 'Threshold 0.80');

hold off;

xlabel('Normalized FiberMetric Response');
ylabel('Probability');

title('FiberMetric Response Distribution');

legend('True Positive', 'False Negative', ...
    'False Positive', 'Threshold');

grid on;

drawnow;

%% 12. FIGURE 4: TOP 10 FN RESPONSE

figure('Name', 'STEP 55 - Top 10 FN Responses', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(topRank, [topMeanResponse topMedianResponse]);

xlabel('FN Component Rank');
ylabel('FiberMetric Response');

title('Response of Largest 10 FN Components');

legend('Mean Response', 'Median Response');

grid on;

drawnow;

%% 13. SAVE RESULTS

writetable(responseTable, fullfile(outputFolder, ...
    'STEP55_Response_Statistics.csv'));

writetable(topFNTable, fullfile(outputFolder, ...
    'STEP55_Top10_FN_Response.csv'));

save(fullfile(outputFolder, ...
    'STEP55_FiberMetric_Results.mat'), ...
    'responseTable', ...
    'topFNTable', ...
    'fiberResponse', ...
    'segmentation', ...
    'GT', 'FOV', 'TP', 'FP', 'FN', 'TN', ...
    'scales', 'threshold');

fprintf('\n===== STEP 55 FILES SAVED =====\n');

fprintf('1. STEP55_Response_Statistics.csv\n');
fprintf('2. STEP55_Top10_FN_Response.csv\n');
fprintf('3. STEP55_FiberMetric_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 55 COMPLETED =====\n');
