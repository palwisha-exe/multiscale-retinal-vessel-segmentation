
clc;
clear;
close all;

%% STEP 70: FINE-GRAINED THRESHOLD INVESTIGATION
% Configuration: Extended FiberMetric 4:2:44
% Images: 02_h to 15_h

fprintf('============================================\n');
fprintf(' STEP 70: FINE-GRAINED THRESHOLD ANALYSIS\n');
fprintf('============================================\n');

%% 1. PATHS AND SETTINGS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP70_Fine_Threshold_Investigation');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

imageNumbers = 2:15;

fiberScales = 4:2:44;

thresholds = [0.90 0.92 0.94 0.96 0.98];

numImages = numel(imageNumbers);
numThresholds = numel(thresholds);

%% 2. PREALLOCATE RESULTS

totalRows = numImages * numThresholds;

ImageName = strings(totalRows, 1);
Threshold = zeros(totalRows, 1);

TP_values = zeros(totalRows, 1);
FP_values = zeros(totalRows, 1);
FN_values = zeros(totalRows, 1);
TN_values = zeros(totalRows, 1);

Dice = zeros(totalRows, 1);
Sensitivity = zeros(totalRows, 1);
Specificity = zeros(totalRows, 1);
Precision = zeros(totalRows, 1);
Accuracy = zeros(totalRows, 1);

row = 0;

%% 3. PROCESS ALL 14 IMAGES

for imageIndex = 1:numImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n--------------------------------------------\n');
    fprintf('Processing image: %s\n', baseName);
    fprintf('--------------------------------------------\n');

    %% Load original image

    I = imread(fullfile(imageFolder, [baseName '.jpg']));

    I_double = im2double(I);

    %% Green channel

    greenChannel = I_double(:,:,2);

    %% CLAHE enhancement

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    %% Invert image

    invertedInput = imcomplement(enhancedImage);

    %% Load ground truth

    GT_raw = imread(fullfile(gtFolder, [baseName '.tif']));

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    GT = GT_raw > 0;

    %% Load FOV mask

    FOV_raw = imread(fullfile(maskFolder, ...
        [baseName '_mask.tif']));

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    FOV = FOV_raw > 0;

    %% Check dimensions

    if ~isequal(size(GT), size(FOV), size(invertedInput))

        error('Dimension mismatch for image %s', baseName);

    end

    %% Restrict GT to FOV

    GT = GT & FOV;

    %% FiberMetric response

    fprintf('Calculating FiberMetric response...\n');

    fiberResponse = fibermetric(invertedInput, fiberScales);

    %% Normalize response

    normalizedResponse = mat2gray(fiberResponse);

    %% 4. TEST ALL THRESHOLDS

    for thresholdIndex = 1:numThresholds

        currentThreshold = thresholds(thresholdIndex);

        %% Generate segmentation

        segmentation = ...
            (normalizedResponse >= currentThreshold) & FOV;

        %% Confusion matrix

        TP = sum(segmentation(:) & GT(:));

        FP = sum(segmentation(:) & ~GT(:) & FOV(:));

        FN = sum(~segmentation(:) & GT(:));

        TN = sum(~segmentation(:) & ~GT(:) & FOV(:));

        %% Performance metrics

        diceScore = 2 * TP / (2 * TP + FP + FN);

        sensitivityScore = TP / (TP + FN);

        specificityScore = TN / (TN + FP);

        precisionScore = TP / (TP + FP);

        accuracyScore = ...
            (TP + TN) / (TP + TN + FP + FN);

        %% Store results

        row = row + 1;

        ImageName(row) = string(baseName);

        Threshold(row) = currentThreshold;

        TP_values(row) = TP;
        FP_values(row) = FP;
        FN_values(row) = FN;
        TN_values(row) = TN;

        Dice(row) = diceScore;
        Sensitivity(row) = sensitivityScore;
        Specificity(row) = specificityScore;
        Precision(row) = precisionScore;
        Accuracy(row) = accuracyScore;

    end

    fprintf('Completed: %s\n', baseName);

    clear I I_double greenChannel enhancedImage;
    clear invertedInput fiberResponse normalizedResponse;

end

%% 5. CREATE COMPLETE RESULTS TABLE

resultsTable = table( ...
    ImageName, Threshold, ...
    TP_values, FP_values, FN_values, TN_values, ...
    Dice, Sensitivity, Specificity, Precision, Accuracy);

writetable(resultsTable, fullfile(outputFolder, ...
    'STEP70_All_Image_Results.csv'));

%% 6. CALCULATE SUMMARY STATISTICS

MeanDice = zeros(numThresholds, 1);
StdDice = zeros(numThresholds, 1);

MeanSensitivity = zeros(numThresholds, 1);
StdSensitivity = zeros(numThresholds, 1);

MeanSpecificity = zeros(numThresholds, 1);
StdSpecificity = zeros(numThresholds, 1);

MeanPrecision = zeros(numThresholds, 1);
StdPrecision = zeros(numThresholds, 1);

MeanAccuracy = zeros(numThresholds, 1);
StdAccuracy = zeros(numThresholds, 1);

