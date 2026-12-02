
clc;
clear;
close all;

%% STEP 58: LOCAL VESSEL CONTRAST ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP58_Local_Contrast_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 58: LOCAL CONTRAST ANALYSIS =====\n');

%% 1. LOAD IMAGE AND MASKS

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

%% 2. REPEAT ORIGINAL SEGMENTATION PIPELINE

I_double = im2double(I);

greenChannel = I_double(:,:,2);

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

invertedInput = imcomplement(enhancedImage);

scales = 4:2:20;

fiberResponseRaw = fibermetric(invertedInput, scales);

fiberResponse = mat2gray(fiberResponseRaw);

threshold = 0.80;

segmentation = (fiberResponse >= threshold) & FOV;

TP = segmentation & GT_FOV;
FN = ~segmentation & GT_FOV;

fprintf('\nTP pixels: %d\n', nnz(TP));
fprintf('FN pixels: %d\n', nnz(FN));

%% 3. DEFINE LOCAL NEIGHBOURHOOD

windowSize = 15;

fprintf('\nLocal neighbourhood: %d x %d pixels\n', ...
    windowSize, windowSize);

%% 4. CALCULATE LOCAL CONTRAST: GREEN CHANNEL

greenLocalMean = imboxfilt(greenChannel, windowSize);

greenLocalMeanSquare = imboxfilt( ...
    greenChannel.^2, windowSize);

greenLocalStd = sqrt(max( ...
    greenLocalMeanSquare - greenLocalMean.^2, 0));

% Dark-vessel contrast relative to local mean
greenDarkContrast = greenLocalMean - greenChannel;

greenNormalizedContrast = greenDarkContrast ./ ...
    (greenLocalMean + eps);

%% 5. CALCULATE LOCAL CONTRAST: CLAHE IMAGE

enhancedLocalMean = imboxfilt(enhancedImage, windowSize);

enhancedLocalMeanSquare = imboxfilt( ...
    enhancedImage.^2, windowSize);

enhancedLocalStd = sqrt(max( ...
    enhancedLocalMeanSquare - enhancedLocalMean.^2, 0));

enhancedDarkContrast = enhancedLocalMean - enhancedImage;

enhancedNormalizedContrast = enhancedDarkContrast ./ ...
    (enhancedLocalMean + eps);

%% 6. COLLECT TP AND FN CONTRAST VALUES

% Green channel
greenTP = greenDarkContrast(TP);
greenFN = greenDarkContrast(FN);

greenNormTP = greenNormalizedContrast(TP);
greenNormFN = greenNormalizedContrast(FN);

greenStdTP = greenLocalStd(TP);
greenStdFN = greenLocalStd(FN);

% CLAHE enhanced
enhancedTP = enhancedDarkContrast(TP);
enhancedFN = enhancedDarkContrast(FN);

enhancedNormTP = enhancedNormalizedContrast(TP);
enhancedNormFN = enhancedNormalizedContrast(FN);

enhancedStdTP = enhancedLocalStd(TP);
enhancedStdFN = enhancedLocalStd(FN);

%% 7. CREATE STATISTICS TABLE

stageNames = {
    'Green Channel'
    'CLAHE Enhanced'
    };

TP_MeanContrast = [
    mean(greenTP)
    mean(enhancedTP)
    ];

FN_MeanContrast = [
    mean(greenFN)
    mean(enhancedFN)
    ];

TP_MedianContrast = [
    median(greenTP)
    median(enhancedTP)
    ];

FN_MedianContrast = [
    median(greenFN)
    median(enhancedFN)
    ];

TP_MeanNormalized = [
    mean(greenNormTP)
    mean(enhancedNormTP)
    ];

FN_MeanNormalized = [
    mean(greenNormFN)
    mean(enhancedNormFN)
    ];

TP_MeanLocalStd = [
    mean(greenStdTP)
    mean(enhancedStdTP)
    ];

FN_MeanLocalStd = [
    mean(greenStdFN)
    mean(enhancedStdFN)
    ];

