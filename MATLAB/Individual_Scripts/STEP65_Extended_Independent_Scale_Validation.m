
clc;
clear;
close all;

%% STEP 65: EXTENDED INDEPENDENT SCALE VALIDATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
fovFolder = fullfile(projectFolder, 'Dataset', 'mask');

previousFolder = fullfile(projectFolder, ...
    'Results', 'STEP64_Independent_Scale_Validation');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP65_Extended_Independent_Scale_Validation');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 65: EXTENDED INDEPENDENT SCALE VALIDATION =====\n');

%% 1. PARAMETERS

imageNumbers = 2:15;

% Include previous scales and extended scales
scales = 4:2:50;

numberOfImages = numel(imageNumbers);
numberOfScales = numel(scales);

maxSamplesPerClass = 100000;

randomSeed = 20261201;

%% 2. LOAD STEP 64 RESULTS

previousFile = fullfile(previousFolder, ...
    'STEP64_Independent_Scale_Results.mat');

if ~isfile(previousFile)
    error('STEP 64 MAT file not found.');
end

S64 = load(previousFile);

previousAUC = S64.aucMatrix;
previousScales = S64.scales;

if ~isequal(previousScales, 4:2:30)
    error('STEP 64 scales do not match expected values.');
end

%% 3. INITIALIZE STORAGE

aucMatrix = zeros(numberOfImages, numberOfScales);

positivePixelCounts = zeros(numberOfImages, 1);
negativePixelCounts = zeros(numberOfImages, 1);

sampledPositiveCounts = zeros(numberOfImages, 1);
sampledNegativeCounts = zeros(numberOfImages, 1);

bestScalePerImage = zeros(numberOfImages, 1);
bestAUCPerImage = zeros(numberOfImages, 1);

scale30Index = find(scales == 30);

extendedIndices = find(scales > 30);

%% 4. PROCESS 14 HELD-OUT IMAGES

for imageIndex = 1:numberOfImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n========================================\n');
    fprintf('Processing image: %s\n', baseName);
    fprintf('========================================\n');

    %% LOAD FILES

    I = imread(fullfile(imageFolder, [baseName '.jpg']));

    GT_raw = imread(fullfile(gtFolder, [baseName '.tif']));

    FOV_raw = imread(fullfile(fovFolder, ...
        [baseName '_mask.tif']));

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    expectedSize = [size(I,1), size(I,2)];

    if ~isequal(size(GT_raw), expectedSize) || ...
       ~isequal(size(FOV_raw), expectedSize)

        error('Image and mask dimensions do not match for %s.', ...
            baseName);

    end

    %% PREPARE MASKS

    FOV = FOV_raw > 0;

    GT = (GT_raw > 0) & FOV;

    nonVessel = (~GT) & FOV;

    positiveIndices = find(GT);

    negativeIndices = find(nonVessel);

    nPositive = numel(positiveIndices);

    nNegative = numel(negativeIndices);

    positivePixelCounts(imageIndex) = nPositive;

    negativePixelCounts(imageIndex) = nNegative;

    fprintf('Positive pixels: %d\n', nPositive);
    fprintf('Negative pixels: %d\n', nNegative);

    %% REPRODUCIBLE BALANCED SAMPLING

    sampleCount = min([ ...
        maxSamplesPerClass, ...
        nPositive, ...
        nNegative]);

    rng(randomSeed + imageNumber, 'twister');

    positiveOrder = randperm(nPositive, sampleCount);

    negativeOrder = randperm(nNegative, sampleCount);

    sampledPositiveIndices = ...
        positiveIndices(positiveOrder);

    sampledNegativeIndices = ...
        negativeIndices(negativeOrder);

    sampledPositiveCounts(imageIndex) = sampleCount;

    sampledNegativeCounts(imageIndex) = sampleCount;

    fprintf('Sampled positive pixels: %d\n', sampleCount);
    fprintf('Sampled negative pixels: %d\n', sampleCount);

    %% PREPROCESSING

    I_double = im2double(I);

    greenChannel = I_double(:,:,2);

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    invertedInput = imcomplement(enhancedImage);

    %% 5. REUSE STEP 64 AUC RESULTS

    % Same image, same seed and same sampling method.
    % Therefore the first 14 scales can be reused.

    aucMatrix(imageIndex, 1:numel(previousScales)) = ...
        previousAUC(imageIndex,:);

    %% 6. TEST EXTENDED SCALES ONLY

    for scaleIndex = 1:numberOfScales

        currentScale = scales(scaleIndex);

        if currentScale <= 30
            continue;
        end

        fprintf('Processing extended scale: %d\n', ...
            currentScale);

        responseMap = fibermetric( ...
            invertedInput, currentScale);

        responseMap = double(responseMap);

        positiveScores = responseMap( ...
            sampledPositiveIndices);

        negativeScores = responseMap( ...
            sampledNegativeIndices);

        aucMatrix(imageIndex, scaleIndex) = ...
            calculateAUC(positiveScores, negativeScores);

        clear responseMap positiveScores negativeScores;

    end

    %% BEST SCALE

    [bestAUCPerImage(imageIndex), bestIndex] = ...
        max(aucMatrix(imageIndex,:));

    bestScalePerImage(imageIndex) = scales(bestIndex);

    fprintf('\nBest scale: %d\n', ...
        bestScalePerImage(imageIndex));

    fprintf('Best AUC: %.5f\n', ...
        bestAUCPerImage(imageIndex));

    clear I I_double GT_raw FOV_raw;
    clear FOV GT nonVessel;
    clear positiveIndices negativeIndices;
    clear positiveOrder negativeOrder;
    clear sampledPositiveIndices sampledNegativeIndices;
    clear greenChannel enhancedImage invertedInput;

