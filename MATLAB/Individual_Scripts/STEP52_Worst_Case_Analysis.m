
clc;
clear;
close all;

%% STEP 52: WORST-CASE IMAGE ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, 'Results', ...
    'STEP52_Worst_Case_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 52: WORST-CASE IMAGE ANALYSIS =====\n');

%% 1. SELECT WORST-PERFORMING IMAGE

baseName = '03_h';

imageFile = fullfile(imageFolder, [baseName, '.jpg']);
gtFile = fullfile(gtFolder, [baseName, '.tif']);
fovFile = fullfile(maskFolder, [baseName, '_mask.tif']);

if ~isfile(imageFile)
    error('Original image not found: %s', imageFile);
end

if ~isfile(gtFile)
    error('Ground truth not found: %s', gtFile);
end

if ~isfile(fovFile)
    error('FOV mask not found: %s', fovFile);
end

%% 2. LOAD ORIGINAL IMAGE

I = imread(imageFile);

I_double = im2double(I);

fprintf('\nOriginal image loaded: %s\n', baseName);

%% 3. EXTRACT GREEN CHANNEL

greenChannel = I_double(:,:,2);

%% 4. APPLY CLAHE ENHANCEMENT

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

%% 5. INVERT ENHANCED IMAGE

invertedInput = imcomplement(enhancedImage);

%% 6. APPLY FIBERMETRIC

scales = 4:2:20;

fiberResponse = fibermetric(invertedInput, scales);

fiberResponse = mat2gray(fiberResponse);

%% 7. LOAD GROUND TRUTH

GT_raw = imread(gtFile);

if ndims(GT_raw) == 3
    GT_raw = GT_raw(:,:,1);
end

GT = GT_raw > 0;

%% 8. LOAD FIELD OF VIEW MASK

FOV_raw = imread(fovFile);

if ndims(FOV_raw) == 3
    FOV_raw = FOV_raw(:,:,1);
end

FOV = FOV_raw > 0;

%% 9. CHECK IMAGE DIMENSIONS

if ~isequal(size(greenChannel), size(GT), size(FOV))
    error('Image, Ground Truth and FOV dimensions do not match.');
end

%% 10. APPLY FIXED THRESHOLD

threshold = 0.80;

segmentation = fiberResponse >= threshold;

% Restrict segmentation and ground truth to FOV
segmentation = segmentation & FOV;
GT = GT & FOV;

fiberResponse(~FOV) = 0;

%% 11. CALCULATE ERROR COMPONENTS

TP = segmentation & GT;
FP = segmentation & ~GT & FOV;
FN = ~segmentation & GT;

TN = ~segmentation & ~GT & FOV;

%% 12. CALCULATE PERFORMANCE METRICS

TP_count = nnz(TP);
FP_count = nnz(FP);
FN_count = nnz(FN);
TN_count = nnz(TN);

diceScore = (2 * TP_count) / ...
    (2 * TP_count + FP_count + FN_count);

sensitivity = TP_count / (TP_count + FN_count);

specificity = TN_count / (TN_count + FP_count);

precision = TP_count / (TP_count + FP_count);

accuracy = (TP_count + TN_count) / ...
    (TP_count + FP_count + FN_count + TN_count);

fprintf('\n===== 03_h PERFORMANCE RESULTS =====\n');

fprintf('Threshold: %.2f\n', threshold);

fprintf('FiberMetric Scales: ');
disp(scales);

fprintf('True Positives: %d\n', TP_count);
fprintf('False Positives: %d\n', FP_count);
fprintf('False Negatives: %d\n', FN_count);
fprintf('True Negatives: %d\n', TN_count);

fprintf('\nDice Score: %.5f\n', diceScore);
fprintf('Sensitivity: %.5f\n', sensitivity);
fprintf('Specificity: %.5f\n', specificity);
fprintf('Precision: %.5f\n', precision);
fprintf('Accuracy: %.5f\n', accuracy);

%% 13. CREATE RGB ERROR MAP

errorMap = zeros(size(I), 'uint8');

% True Positives = Green
errorMap(:,:,2) = uint8(TP) * 255;

% False Positives = Red
errorMap(:,:,1) = uint8(FP) * 255;

% False Negatives = Blue
errorMap(:,:,3) = uint8(FN) * 255;

%% 14. FIGURE 1: IMAGE PROCESSING STAGES

figure('Name', 'STEP 52 - Processing Stages', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(2,3,1);
imshow(I);
title('Original Retinal Image');

subplot(2,3,2);
imshow(greenChannel, []);
title('Green Channel');

subplot(2,3,3);
imshow(enhancedImage, []);
title('CLAHE Enhanced Image');

subplot(2,3,4);
imshow(invertedInput, []);
title('Inverted Enhanced Image');

subplot(2,3,5);
imshow(fiberResponse, []);
title('FiberMetric Response');

subplot(2,3,6);
imshow(segmentation);
title('Final Segmentation');

sgtitle('STEP 52: Processing Analysis of 03_h');

drawnow;

%% 15. FIGURE 2: GROUND TRUTH AND ERROR ANALYSIS

figure('Name', 'STEP 52 - Error Analysis', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,3,1);
imshow(GT);
title('Ground Truth');

subplot(1,3,2);
imshow(segmentation);
title('Predicted Segmentation');

subplot(1,3,3);
imshow(errorMap);
title('Error Map: TP / FP / FN');

sgtitle('03_h: Ground Truth vs Predicted Segmentation');

drawnow;

%% 16. CREATE ANALYSIS SUMMARY

metricNames = { ...
    'True Positives'; ...
    'False Positives'; ...
    'False Negatives'; ...
    'True Negatives'; ...
    'Dice'; ...
    'Sensitivity'; ...
    'Specificity'; ...
    'Precision'; ...
    'Accuracy'};

metricValues = [ ...
    TP_count; ...
    FP_count; ...
    FN_count; ...
    TN_count; ...
    diceScore; ...
    sensitivity; ...
    specificity; ...
    precision; ...
    accuracy];

analysisTable = table( ...
    string(metricNames), metricValues, ...
    'VariableNames', {'Metric', 'Value'});

disp(' ');
disp('===== STEP 52 ANALYSIS SUMMARY =====');

disp(analysisTable);

%% 17. SAVE ANALYSIS RESULTS

writetable(analysisTable, fullfile(outputFolder, ...
    'STEP52_03h_Analysis.csv'));

save(fullfile(outputFolder, ...
    'STEP52_03h_Analysis.mat'), ...
    'I', 'greenChannel', 'enhancedImage', ...
    'invertedInput', 'fiberResponse', ...
    'segmentation', 'GT', 'FOV', 'errorMap', ...
    'scales', 'threshold', 'analysisTable');

fprintf('\nAnalysis CSV and MAT files saved.\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 52 COMPLETED =====\n');