contrastTable = table( ...
    stageNames, ...
    TP_MeanContrast, ...
    FN_MeanContrast, ...
    TP_MedianContrast, ...
    FN_MedianContrast, ...
    TP_MeanNormalized, ...
    FN_MeanNormalized, ...
    TP_MeanLocalStd, ...
    FN_MeanLocalStd, ...
    'VariableNames', { ...
    'Stage', ...
    'TP_MeanContrast', ...
    'FN_MeanContrast', ...
    'TP_MedianContrast', ...
    'FN_MedianContrast', ...
    'TP_MeanNormalizedContrast', ...
    'FN_MeanNormalizedContrast', ...
    'TP_MeanLocalStd', ...
    'FN_MeanLocalStd'});

fprintf('\n===== TP VS FN LOCAL CONTRAST STATISTICS =====\n');

disp(contrastTable);

%% 8. FIGURE 1: LOCAL CONTRAST MAPS

figure('Name', 'STEP 58 - Local Contrast Maps', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(2,3,1);
imshow(greenChannel, []);
title('Green Channel');

subplot(2,3,2);
imshow(greenDarkContrast, []);
title('Green Local Dark Contrast');

subplot(2,3,3);
imshow(greenNormalizedContrast, []);
title('Green Normalized Contrast');

subplot(2,3,4);
imshow(enhancedImage, []);
title('CLAHE Enhanced');

subplot(2,3,5);
imshow(enhancedDarkContrast, []);
title('CLAHE Local Dark Contrast');

subplot(2,3,6);
imshow(enhancedNormalizedContrast, []);
title('CLAHE Normalized Contrast');

sgtitle('STEP 58: Local Contrast Visualization');

drawnow;

%% 9. FIGURE 2: TP VS FN CONTRAST DISTRIBUTIONS

figure('Name', 'STEP 58 - Contrast Distributions', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(2,2,1);

histogram(greenTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(greenFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

title('Green Channel: Local Dark Contrast');
xlabel('Local Contrast');
ylabel('Probability');
legend('TP', 'FN');
grid on;

subplot(2,2,2);

histogram(enhancedTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(enhancedFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

title('CLAHE: Local Dark Contrast');
xlabel('Local Contrast');
ylabel('Probability');
legend('TP', 'FN');
grid on;

subplot(2,2,3);

histogram(greenNormTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(greenNormFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

title('Green: Normalized Local Contrast');
xlabel('Normalized Contrast');
ylabel('Probability');
legend('TP', 'FN');
grid on;

subplot(2,2,4);

histogram(enhancedNormTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(enhancedNormFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

title('CLAHE: Normalized Local Contrast');
xlabel('Normalized Contrast');
ylabel('Probability');
legend('TP', 'FN');
grid on;

sgtitle('TP vs FN Local Contrast Distributions');

drawnow;

%% 10. FIGURE 3: LOCAL STANDARD DEVIATION

figure('Name', 'STEP 58 - Local Standard Deviation', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,2,1);

histogram(greenStdTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(greenStdFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

title('Green Channel Local Variation');
xlabel('Local Standard Deviation');
ylabel('Probability');
legend('TP', 'FN');
grid on;

subplot(1,2,2);

histogram(enhancedStdTP, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(enhancedStdFN, 50, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

title('CLAHE Local Variation');
xlabel('Local Standard Deviation');
ylabel('Probability');
legend('TP', 'FN');
grid on;

sgtitle('Local Intensity Variation: TP vs FN');

drawnow;

%% 11. SAVE RESULTS

writetable(contrastTable, fullfile(outputFolder, ...
    'STEP58_Local_Contrast_Statistics.csv'));

save(fullfile(outputFolder, ...
    'STEP58_Local_Contrast_Results.mat'), ...
    'contrastTable', ...
    'greenDarkContrast', ...
    'greenNormalizedContrast', ...
    'enhancedDarkContrast', ...
    'enhancedNormalizedContrast', ...
    'greenLocalStd', ...
    'enhancedLocalStd', ...
    'TP', 'FN', ...
    'windowSize', 'scales', 'threshold');

fprintf('\n===== STEP 58 FILES SAVED =====\n');

fprintf('1. STEP58_Local_Contrast_Statistics.csv\n');
fprintf('2. STEP58_Local_Contrast_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 58 COMPLETED =====\n');