end

%% 7. ALL IMAGE AUC TABLE

imageNames = strings(numberOfImages * numberOfScales, 1);

scaleValues = zeros(numberOfImages * numberOfScales, 1);

aucValues = zeros(numberOfImages * numberOfScales, 1);

row = 1;

for i = 1:numberOfImages

    for k = 1:numberOfScales

        imageNames(row) = sprintf('%02d_h', imageNumbers(i));

        scaleValues(row) = scales(k);

        aucValues(row) = aucMatrix(i,k);

        row = row + 1;

    end

end

allImagesTable = table( ...
    imageNames, scaleValues, aucValues, ...
    'VariableNames', {'ImageName', 'Scale', 'AUC'});

%% 8. MEAN AUC BY SCALE

MeanAUC = mean(aucMatrix, 1)';

MedianAUC = median(aucMatrix, 1)';

StdAUC = std(aucMatrix, 0, 1)';

MinAUC = min(aucMatrix, [], 1)';

MaxAUC = max(aucMatrix, [], 1)';

RangeAUC = MaxAUC - MinAUC;

BestScaleCount = zeros(numberOfScales, 1);

for k = 1:numberOfScales

    BestScaleCount(k) = ...
        nnz(bestScalePerImage == scales(k));

end

BestScalePercentage = ...
    100 * BestScaleCount / numberOfImages;

meanAUCTable = table( ...
    scales', MeanAUC, MedianAUC, StdAUC, ...
    MinAUC, MaxAUC, RangeAUC, ...
    BestScaleCount, BestScalePercentage, ...
    'VariableNames', { ...
    'Scale', ...
    'MeanAUC', ...
    'MedianAUC', ...
    'StdAUC', ...
    'MinAUC', ...
    'MaxAUC', ...
    'RangeAUC', ...
    'BestScaleCount', ...
    'BestScalePercentage'});

%% 9. BEST SCALE PER IMAGE

bestScaleTable = table( ...
    imageNumbers', ...
    bestScalePerImage, ...
    bestAUCPerImage, ...
    positivePixelCounts, ...
    negativePixelCounts, ...
    sampledPositiveCounts, ...
    sampledNegativeCounts, ...
    'VariableNames', { ...
    'ImageNumber', ...
    'BestScale', ...
    'BestAUC', ...
    'AvailablePositivePixels', ...
    'AvailableNegativePixels', ...
    'SampledPositivePixels', ...
    'SampledNegativePixels'});

%% 10. SCALE 30 VS BEST EXTENDED SCALE

scale30AUC = aucMatrix(:, scale30Index);

bestExtendedAUC = zeros(numberOfImages, 1);

bestExtendedScale = zeros(numberOfImages, 1);

for i = 1:numberOfImages

    extendedValues = aucMatrix(i, extendedIndices);

    [bestExtendedAUC(i), extendedIndex] = ...
        max(extendedValues);

    bestExtendedScale(i) = ...
        scales(extendedIndices(extendedIndex));

end

AUC_Difference = scale30AUC - bestExtendedAUC;

scale30Wins = nnz(AUC_Difference > 0);

extendedWins = nnz(AUC_Difference < 0);

ties = nnz(AUC_Difference == 0);

comparisonTable = table( ...
    imageNumbers', ...
    scale30AUC, ...
    bestExtendedScale, ...
    bestExtendedAUC, ...
    AUC_Difference, ...
    'VariableNames', { ...
    'ImageNumber', ...
    'Scale30_AUC', ...
    'BestExtendedScale', ...
    'BestExtendedAUC', ...
    'Scale30MinusExtendedAUC'});

%% 11. STATISTICAL COMPARISON

comparisonGroups = {scale30AUC, bestExtendedAUC};

groupNames = ["Scale30"; "BestExtendedScale"];

GroupMean = zeros(2,1);
GroupMedian = zeros(2,1);
GroupStd = zeros(2,1);
GroupMin = zeros(2,1);
GroupMax = zeros(2,1);
GroupRange = zeros(2,1);

for k = 1:2

    values = comparisonGroups{k};

    GroupMean(k) = mean(values);

    GroupMedian(k) = median(values);

    GroupStd(k) = std(values);

    GroupMin(k) = min(values);

    GroupMax(k) = max(values);

    GroupRange(k) = max(values) - min(values);

