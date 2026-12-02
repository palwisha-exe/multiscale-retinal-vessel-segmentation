
clc;
clear;
close all;

%% STEP 68: COMPARATIVE ERROR ANALYSIS
% Baseline: 4:2:20
% Extended: 4:2:44
% Images: 02_h, 03_h, 05_h

fprintf('============================================\n');
fprintf(' STEP 68: COMPARATIVE ERROR ANALYSIS\n');
fprintf('============================================\n');

%% 1. PATHS AND SETTINGS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP68_Comparative_Error_Analysis');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

imageNumbers = [2 3 5];

baselineScales = 4:2:20;
extendedScales = 4:2:44;

threshold = 0.80;

numImages = numel(imageNumbers);

%% 2. PREALLOCATE RESULTS

ImageName = strings(numImages * 2, 1);
Configuration = strings(numImages * 2, 1);

TP_values = zeros(numImages * 2, 1);
FP_values = zeros(numImages * 2, 1);
FN_values = zeros(numImages * 2, 1);
TN_values = zeros(numImages * 2, 1);

Dice = zeros(numImages * 2, 1);
Sensitivity = zeros(numImages * 2, 1);
Specificity = zeros(numImages * 2, 1);
Precision = zeros(numImages * 2, 1);
Accuracy = zeros(numImages * 2, 1);

changeImage = strings(numImages, 1);

AddedTP = zeros(numImages, 1);
AddedFP = zeros(numImages, 1);
RemovedTP = zeros(numImages, 1);
RemovedFP = zeros(numImages, 1);

row = 0;

%% 3. PROCESS SELECTED IMAGES

