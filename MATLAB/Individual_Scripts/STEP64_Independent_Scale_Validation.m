
clc;
clear;
close all;

%% STEP 64: INDEPENDENT GROUND-TRUTH SCALE VALIDATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
fovFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP64_Independent_Scale_Validation');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 64: INDEPENDENT SCALE VALIDATION =====\n');

%% 1. FIXED EXPERIMENT PARAMETERS

imageNumbers = 2:15;

scales = 4:2:30;

numberOfImages = numel(imageNumbers);
numberOfScales = numel(scales);

maxSamplesPerClass = 100000;

% Fixed seed for reproducible sampling
randomSeed = 20261201;

%% 2. INITIALIZE RESULT STORAGE

aucMatrix = zeros(numberOfImages, numberOfScales);

positivePixelCounts = zeros(numberOfImages, 1);
negativePixelCounts = zeros(numberOfImages, 1);

sampledPositiveCounts = zeros(numberOfImages, 1);
sampledNegativeCounts = zeros(numberOfImages, 1);

bestScalePerImage = zeros(numberOfImages, 1);
bestAUCPerImage = zeros(numberOfImages, 1);

bestExtendedScale = zeros(numberOfImages, 1);
bestExtendedAUC = zeros(numberOfImages, 1);

scale20Index = find(scales == 20);

extendedIndices = find(scales > 20);

%% 3. PROCESS ALL 14 HELD-OUT IMAGES

for imageIndex = 1:numberOfImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n========================================\n');
    fprintf('Processing image: %s\n', baseName);
    fprintf('========================================\n');

    %% LOAD IMAGE AND MASKS

    imageFile = fullfile(imageFolder, ...
        [baseName '.jpg']);

    gtFile = fullfile(gtFolder, ...
        [baseName '.tif']);

    fovFile = fullfile(fovFolder, ...
        [baseName '_mask.tif']);

    if ~isfile(imageFile) || ...
       ~isfile(gtFile) || ...
       ~isfile(fovFile)

        error('Missing input file for %s.', baseName);

    end

    I = imread(imageFile);

    GT_raw = imread(gtFile);
    FOV_raw = imread(fovFile);

    %% PREPARE GROUND TRUTH AND FOV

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

    FOV = FOV_raw > 0;

    % Ground-truth vessel pixels inside FOV
    GT = (GT_raw > 0) & FOV;

    % Non-vessel pixels inside FOV
    nonVessel = (~GT) & FOV;

    %% COUNT AVAILABLE PIXELS

    positiveIndices = find(GT);
    negativeIndices = find(nonVessel);

    nPositive = numel(positiveIndices);
    nNegative = numel(negativeIndices);

    positivePixelCounts(imageIndex) = nPositive;
    negativePixelCounts(imageIndex) = nNegative;

    fprintf('Ground-truth vessel pixels: %d\n', nPositive);
    fprintf('Non-vessel pixels inside FOV: %d\n', nNegative);

    if nPositive == 0 || nNegative == 0
        error('Positive or negative class is empty for %s.', ...
            baseName);
    end

    %% 4. REPRODUCIBLE BALANCED SAMPLING

    sampleCount = min([ ...
        maxSamplesPerClass, ...
        nPositive, ...
        nNegative]);

    % Same sample count for both classes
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

    %% 5. ORIGINAL PREPROCESSING PIPELINE

    I_double = im2double(I);

    greenChannel = I_double(:,:,2);

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    invertedInput = imcomplement(enhancedImage);

    %% 6. INDIVIDUAL SCALE ANALYSIS

    for scaleIndex = 1:numberOfScales

        currentScale = scales(scaleIndex);

        fprintf('Processing scale: %d\n', currentScale);

        % Calculate raw FiberMetric response
        responseMap = fibermetric( ...
            invertedInput, currentScale);

        responseMap = double(responseMap);

        % Sample responses at fixed GT positive locations
        positiveScores = responseMap( ...
            sampledPositiveIndices);

        % Sample responses at fixed GT negative locations
        negativeScores = responseMap( ...
            sampledNegativeIndices);

        % Calculate ROC-AUC
        aucMatrix(imageIndex, scaleIndex) = ...
            calculateAUC(positiveScores, negativeScores);

        clear responseMap positiveScores negativeScores;

    end

    %% 7. BEST SCALE FOR CURRENT IMAGE

    [bestAUCPerImage(imageIndex), bestIndex] = ...
        max(aucMatrix(imageIndex,:));

    bestScalePerImage(imageIndex) = scales(bestIndex);

    %% 8. BEST EXTENDED SCALE FOR CURRENT IMAGE

    extendedAUCValues = ...
        aucMatrix(imageIndex, extendedIndices);

    [bestExtendedAUC(imageIndex), extendedBestIndex] = ...
        max(extendedAUCValues);

    bestExtendedScale(imageIndex) = ...
        scales(extendedIndices(extendedBestIndex));

    fprintf('\nBest overall scale: %d\n', ...
        bestScalePerImage(imageIndex));

    fprintf('Best overall AUC: %.5f\n', ...
        bestAUCPerImage(imageIndex));

    fprintf('Best extended scale: %d\n', ...
        bestExtendedScale(imageIndex));

    fprintf('Best extended AUC: %.5f\n', ...
        bestExtendedAUC(imageIndex));

    clear I I_double GT_raw FOV_raw;
    clear FOV GT nonVessel;
    clear positiveIndices negativeIndices;
    clear positiveOrder negativeOrder;
    clear sampledPositiveIndices sampledNegativeIndices;
    clear greenChannel enhancedImage invertedInput;

