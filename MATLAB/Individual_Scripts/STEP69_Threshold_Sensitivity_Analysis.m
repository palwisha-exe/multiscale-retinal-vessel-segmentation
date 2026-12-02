
clc;
clear;
close all;

%% STEP 69: THRESHOLD SENSITIVITY ANALYSIS
% Baseline: 4:2:20
% Extended: 4:2:44
% Images: 02_h to 15_h

fprintf('============================================\n');
fprintf(' STEP 69: THRESHOLD SENSITIVITY ANALYSIS\n');
fprintf('============================================\n');

%% 1. PATHS AND SETTINGS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP69_Threshold_Sensitivity');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

imageNumbers = 2:15;

baselineScales = 4:2:20;
extendedScales = 4:2:44;

thresholds = [0.70 0.75 0.80 0.85 0.90];

configurations = ["Baseline_4_20"; "Extended_4_44"];

numImages = numel(imageNumbers);
numThresholds = numel(thresholds);
numConfigurations = numel(configurations);

%% 2. PREALLOCATE RESULTS

totalRows = numImages * numThresholds * numConfigurations;

ImageName = strings(totalRows, 1);
Configuration = strings(totalRows, 1);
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
    fprintf('Processing: %s\n', baseName);
    fprintf('--------------------------------------------\n');

    %% Load image

    I = imread(fullfile(imageFolder, [baseName '.jpg']));

    I_double = im2double(I);

    %% Green channel

    greenChannel = I_double(:,:,2);

    %% CLAHE

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    %% Invert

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

    %% Dimension check

    if ~isequal(size(GT), size(FOV), size(invertedInput))
        error('Dimension mismatch in %s', baseName);
    end

    %% Restrict GT to FOV

    GT = GT & FOV;

    %% Calculate baseline response

    fprintf('Calculating baseline response...\n');

    baselineResponse = fibermetric( ...
        invertedInput, baselineScales);

    baselineNormalized = mat2gray(baselineResponse);

    %% Calculate extended response

    fprintf('Calculating extended response...\n');

    extendedResponse = fibermetric( ...
        invertedInput, extendedScales);

    extendedNormalized = mat2gray(extendedResponse);

    %% Store normalized responses

    normalizedResponses = {
        baselineNormalized
        extendedNormalized
    };

    %% 4. TEST ALL THRESHOLDS

    for configIndex = 1:numConfigurations

        currentResponse = normalizedResponses{configIndex};

        for thresholdIndex = 1:numThresholds

            currentThreshold = thresholds(thresholdIndex);

            %% Generate segmentation

            segmentation = ...
                (currentResponse >= currentThreshold) & FOV;

            %% Calculate confusion matrix

            TP = sum(segmentation(:) & GT(:));

            FP = sum(segmentation(:) & ~GT(:) & FOV(:));

            FN = sum(~segmentation(:) & GT(:));

            TN = sum(~segmentation(:) & ~GT(:) & FOV(:));

            %% Calculate metrics

            diceScore = 2 * TP / (2 * TP + FP + FN);

            sensitivityScore = TP / (TP + FN);

            specificityScore = TN / (TN + FP);

            precisionScore = TP / (TP + FP);

            accuracyScore = ...
                (TP + TN) / (TP + TN + FP + FN);

            %% Save row

            row = row + 1;

            ImageName(row) = string(baseName);

            Configuration(row) = configurations(configIndex);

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

    end

    fprintf('Completed: %s\n', baseName);

    clear I I_double greenChannel enhancedImage;
    clear invertedInput baselineResponse extendedResponse;
    clear baselineNormalized extendedNormalized;

end

%% 5. CREATE COMPLETE RESULTS TABLE

resultsTable = table( ...
    ImageName, Configuration, Threshold, ...
    TP_values, FP_values, FN_values, TN_values, ...
    Dice, Sensitivity, Specificity, Precision, Accuracy);

writetable(resultsTable, fullfile(outputFolder, ...
    'STEP69_All_Image_Results.csv'));

%% 6. CALCULATE MEAN AND STANDARD DEVIATION

summaryRows = numConfigurations * numThresholds;

SummaryConfiguration = strings(summaryRows, 1);
SummaryThreshold = zeros(summaryRows, 1);

MeanDice = zeros(summaryRows, 1);
StdDice = zeros(summaryRows, 1);

MeanSensitivity = zeros(summaryRows, 1);
StdSensitivity = zeros(summaryRows, 1);

MeanSpecificity = zeros(summaryRows, 1);
StdSpecificity = zeros(summaryRows, 1);

MeanPrecision = zeros(summaryRows, 1);
StdPrecision = zeros(summaryRows, 1);

MeanAccuracy = zeros(summaryRows, 1);
StdAccuracy = zeros(summaryRows, 1);

summaryRow = 0;

for configIndex = 1:numConfigurations

    for thresholdIndex = 1:numThresholds

        currentConfiguration = configurations(configIndex);

        currentThreshold = thresholds(thresholdIndex);

        selectedRows = ...
            resultsTable.Configuration == currentConfiguration & ...
            resultsTable.Threshold == currentThreshold;

        selectedResults = resultsTable(selectedRows, :);

        summaryRow = summaryRow + 1;

        SummaryConfiguration(summaryRow) = currentConfiguration;

        SummaryThreshold(summaryRow) = currentThreshold;

        MeanDice(summaryRow) = mean(selectedResults.Dice);
        StdDice(summaryRow) = std(selectedResults.Dice);

        MeanSensitivity(summaryRow) = ...
            mean(selectedResults.Sensitivity);

        StdSensitivity(summaryRow) = ...
            std(selectedResults.Sensitivity);

        MeanSpecificity(summaryRow) = ...
            mean(selectedResults.Specificity);

        StdSpecificity(summaryRow) = ...
            std(selectedResults.Specificity);

        MeanPrecision(summaryRow) = ...
            mean(selectedResults.Precision);

        StdPrecision(summaryRow) = ...
            std(selectedResults.Precision);

        MeanAccuracy(summaryRow) = ...
            mean(selectedResults.Accuracy);

        StdAccuracy(summaryRow) = ...
            std(selectedResults.Accuracy);

    end

