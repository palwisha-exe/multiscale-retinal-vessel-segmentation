
clc;
clear;
close all;

%% STEP 67: EXTENDED SCALE SEGMENTATION COMPARISON

fprintf('============================================\n');
fprintf(' STEP 67: EXTENDED SCALE SEGMENTATION\n');
fprintf('============================================\n');

%% 1. PATHS AND SETTINGS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP67_Extended_Scale_Segmentation');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

imageNumbers = 2:15;

threshold = 0.80;

%% 2. SCALE CONFIGURATIONS

configurationNames = {
    'Baseline_4_20'
    'Extended_4_44'
    'Extended_4_46'
    'Extended_4_48'
    'Extended_4_50'
};

scaleConfigurations = {
    4:2:20
    4:2:44
    4:2:46
    4:2:48
    4:2:50
};

numConfigurations = numel(scaleConfigurations);
numImages = numel(imageNumbers);

%% 3. PREALLOCATE RESULTS

totalRows = numImages * numConfigurations;

ImageName = strings(totalRows, 1);
Configuration = strings(totalRows, 1);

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

%% 4. PROCESS HELD-OUT IMAGES

for imageIndex = 1:numImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n--------------------------------------------\n');
    fprintf('Processing Image: %s\n', baseName);
    fprintf('--------------------------------------------\n');

    %% Load original image

    imagePath = fullfile(imageFolder, [baseName '.jpg']);

    I = imread(imagePath);

    I_double = im2double(I);

    %% Extract green channel

    greenChannel = I_double(:,:,2);

    %% CLAHE enhancement

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    %% Invert enhanced image

    invertedInput = imcomplement(enhancedImage);

    %% Load ground truth

    gtPath = fullfile(gtFolder, [baseName '.tif']);

    GT_raw = imread(gtPath);

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    GT = GT_raw > 0;

    %% Load FOV mask

    maskPath = fullfile(maskFolder, ...
        [baseName '_mask.tif']);

    FOV_raw = imread(maskPath);

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    FOV = FOV_raw > 0;

    %% Check dimensions

    if ~isequal(size(GT), size(FOV), size(invertedInput))

        error('Image, GT and FOV dimensions do not match: %s', ...
            baseName);

    end

    %% Restrict ground truth to FOV

    GT = GT & FOV;

    %% Evaluate all configurations

    for configIndex = 1:numConfigurations

        currentName = configurationNames{configIndex};

        currentScales = scaleConfigurations{configIndex};

        fprintf('\nConfiguration: %s\n', currentName);

        fprintf('Scales: %d to %d\n', ...
            currentScales(1), currentScales(end));

        %% FiberMetric response

        fiberResponse = fibermetric( ...
            invertedInput, currentScales);

        %% Normalize response

        normalizedResponse = mat2gray(fiberResponse);

        %% Apply fixed threshold

        segmentation = ...
            (normalizedResponse >= threshold) & FOV;

        %% Calculate confusion matrix

        TP = sum(segmentation(:) & GT(:));

        FP = sum(segmentation(:) & ~GT(:) & FOV(:));

        FN = sum(~segmentation(:) & GT(:));

        TN = sum(~segmentation(:) & ~GT(:) & FOV(:));

        %% Calculate performance metrics

        diceScore = (2 * TP) / ...
            (2 * TP + FP + FN);

        sensitivityScore = TP / (TP + FN);

        specificityScore = TN / (TN + FP);

        precisionScore = TP / (TP + FP);

        accuracyScore = (TP + TN) / ...
            (TP + TN + FP + FN);

        %% Store results

        row = row + 1;

        ImageName(row) = string(baseName);

        Configuration(row) = string(currentName);

        TP_values(row) = TP;
        FP_values(row) = FP;
        FN_values(row) = FN;
        TN_values(row) = TN;

        Dice(row) = diceScore;
        Sensitivity(row) = sensitivityScore;
        Specificity(row) = specificityScore;
        Precision(row) = precisionScore;
        Accuracy(row) = accuracyScore;

        %% Display results

        fprintf('TP: %d\n', TP);
        fprintf('FP: %d\n', FP);
        fprintf('FN: %d\n', FN);
        fprintf('TN: %d\n', TN);

        fprintf('Dice: %.5f\n', diceScore);
        fprintf('Sensitivity: %.5f\n', sensitivityScore);
        fprintf('Specificity: %.5f\n', specificityScore);
        fprintf('Precision: %.5f\n', precisionScore);
        fprintf('Accuracy: %.5f\n', accuracyScore);

        %% Release temporary variables

        clear fiberResponse normalizedResponse segmentation;

    end
end

%% 5. CREATE DETAILED RESULTS TABLE

resultsTable = table( ...
    ImageName, Configuration, ...
    TP_values, FP_values, FN_values, TN_values, ...
    Dice, Sensitivity, Specificity, Precision, Accuracy);

writetable(resultsTable, fullfile(outputFolder, ...
    'STEP67_All_Image_Results.csv'));