for imageIndex = 1:numImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n--------------------------------------------\n');
    fprintf('Processing Image: %s\n', baseName);
    fprintf('--------------------------------------------\n');

    %% Load original image

    I = imread(fullfile(imageFolder, [baseName '.jpg']));

    I_double = im2double(I);

    %% Green channel

    greenChannel = I_double(:,:,2);

    %% CLAHE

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

    %% Restrict ground truth to FOV

    GT = GT & FOV;

    %% BASELINE SEGMENTATION: 4:2:20

    fprintf('Running baseline configuration...\n');

    baselineResponse = fibermetric( ...
        invertedInput, baselineScales);

    baselineNormalized = mat2gray(baselineResponse);

    baselineSegmentation = ...
        (baselineNormalized >= threshold) & FOV;

    %% EXTENDED SEGMENTATION: 4:2:44

    fprintf('Running extended configuration...\n');

    extendedResponse = fibermetric( ...
        invertedInput, extendedScales);

    extendedNormalized = mat2gray(extendedResponse);

    extendedSegmentation = ...
        (extendedNormalized >= threshold) & FOV;

    %% 4. CALCULATE METRICS FOR BOTH CONFIGURATIONS

    configurations = {
        'Baseline_4_20'
        'Extended_4_44'
    };

    segmentations = {
        baselineSegmentation
        extendedSegmentation
    };

    for configIndex = 1:2

        currentSegmentation = segmentations{configIndex};

        TP = sum(currentSegmentation(:) & GT(:));

        FP = sum(currentSegmentation(:) & ~GT(:) & FOV(:));

        FN = sum(~currentSegmentation(:) & GT(:));

        TN = sum(~currentSegmentation(:) & ~GT(:) & FOV(:));

        diceScore = 2 * TP / (2 * TP + FP + FN);

        sensitivityScore = TP / (TP + FN);

        specificityScore = TN / (TN + FP);

        precisionScore = TP / (TP + FP);

        accuracyScore = (TP + TN) / (TP + TN + FP + FN);

        row = row + 1;

        ImageName(row) = string(baseName);

        Configuration(row) = string(configurations{configIndex});

        TP_values(row) = TP;
        FP_values(row) = FP;
        FN_values(row) = FN;
        TN_values(row) = TN;

        Dice(row) = diceScore;
        Sensitivity(row) = sensitivityScore;
        Specificity(row) = specificityScore;
        Precision(row) = precisionScore;
        Accuracy(row) = accuracyScore;

        fprintf('\n%s\n', configurations{configIndex});

        fprintf('TP: %d | FP: %d | FN: %d | TN: %d\n', ...
            TP, FP, FN, TN);

        fprintf('Dice: %.5f\n', diceScore);
        fprintf('Sensitivity: %.5f\n', sensitivityScore);
        fprintf('Specificity: %.5f\n', specificityScore);
        fprintf('Precision: %.5f\n', precisionScore);
        fprintf('Accuracy: %.5f\n', accuracyScore);

    end

    %% 5. COMPARE PIXEL-LEVEL CHANGES

    % Newly detected pixels by extended configuration

    addedPixels = extendedSegmentation & ...
        ~baselineSegmentation & FOV;

    % Pixels detected by baseline but not extended

    removedPixels = baselineSegmentation & ...
        ~extendedSegmentation & FOV;

    % Newly detected true vessel pixels

    addedTPMask = addedPixels & GT;

    % Newly detected false-positive pixels

    addedFPMask = addedPixels & ~GT;

    % Previously detected true vessels now missed

    removedTPMask = removedPixels & GT;

    % Previously detected false positives now removed

    removedFPMask = removedPixels & ~GT;

    addedTPCount = sum(addedTPMask(:));
    addedFPCount = sum(addedFPMask(:));

    removedTPCount = sum(removedTPMask(:));
    removedFPCount = sum(removedFPMask(:));

    changeImage(imageIndex) = string(baseName);

    AddedTP(imageIndex) = addedTPCount;
    AddedFP(imageIndex) = addedFPCount;

    RemovedTP(imageIndex) = removedTPCount;
    RemovedFP(imageIndex) = removedFPCount;

    fprintf('\nPIXEL-LEVEL CHANGES:\n');

    fprintf('Newly detected TP: %d\n', addedTPCount);
    fprintf('Newly introduced FP: %d\n', addedFPCount);

    fprintf('Previously detected TP now missed: %d\n', ...
        removedTPCount);

    fprintf('Previously detected FP now removed: %d\n', ...
        removedFPCount);

    %% 6. CREATE OUTPUT FOLDER FOR IMAGE

    imageOutputFolder = fullfile(outputFolder, baseName);

    if ~exist(imageOutputFolder, 'dir')
        mkdir(imageOutputFolder);
    end

    %% 7. CREATE ERROR MAPS

    baselineErrorMap = makeErrorMap( ...
        baselineSegmentation, GT, FOV);

    extendedErrorMap = makeErrorMap( ...
        extendedSegmentation, GT, FOV);

    differenceMap = makeDifferenceMap( ...
        addedTPMask, addedFPMask, ...
        removedTPMask, removedFPMask);

    %% 8. SAVE ORIGINAL AND MASK IMAGES

    imwrite(I, fullfile(imageOutputFolder, ...
        [baseName '_Original.png']));

    imwrite(uint8(GT) * 255, fullfile(imageOutputFolder, ...
        [baseName '_GroundTruth.png']));

    imwrite(uint8(baselineSegmentation) * 255, ...
        fullfile(imageOutputFolder, ...
        [baseName '_Baseline_Segmentation.png']));

    imwrite(uint8(extendedSegmentation) * 255, ...
        fullfile(imageOutputFolder, ...
        [baseName '_Extended_Segmentation.png']));

    %% 9. SAVE ERROR MAPS

    imwrite(baselineErrorMap, fullfile(imageOutputFolder, ...
        [baseName '_Baseline_ErrorMap.png']));

    imwrite(extendedErrorMap, fullfile(imageOutputFolder, ...
        [baseName '_Extended_ErrorMap.png']));

    imwrite(differenceMap, fullfile(imageOutputFolder, ...
        [baseName '_Difference_Map.png']));

    %% 10. DISPLAY COMPARISON FIGURE

    figure('Name', ['STEP68 - ' baseName], ...
        'NumberTitle', 'off');

    subplot(2,3,1);
    imshow(I);
    title('Original Image');

    subplot(2,3,2);
    imshow(GT);
    title('Ground Truth');

    subplot(2,3,3);
    imshow(baselineSegmentation);
    title('Baseline 4:2:20');

    subplot(2,3,4);
    imshow(extendedSegmentation);
    title('Extended 4:2:44');

    subplot(2,3,5);
    imshow(baselineErrorMap);
    title('Baseline Error Map');

    subplot(2,3,6);
    imshow(extendedErrorMap);
    title('Extended Error Map');

    %% Difference map in separate figure

    figure('Name', ['STEP68 Difference - ' baseName], ...
        'NumberTitle', 'off');

    imshow(differenceMap);

    title('Baseline vs Extended Difference Map');

    %% Release temporary variables

    clear baselineResponse extendedResponse;
    clear baselineNormalized extendedNormalized;
    clear addedPixels removedPixels;
    clear addedTPMask addedFPMask;
    clear removedTPMask removedFPMask;