for thresholdIndex = 1:numThresholds

    currentThreshold = thresholds(thresholdIndex);

    selectedRows = resultsTable.Threshold == currentThreshold;

    selectedResults = resultsTable(selectedRows, :);

    MeanDice(thresholdIndex) = mean(selectedResults.Dice);
    StdDice(thresholdIndex) = std(selectedResults.Dice);

    MeanSensitivity(thresholdIndex) = ...
        mean(selectedResults.Sensitivity);

    StdSensitivity(thresholdIndex) = ...
        std(selectedResults.Sensitivity);

    MeanSpecificity(thresholdIndex) = ...
        mean(selectedResults.Specificity);

    StdSpecificity(thresholdIndex) = ...
        std(selectedResults.Specificity);

    MeanPrecision(thresholdIndex) = ...
        mean(selectedResults.Precision);

    StdPrecision(thresholdIndex) = ...
        std(selectedResults.Precision);

    MeanAccuracy(thresholdIndex) = ...
        mean(selectedResults.Accuracy);

    StdAccuracy(thresholdIndex) = ...
        std(selectedResults.Accuracy);

end

summaryTable = table( ...
    thresholds(:), ...
    MeanDice, StdDice, ...
    MeanSensitivity, StdSensitivity, ...
    MeanSpecificity, StdSpecificity, ...
    MeanPrecision, StdPrecision, ...
    MeanAccuracy, StdAccuracy, ...
    'VariableNames', { ...
    'Threshold', ...
    'MeanDice', 'StdDice', ...
    'MeanSensitivity', 'StdSensitivity', ...
    'MeanSpecificity', 'StdSpecificity', ...
    'MeanPrecision', 'StdPrecision', ...
    'MeanAccuracy', 'StdAccuracy'});

writetable(summaryTable, fullfile(outputFolder, ...
    'STEP70_Threshold_Summary.csv'));

%% 7. FIND BEST TESTED THRESHOLD

[bestDice, bestIndex] = max(summaryTable.MeanDice);

bestThreshold = summaryTable.Threshold(bestIndex);

fprintf('\n============================================\n');
fprintf(' BEST TESTED THRESHOLD\n');
fprintf('============================================\n');

fprintf('Best threshold: %.2f\n', bestThreshold);

fprintf('Mean Dice: %.5f\n', bestDice);

fprintf('Mean Sensitivity: %.5f\n', ...
    summaryTable.MeanSensitivity(bestIndex));

fprintf('Mean Specificity: %.5f\n', ...
    summaryTable.MeanSpecificity(bestIndex));

fprintf('Mean Precision: %.5f\n', ...
    summaryTable.MeanPrecision(bestIndex));

fprintf('Mean Accuracy: %.5f\n', ...
    summaryTable.MeanAccuracy(bestIndex));

%% 8. DISPLAY SUMMARY TABLE

fprintf('\n============================================\n');
fprintf(' COMPLETE THRESHOLD SUMMARY\n');
fprintf('============================================\n');

disp(summaryTable);

%% 9. FIGURE 1: DICE VS THRESHOLD

figure('Name', 'STEP70 - Mean Dice', ...
    'NumberTitle', 'off');

plot(thresholds, MeanDice, '-o', ...
    'LineWidth', 2, 'MarkerSize', 8);

hold on;

plot(bestThreshold, bestDice, 'rp', ...
    'MarkerSize', 13, 'MarkerFaceColor', 'r');

xlabel('Threshold');
ylabel('Mean Dice');

title('Extended 4:2:44 - Dice vs Threshold');

legend('Mean Dice', 'Best Tested Threshold', ...
    'Location', 'best');

grid on;
hold off;

%% 10. FIGURE 2: SENSITIVITY AND SPECIFICITY

figure('Name', 'STEP70 - Sensitivity and Specificity', ...
    'NumberTitle', 'off');

plot(thresholds, MeanSensitivity, '-o', ...
    'LineWidth', 2, 'MarkerSize', 8);

hold on;

plot(thresholds, MeanSpecificity, '-s', ...
    'LineWidth', 2, 'MarkerSize', 8);

xlabel('Threshold');
ylabel('Mean Score');

title('Sensitivity and Specificity vs Threshold');

legend('Sensitivity', 'Specificity', ...
    'Location', 'best');

grid on;
hold off;

%% 11. FIGURE 3: PRECISION

figure('Name', 'STEP70 - Mean Precision', ...
    'NumberTitle', 'off');

plot(thresholds, MeanPrecision, '-o', ...
    'LineWidth', 2, 'MarkerSize', 8);

xlabel('Threshold');
ylabel('Mean Precision');

title('Precision vs Threshold');

grid on;

%% 12. FIGURE 4: DICE WITH STANDARD DEVIATION

figure('Name', 'STEP70 - Dice Variation', ...
    'NumberTitle', 'off');

errorbar(thresholds, MeanDice, StdDice, '-o', ...
    'LineWidth', 1.5, 'MarkerSize', 7);

xlabel('Threshold');
ylabel('Mean Dice');

title('Mean Dice with Standard Deviation');

grid on;

%% 13. SAVE MAT FILE

save(fullfile(outputFolder, ...
    'STEP70_Fine_Threshold_Results.mat'), ...
    'resultsTable', ...
    'summaryTable', ...
    'thresholds', ...
    'fiberScales', ...
    'imageNumbers', ...
    'bestThreshold', ...
    'bestDice');

fprintf('\n============================================\n');
fprintf(' STEP 70 COMPLETED SUCCESSFULLY\n');
fprintf('============================================\n');

fprintf('\nResults saved in:\n%s\n', outputFolder);