%% 6. CALCULATE MEAN PERFORMANCE BY CONFIGURATION

MeanDice = zeros(numConfigurations, 1);
StdDice = zeros(numConfigurations, 1);

MeanSensitivity = zeros(numConfigurations, 1);
StdSensitivity = zeros(numConfigurations, 1);

MeanSpecificity = zeros(numConfigurations, 1);
StdSpecificity = zeros(numConfigurations, 1);

MeanPrecision = zeros(numConfigurations, 1);
StdPrecision = zeros(numConfigurations, 1);

MeanAccuracy = zeros(numConfigurations, 1);
StdAccuracy = zeros(numConfigurations, 1);

for i = 1:numConfigurations

    selected = resultsTable.Configuration == ...
        string(configurationNames{i});

    MeanDice(i) = mean(resultsTable.Dice(selected));
    StdDice(i) = std(resultsTable.Dice(selected));

    MeanSensitivity(i) = mean(resultsTable.Sensitivity(selected));
    StdSensitivity(i) = std(resultsTable.Sensitivity(selected));

    MeanSpecificity(i) = mean(resultsTable.Specificity(selected));
    StdSpecificity(i) = std(resultsTable.Specificity(selected));

    MeanPrecision(i) = mean(resultsTable.Precision(selected));
    StdPrecision(i) = std(resultsTable.Precision(selected));

    MeanAccuracy(i) = mean(resultsTable.Accuracy(selected));
    StdAccuracy(i) = std(resultsTable.Accuracy(selected));

end

summaryTable = table( ...
    string(configurationNames), ...
    MeanDice, StdDice, ...
    MeanSensitivity, StdSensitivity, ...
    MeanSpecificity, StdSpecificity, ...
    MeanPrecision, StdPrecision, ...
    MeanAccuracy, StdAccuracy, ...
    'VariableNames', { ...
    'Configuration', ...
    'MeanDice', 'StdDice', ...
    'MeanSensitivity', 'StdSensitivity', ...
    'MeanSpecificity', 'StdSpecificity', ...
    'MeanPrecision', 'StdPrecision', ...
    'MeanAccuracy', 'StdAccuracy'});

writetable(summaryTable, fullfile(outputFolder, ...
    'STEP67_Performance_Summary.csv'));

%% 7. COMPARE EXTENDED CONFIGURATIONS WITH BASELINE

baselineIndex = 1;

baselineDice = MeanDice(baselineIndex);
baselineSensitivity = MeanSensitivity(baselineIndex);
baselineSpecificity = MeanSpecificity(baselineIndex);
baselinePrecision = MeanPrecision(baselineIndex);
baselineAccuracy = MeanAccuracy(baselineIndex);

DiceDifference = MeanDice - baselineDice;

SensitivityDifference = ...
    MeanSensitivity - baselineSensitivity;

SpecificityDifference = ...
    MeanSpecificity - baselineSpecificity;

PrecisionDifference = ...
    MeanPrecision - baselinePrecision;

AccuracyDifference = ...
    MeanAccuracy - baselineAccuracy;

baselineComparison = table( ...
    string(configurationNames), ...
    DiceDifference, ...
    SensitivityDifference, ...
    SpecificityDifference, ...
    PrecisionDifference, ...
    AccuracyDifference, ...
    'VariableNames', { ...
    'Configuration', ...
    'DiceDifference', ...
    'SensitivityDifference', ...
    'SpecificityDifference', ...
    'PrecisionDifference', ...
    'AccuracyDifference'});

writetable(baselineComparison, fullfile(outputFolder, ...
    'STEP67_Baseline_Comparison.csv'));

%% 8. FIND BEST CONFIGURATION BY MEAN DICE

[bestDice, bestIndex] = max(MeanDice);

bestConfiguration = configurationNames{bestIndex};

fprintf('\n============================================\n');
fprintf(' BEST CONFIGURATION BY MEAN DICE\n');
fprintf('============================================\n');

fprintf('Configuration: %s\n', bestConfiguration);

fprintf('Mean Dice: %.5f\n', bestDice);

%% 9. DISPLAY RESULTS

fprintf('\n============================================\n');
fprintf(' STEP 67: PERFORMANCE SUMMARY\n');
fprintf('============================================\n');

disp(summaryTable);

fprintf('\nBASELINE COMPARISON:\n');

disp(baselineComparison);

%% 10. SAVE MATLAB RESULTS

save(fullfile(outputFolder, ...
    'STEP67_Extended_Segmentation_Results.mat'), ...
    'resultsTable', ...
    'summaryTable', ...
    'baselineComparison', ...
    'scaleConfigurations', ...
    'configurationNames', ...
    'threshold', ...
    'imageNumbers', ...
    'bestConfiguration');

fprintf('\n============================================\n');
fprintf(' STEP 67 COMPLETED SUCCESSFULLY\n');
fprintf('============================================\n');

fprintf('\nResults saved in:\n%s\n', outputFolder);