end

statisticalComparisonTable = table( ...
    groupNames, ...
    GroupMean, ...
    GroupMedian, ...
    GroupStd, ...
    GroupMin, ...
    GroupMax, ...
    GroupRange, ...
    'VariableNames', { ...
    'ComparisonGroup', ...
    'MeanAUC', ...
    'MedianAUC', ...
    'StdAUC', ...
    'MinAUC', ...
    'MaxAUC', ...
    'RangeAUC'});

%% 12. DISPLAY RESULTS

fprintf('\n===== MEAN AUC BY SCALE =====\n');
disp(meanAUCTable);

fprintf('\n===== BEST SCALE PER IMAGE =====\n');
disp(bestScaleTable);

fprintf('\n===== SCALE 30 VS EXTENDED =====\n');
disp(comparisonTable);

fprintf('\n===== STATISTICAL COMPARISON =====\n');
disp(statisticalComparisonTable);

fprintf('\nScale 30 better: %d images\n', scale30Wins);

fprintf('Extended scale better: %d images\n', extendedWins);

fprintf('Ties: %d images\n', ties);

%% 13. FIGURE 1: MEAN AUC ACROSS ALL SCALES

figure('Name', 'STEP 65 - Mean AUC', ...
    'NumberTitle', 'off', 'Color', 'white');

errorbar(scales, MeanAUC, StdAUC, '-o', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 5);

hold on;

xline(30, '--', 'Previous maximum scale');

yline(0.50, ':', 'Chance Level');

hold off;

xlabel('FiberMetric Scale');

ylabel('Mean ROC-AUC');

title('Extended Independent Scale Validation');

xticks(scales);

ylim([0 1]);

grid on;

%% 14. FIGURE 2: BEST SCALE FREQUENCY

figure('Name', 'STEP 65 - Best Scale Frequency', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(scales, BestScaleCount);

xlabel('FiberMetric Scale');

ylabel('Number of Images');

title('Best Scale Across 14 Held-Out Images');

xticks(scales);

grid on;

%% 15. FIGURE 3: SCALE 30 VS BEST EXTENDED

figure('Name', 'STEP 65 - Scale Comparison', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(imageNumbers, scale30AUC, '-o', ...
    'LineWidth', 1.5);

hold on;

plot(imageNumbers, bestExtendedAUC, '-s', ...
    'LineWidth', 1.5);

hold off;

xlabel('Image Number');

ylabel('ROC-AUC');

title('Scale 30 vs Best Extended Scale');

legend('Scale 30', 'Best Extended Scale');

xticks(imageNumbers);

ylim([0 1]);

grid on;

%% 16. SAVE CSV FILES

writetable(allImagesTable, fullfile(outputFolder, ...
    'STEP65_All_Images_Extended_AUC.csv'));

writetable(meanAUCTable, fullfile(outputFolder, ...
    'STEP65_Mean_AUC_By_Scale.csv'));

writetable(bestScaleTable, fullfile(outputFolder, ...
    'STEP65_Best_Scale_Per_Image.csv'));

writetable(comparisonTable, fullfile(outputFolder, ...
    'STEP65_Scale30_vs_Extended_Per_Image.csv'));

writetable(statisticalComparisonTable, fullfile(outputFolder, ...
    'STEP65_Statistical_Comparison.csv'));

%% 17. SAVE MAT FILE

save(fullfile(outputFolder, ...
    'STEP65_Extended_Independent_Results.mat'), ...
    'allImagesTable', ...
    'meanAUCTable', ...
    'bestScaleTable', ...
    'comparisonTable', ...
    'statisticalComparisonTable', ...
    'aucMatrix', ...
    'scales', ...
    'imageNumbers', ...
    'maxSamplesPerClass', ...
    'randomSeed', ...
    'scale30Wins', ...
    'extendedWins', ...
    'ties');

fprintf('\n===== STEP 65 COMPLETED =====\n');

fprintf('Output folder:\n%s\n', outputFolder);

%% LOCAL FUNCTION: RANK-BASED ROC-AUC

function auc = calculateAUC(positiveScores, negativeScores)

    positiveScores = positiveScores(:);
    negativeScores = negativeScores(:);

    allScores = [positiveScores; negativeScores];

    labels = [ ...
        true(numel(positiveScores),1); ...
        false(numel(negativeScores),1)];

    [sortedScores, sortOrder] = sort(allScores);

    sortedLabels = labels(sortOrder);

    [~, ~, groupIndex] = unique(sortedScores);

    groupCounts = accumarray(groupIndex, 1);

    firstRank = cumsum(groupCounts) - groupCounts + 1;

    averageRanks = firstRank + (groupCounts - 1) / 2;

    ranks = averageRanks(groupIndex);

    nPositive = numel(positiveScores);
    nNegative = numel(negativeScores);

    positiveRankSum = sum(ranks(sortedLabels));

    auc = (positiveRankSum - ...
        nPositive * (nPositive + 1) / 2) / ...
        (nPositive * nNegative);

end