end

%% 11. CREATE METRICS TABLE

metricsTable = table( ...
    ImageName, Configuration, ...
    TP_values, FP_values, FN_values, TN_values, ...
    Dice, Sensitivity, Specificity, Precision, Accuracy);

writetable(metricsTable, fullfile(outputFolder, ...
    'STEP68_Comparative_Metrics.csv'));

%% 12. CREATE PIXEL CHANGE TABLE

changeTable = table( ...
    changeImage, AddedTP, AddedFP, RemovedTP, RemovedFP, ...
    'VariableNames', { ...
    'ImageName', ...
    'NewlyDetectedTP', ...
    'NewlyIntroducedFP', ...
    'PreviouslyDetectedTPNowMissed', ...
    'PreviouslyDetectedFPNowRemoved'});

writetable(changeTable, fullfile(outputFolder, ...
    'STEP68_Pixel_Change_Analysis.csv'));

%% 13. DISPLAY FINAL TABLES

fprintf('\n============================================\n');
fprintf(' STEP 68: COMPARATIVE METRICS\n');
fprintf('============================================\n');

disp(metricsTable);

fprintf('\nPIXEL CHANGE ANALYSIS:\n');

disp(changeTable);

%% 14. SAVE MAT FILE

save(fullfile(outputFolder, ...
    'STEP68_Comparative_Error_Results.mat'), ...
    'metricsTable', ...
    'changeTable', ...
    'baselineScales', ...
    'extendedScales', ...
    'threshold', ...
    'imageNumbers');

fprintf('\n============================================\n');
fprintf(' STEP 68 COMPLETED SUCCESSFULLY\n');
fprintf('============================================\n');

fprintf('\nResults saved in:\n%s\n', outputFolder);


%% LOCAL FUNCTION 1: ERROR MAP

function RGB = makeErrorMap(segmentation, GT, FOV)

    [rows, cols] = size(GT);

    RGB = zeros(rows, cols, 3, 'uint8');

    TP = segmentation & GT;
    FP = segmentation & ~GT & FOV;
    FN = ~segmentation & GT;

    % Green = True Positive

    RGB(:,:,2) = uint8(TP) * 255;

    % Red = False Positive

    RGB(:,:,1) = uint8(FP) * 255;

    % Blue = False Negative

    RGB(:,:,3) = uint8(FN) * 255;

end


%% LOCAL FUNCTION 2: DIFFERENCE MAP

function RGB = makeDifferenceMap( ...
    addedTP, addedFP, removedTP, removedFP)

    [rows, cols] = size(addedTP);

    RGB = zeros(rows, cols, 3, 'uint8');

    % Green = Newly recovered true vessels

    RGB(:,:,2) = uint8(addedTP) * 255;

    % Red = Newly introduced false positives

    RGB(:,:,1) = uint8(addedFP) * 255;

    % Blue = Previously detected true vessels now missed

    RGB(:,:,3) = uint8(removedTP) * 255;

    % Yellow = Previously detected false positives now removed

    RGB(:,:,1) = RGB(:,:,1) + uint8(removedFP) * 255;

    RGB(:,:,2) = RGB(:,:,2) + uint8(removedFP) * 255;

end