end

%% 9. CREATE ALL IMAGES AUC TABLE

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

%% 10. MEAN AUC BY SCALE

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
    (BestScaleCount / numberOfImages) * 100;

meanAUCTable = table( ...
    scales', ...
    MeanAUC, ...
    MedianAUC, ...
    StdAUC, ...
    MinAUC, ...
    MaxAUC, ...
    RangeAUC, ...
    BestScaleCount, ...
    BestScalePercentage, ...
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

%% 11. BEST SCALE PER IMAGE

bestScaleTable = table( ...
    imageNumbers', ...
    bestScalePerImage, ...
    bestAUCPerImage, ...
    bestExtendedScale, ...
    bestExtendedAUC, ...
    positivePixelCounts, ...
    negativePixelCounts, ...
    sampledPositiveCounts, ...
    sampledNegativeCounts, ...
    'VariableNames', { ...
    'ImageNumber', ...
    'BestOverallScale', ...
    'BestOverallAUC', ...
    'BestExtendedScale', ...
    'BestExtendedAUC', ...
    'AvailablePositivePixels', ...
    'AvailableNegativePixels', ...
    'SampledPositivePixels', ...
    'SampledNegativePixels'});

%% 12. SCALE CONSISTENCY

consistencyTable = table( ...
    scales', ...
    BestScaleCount, ...
    BestScalePercentage, ...
    'VariableNames', { ...
    'Scale', ...
    'NumberOfImagesBest', ...
    'PercentageOfImages'});

%% 13. SCALE 20 VS BEST EXTENDED SCALE

scale20AUC = aucMatrix(:, scale20Index);

AUC_Difference = scale20AUC - bestExtendedAUC;

comparisonTable = table( ...
    imageNumbers', ...
    scale20AUC, ...
    bestExtendedScale, ...
    bestExtendedAUC, ...
    AUC_Difference, ...
    'VariableNames', { ...
    'ImageNumber', ...
    'Scale20_AUC', ...
    'BestExtendedScale', ...
    'BestExtendedAUC', ...
    'Scale20MinusExtendedAUC'});

%% 14. STATISTICAL SUMMARY

comparisonGroups = { ...
    scale20AUC, ...
    bestExtendedAUC};

groupNames = ["Scale20"; "BestExtendedScale"];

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

scale20Wins = nnz(AUC_Difference > 0);
extendedWins = nnz(AUC_Difference < 0);
ties = nnz(AUC_Difference == 0);

fprintf('\n===== INDEPENDENT SCALE 20 VS EXTENDED =====\n');

fprintf('Scale 20 better: %d images\n', scale20Wins);
fprintf('Extended scale better: %d images\n', extendedWins);
fprintf('Ties: %d images\n', ties);

%% 15. DISPLAY RESULTS

fprintf('\n===== MEAN AUC BY SCALE =====\n');
disp(meanAUCTable);

fprintf('\n===== BEST SCALE PER IMAGE =====\n');
disp(bestScaleTable);

fprintf('\n===== SCALE CONSISTENCY =====\n');
disp(consistencyTable);

fprintf('\n===== STATISTICAL COMPARISON =====\n');
disp(statisticalComparisonTable);

%% 16. FIGURE 1: MEAN AUC BY SCALE

figure('Name', 'STEP 64 - Independent Mean AUC', ...
    'NumberTitle', 'off', 'Color', 'white');

errorbar(scales, MeanAUC, StdAUC, '-o', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 6);

hold on;

xline(20, '--', 'Scale 20');

yline(0.50, ':', 'Chance Level');

hold off;

xlabel('FiberMetric Scale');
ylabel('Mean ROC-AUC');

title('Independent Ground-Truth AUC Across 14 Images');

xticks(scales);
ylim([0 1]);
grid on;

%% 17. FIGURE 2: BEST SCALE FREQUENCY

figure('Name', 'STEP 64 - Best Scale Frequency', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(scales, BestScaleCount);

xlabel('FiberMetric Scale');
ylabel('Number of Images');

title('Best Individual Scale Across Images');

xticks(scales);
grid on;

%% 18. FIGURE 3: SCALE 20 VS EXTENDED SCALE

figure('Name', 'STEP 64 - Scale Comparison', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(imageNumbers, scale20AUC, '-o', ...
    'LineWidth', 1.5);

hold on;

plot(imageNumbers, bestExtendedAUC, '-s', ...
    'LineWidth', 1.5);

hold off;

xlabel('Image Number');
ylabel('ROC-AUC');

title('Independent Scale 20 vs Best Extended Scale');

legend('Scale 20', 'Best Extended Scale');

xticks(imageNumbers);
ylim([0 1]);
grid on;

%% 19. SAVE CSV FILES

writetable(allImagesTable, fullfile(outputFolder, ...
    'STEP64_All_Images_Independent_AUC.csv'));

writetable(meanAUCTable, fullfile(outputFolder, ...
    'STEP64_Mean_AUC_By_Scale.csv'));

writetable(bestScaleTable, fullfile(outputFolder, ...
    'STEP64_Best_Scale_Per_Image.csv'));

writetable(consistencyTable, fullfile(outputFolder, ...
    'STEP64_Scale_Consistency.csv'));

writetable(statisticalComparisonTable, fullfile(outputFolder, ...
    'STEP64_Statistical_Comparison.csv'));

writetable(comparisonTable, fullfile(outputFolder, ...
    'STEP64_Scale20_vs_Extended_Per_Image.csv'));

%% 20. SAVE MATLAB RESULTS

save(fullfile(outputFolder, ...
    'STEP64_Independent_Scale_Results.mat'), ...
    'allImagesTable', ...
    'meanAUCTable', ...
    'bestScaleTable', ...
    'consistencyTable', ...
    'statisticalComparisonTable', ...
    'comparisonTable', ...
    'aucMatrix', ...
    'scales', ...
    'imageNumbers', ...
    'maxSamplesPerClass', ...
    'randomSeed', ...
    'scale20Wins', ...
    'extendedWins', ...
    'ties');

fprintf('\n===== STEP 64 FILES SAVED =====\n');

fprintf('1. STEP64_All_Images_Independent_AUC.csv\n');
fprintf('2. STEP64_Mean_AUC_By_Scale.csv\n');
fprintf('3. STEP64_Best_Scale_Per_Image.csv\n');
fprintf('4. STEP64_Scale_Consistency.csv\n');
fprintf('5. STEP64_Statistical_Comparison.csv\n');
fprintf('6. STEP64_Scale20_vs_Extended_Per_Image.csv\n');
fprintf('7. STEP64_Independent_Scale_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 64 COMPLETED =====\n');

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

    % Average ranks for tied response values

    [~, ~, groupIndex] = unique(sortedScores);

    groupCounts = accumarray(groupIndex, 1);

    firstRank = cumsum(groupCounts) - groupCounts + 1;

    averageRanks = firstRank + ...
        (groupCounts - 1) / 2;

    ranks = averageRanks(groupIndex);

    nPositive = numel(positiveScores);
    nNegative = numel(negativeScores);

    positiveRankSum = sum(ranks(sortedLabels));

    auc = (positiveRankSum - ...
        nPositive * (nPositive + 1) / 2) / ...
        (nPositive * nNegative);

end