end

summaryTable = table( ...
    SummaryConfiguration, SummaryThreshold, ...
    MeanDice, StdDice, ...
    MeanSensitivity, StdSensitivity, ...
    MeanSpecificity, StdSpecificity, ...
    MeanPrecision, StdPrecision, ...
    MeanAccuracy, StdAccuracy);

writetable(summaryTable, fullfile(outputFolder, ...
    'STEP69_Threshold_Summary.csv'));

%% 7. FIND BEST THRESHOLD BY MEAN DICE

baselineRows = ...
    summaryTable.SummaryConfiguration == "Baseline_4_20";

extendedRows = ...
    summaryTable.SummaryConfiguration == "Extended_4_44";

baselineSummary = summaryTable(baselineRows, :);
extendedSummary = summaryTable(extendedRows, :);

[baselineBestDice, baselineBestIndex] = ...
    max(baselineSummary.MeanDice);

[extendedBestDice, extendedBestIndex] = ...
    max(extendedSummary.MeanDice);

fprintf('\n============================================\n');
fprintf(' BEST THRESHOLD RESULTS\n');
fprintf('============================================\n');

fprintf('\nBASELINE 4:2:20\n');

fprintf('Best threshold: %.2f\n', ...
    baselineSummary.SummaryThreshold(baselineBestIndex));

fprintf('Mean Dice: %.5f\n', baselineBestDice);

fprintf('\nEXTENDED 4:2:44\n');

fprintf('Best threshold: %.2f\n', ...
    extendedSummary.SummaryThreshold(extendedBestIndex));

fprintf('Mean Dice: %.5f\n', extendedBestDice);

%% 8. DISPLAY SUMMARY TABLE

fprintf('\n============================================\n');
fprintf(' COMPLETE THRESHOLD SUMMARY\n');
fprintf('============================================\n');

disp(summaryTable);

%% 9. FIGURE 1: MEAN DICE

figure('Name', 'STEP69 - Mean Dice', ...
    'NumberTitle', 'off');

plot(baselineSummary.SummaryThreshold, ...
    baselineSummary.MeanDice, '-o', ...
    'LineWidth', 2, 'MarkerSize', 7);

hold on;

plot(extendedSummary.SummaryThreshold, ...
    extendedSummary.MeanDice, '-s', ...
    'LineWidth', 2, 'MarkerSize', 7);

xlabel('Threshold');
ylabel('Mean Dice');

title('Mean Dice vs Threshold');

legend('Baseline 4:2:20', ...
    'Extended 4:2:44', ...
    'Location', 'best');

grid on;
hold off;

%% 10. FIGURE 2: SENSITIVITY

figure('Name', 'STEP69 - Mean Sensitivity', ...
    'NumberTitle', 'off');

plot(baselineSummary.SummaryThreshold, ...
    baselineSummary.MeanSensitivity, '-o', ...
    'LineWidth', 2, 'MarkerSize', 7);

hold on;

plot(extendedSummary.SummaryThreshold, ...
    extendedSummary.MeanSensitivity, '-s', ...
    'LineWidth', 2, 'MarkerSize', 7);

xlabel('Threshold');
ylabel('Mean Sensitivity');

title('Mean Sensitivity vs Threshold');

legend('Baseline 4:2:20', ...
    'Extended 4:2:44', ...
    'Location', 'best');

grid on;
hold off;

%% 11. FIGURE 3: PRECISION

figure('Name', 'STEP69 - Mean Precision', ...
    'NumberTitle', 'off');

plot(baselineSummary.SummaryThreshold, ...
    baselineSummary.MeanPrecision, '-o', ...
    'LineWidth', 2, 'MarkerSize', 7);

hold on;

plot(extendedSummary.SummaryThreshold, ...
    extendedSummary.MeanPrecision, '-s', ...
    'LineWidth', 2, 'MarkerSize', 7);

xlabel('Threshold');
ylabel('Mean Precision');

title('Mean Precision vs Threshold');

legend('Baseline 4:2:20', ...
    'Extended 4:2:44', ...
    'Location', 'best');

grid on;
hold off;

%% 12. FIGURE 4: SPECIFICITY

figure('Name', 'STEP69 - Mean Specificity', ...
    'NumberTitle', 'off');

plot(baselineSummary.SummaryThreshold, ...
    baselineSummary.MeanSpecificity, '-o', ...
    'LineWidth', 2, 'MarkerSize', 7);

hold on;

plot(extendedSummary.SummaryThreshold, ...
    extendedSummary.MeanSpecificity, '-s', ...
    'LineWidth', 2, 'MarkerSize', 7);

xlabel('Threshold');
ylabel('Mean Specificity');

title('Mean Specificity vs Threshold');

legend('Baseline 4:2:20', ...
    'Extended 4:2:44', ...
    'Location', 'best');

grid on;
hold off;

%% 13. SAVE MAT FILE

save(fullfile(outputFolder, ...
    'STEP69_Threshold_Sensitivity_Results.mat'), ...
    'resultsTable', ...
    'summaryTable', ...
    'thresholds', ...
    'baselineScales', ...
    'extendedScales', ...
    'imageNumbers');

fprintf('\n============================================\n');
fprintf(' STEP 69 COMPLETED SUCCESSFULLY\n');
fprintf('============================================\n');

fprintf('\nResults saved in:\n%s\n', outputFolder);
