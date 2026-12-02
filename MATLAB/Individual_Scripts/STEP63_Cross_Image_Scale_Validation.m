
clc;
clear;
close all;

%% STEP 63: CROSS-IMAGE SCALE DISCRIMINATION VALIDATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
fovFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP63_Cross_Image_Scale_Validation');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 63: CROSS-IMAGE SCALE VALIDATION =====\n');

%% 1. FIXED PARAMETERS

imageNumbers = 2:15;

originalScales = 4:2:20;
allScales = 4:2:30;

threshold = 0.80;

numberOfImages = numel(imageNumbers);
numberOfScales = numel(allScales);

% Storage for AUC values
aucMatrix = zeros(numberOfImages, numberOfScales);

% Storage for best scale per image
bestScalePerImage = zeros(numberOfImages, 1);
bestAUCPerImage = zeros(numberOfImages, 1);

% Storage for best extended scale per image
bestExtendedScale = zeros(numberOfImages, 1);
bestExtendedAUC = zeros(numberOfImages, 1);

% Scale 20 index
scale20Index = find(allScales == 20);

% Extended scale indices
extendedIndices = find(allScales > 20);

%% 2. PROCESS ALL 14 HELD-OUT IMAGES

for imageIndex = 1:numberOfImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n========================================\n');
    fprintf('Processing image: %s\n', baseName);
    fprintf('========================================\n');

    %% LOAD IMAGE

    imageFile = fullfile(imageFolder, ...
        [baseName '.jpg']);

    gtFile = fullfile(gtFolder, ...
        [baseName '.tif']);

    fovFile = fullfile(fovFolder, ...
        [baseName '_mask.tif']);

    if ~isfile(imageFile) || ~isfile(gtFile) || ~isfile(fovFile)
        error('Missing image, GT or FOV file for %s.', baseName);
    end

    I = imread(imageFile);

    GT_raw = imread(gtFile);
    FOV_raw = imread(fovFile);

    %% PREPARE MASKS

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    if ~isequal(size(GT_raw), size(I,1:2)) || ...
       ~isequal(size(FOV_raw), size(I,1:2))
        error('Image and mask dimensions do not match for %s.', ...
            baseName);
    end

    FOV = FOV_raw > 0;

    GT = (GT_raw > 0) & FOV;

    %% ORIGINAL PREPROCESSING PIPELINE

    I_double = im2double(I);

    greenChannel = I_double(:,:,2);

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    invertedInput = imcomplement(enhancedImage);

    %% ORIGINAL SEGMENTATION

    originalResponse = mat2gray( ...
        fibermetric(invertedInput, originalScales));

    segmentation = ...
        (originalResponse >= threshold) & FOV;

    TP = segmentation & GT;
    FN = ~segmentation & GT;

    fprintf('TP pixels: %d\n', nnz(TP));
    fprintf('FN pixels: %d\n', nnz(FN));

    %% GROUND TRUTH SKELETON

    GT_skeleton = bwskel(GT);

    skeletonIndices = find(GT_skeleton);

    skeletonTP = TP(skeletonIndices);
    skeletonFN = FN(skeletonIndices);

    tpIndices = find(skeletonTP);
    fnIndices = find(skeletonFN);

    nTP = numel(tpIndices);
    nFN = numel(fnIndices);

    fprintf('TP skeleton pixels: %d\n', nTP);
    fprintf('FN skeleton pixels: %d\n', nFN);

    if nTP == 0 || nFN == 0
        error('TP or FN skeleton group is empty for %s.', baseName);
    end

    %% CALCULATE AUC FOR EACH INDIVIDUAL SCALE

    for scaleIndex = 1:numberOfScales

        currentScale = allScales(scaleIndex);

        fprintf('  Scale %d...\n', currentScale);

        responseMap = fibermetric( ...
            invertedInput, currentScale);

        responseMap = double(responseMap);

        skeletonResponses = responseMap(skeletonIndices);

        tpScores = skeletonResponses(tpIndices);
        fnScores = skeletonResponses(fnIndices);

        % Rank-based AUC with tie handling
        aucValue = calculateAUC(tpScores, fnScores);

        aucMatrix(imageIndex, scaleIndex) = aucValue;

        clear responseMap skeletonResponses tpScores fnScores;

    end

    %% BEST SCALE FOR THIS IMAGE

    [bestAUCPerImage(imageIndex), bestIndex] = ...
        max(aucMatrix(imageIndex,:));

    bestScalePerImage(imageIndex) = allScales(bestIndex);

    %% BEST EXTENDED SCALE FOR THIS IMAGE

    extendedAUCValues = aucMatrix(imageIndex, extendedIndices);

    [bestExtendedAUC(imageIndex), extendedBestIndex] = ...
        max(extendedAUCValues);

    bestExtendedScale(imageIndex) = ...
        allScales(extendedIndices(extendedBestIndex));

    fprintf('\nBest scale: %d\n', ...
        bestScalePerImage(imageIndex));

    fprintf('Best AUC: %.5f\n', ...
        bestAUCPerImage(imageIndex));

    fprintf('Best extended scale: %d\n', ...
        bestExtendedScale(imageIndex));

    fprintf('Best extended AUC: %.5f\n', ...
        bestExtendedAUC(imageIndex));

    clear I I_double greenChannel enhancedImage invertedInput;
    clear GT FOV GT_raw FOV_raw originalResponse segmentation;
    clear TP FN GT_skeleton skeletonIndices skeletonTP skeletonFN;
    clear tpIndices fnIndices;

end

%% 3. CREATE ALL IMAGES SCALE AUC TABLE

imageNames = strings(numberOfImages * numberOfScales, 1);
scaleValues = zeros(numberOfImages * numberOfScales, 1);
aucValues = zeros(numberOfImages * numberOfScales, 1);

row = 1;

for i = 1:numberOfImages

    for k = 1:numberOfScales

        imageNames(row) = sprintf('%02d_h', imageNumbers(i));

        scaleValues(row) = allScales(k);

        aucValues(row) = aucMatrix(i,k);

        row = row + 1;

    end

end

allImagesTable = table( ...
    imageNames, scaleValues, aucValues, ...
    'VariableNames', {'ImageName', 'Scale', 'AUC'});

%% 4. MEAN AUC AND STATISTICS BY SCALE

MeanAUC = mean(aucMatrix, 1)';
MedianAUC = median(aucMatrix, 1)';
StdAUC = std(aucMatrix, 0, 1)';
MinAUC = min(aucMatrix, [], 1)';
MaxAUC = max(aucMatrix, [], 1)';

RangeAUC = MaxAUC - MinAUC;

BestScaleCount = zeros(numberOfScales, 1);

for k = 1:numberOfScales

    BestScaleCount(k) = ...
        nnz(bestScalePerImage == allScales(k));

end

BestScalePercentage = ...
    (BestScaleCount / numberOfImages) * 100;

meanAUCTable = table( ...
    allScales', ...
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

%% 5. BEST SCALE PER IMAGE

bestScaleTable = table( ...
    imageNumbers', ...
    bestScalePerImage, ...
    bestAUCPerImage, ...
    bestExtendedScale, ...
    bestExtendedAUC, ...
    'VariableNames', { ...
    'ImageNumber', ...
    'BestOverallScale', ...
    'BestOverallAUC', ...
    'BestExtendedScale', ...
    'BestExtendedAUC'});

%% 6. SCALE CONSISTENCY ANALYSIS

consistencyTable = table( ...
    allScales', ...
    BestScaleCount, ...
    BestScalePercentage, ...
    'VariableNames', { ...
    'Scale', ...
    'NumberOfImagesBest', ...
    'PercentageOfImages'});

%% 7. SCALE 20 VS BEST EXTENDED SCALE

scale20AUC = aucMatrix(:, scale20Index);

AUC_Difference = scale20AUC - bestExtendedAUC;

comparisonPerImageTable = table( ...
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

%% 8. STATISTICAL COMPARISON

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

fprintf('\n===== SCALE 20 VS BEST EXTENDED SCALE =====\n');

fprintf('Scale 20 better: %d images\n', scale20Wins);
fprintf('Extended scale better: %d images\n', extendedWins);
fprintf('Ties: %d images\n', ties);

%% 9. DISPLAY RESULTS

fprintf('\n===== MEAN AUC BY SCALE =====\n');
disp(meanAUCTable);

fprintf('\n===== BEST SCALE PER IMAGE =====\n');
disp(bestScaleTable);

fprintf('\n===== SCALE CONSISTENCY =====\n');
disp(consistencyTable);

fprintf('\n===== STATISTICAL COMPARISON =====\n');
disp(statisticalComparisonTable);

%% 10. FIGURE 1: MEAN AUC BY SCALE

figure('Name', 'STEP 63 - Mean AUC by Scale', ...
    'NumberTitle', 'off', 'Color', 'white');

errorbar(allScales, MeanAUC, StdAUC, '-o', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 6);

hold on;

xline(20, '--', 'Scale 20');

yline(0.50, ':', 'Chance Level');

hold off;

xlabel('FiberMetric Scale');
ylabel('Mean ROC-AUC');

title('Mean AUC Across 14 Held-Out Images');

xticks(allScales);
ylim([0 1]);
grid on;

%% 11. FIGURE 2: BEST SCALE FREQUENCY

figure('Name', 'STEP 63 - Best Scale Frequency', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(allScales, BestScaleCount);

xlabel('FiberMetric Scale');
ylabel('Number of Images');

title('Frequency of Each Scale as Best Scale');

xticks(allScales);
grid on;

%% 12. FIGURE 3: SCALE 20 VS BEST EXTENDED SCALE

figure('Name', 'STEP 63 - Paired AUC Comparison', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(imageNumbers, scale20AUC, '-o', ...
    'LineWidth', 1.5);

hold on;

plot(imageNumbers, bestExtendedAUC, '-s', ...
    'LineWidth', 1.5);

hold off;

xlabel('Image Number');
ylabel('ROC-AUC');

title('Scale 20 vs Best Extended Scale Per Image');

legend('Scale 20', 'Best Extended Scale');
xticks(imageNumbers);
ylim([0 1]);
grid on;

%% 13. SAVE CSV FILES

writetable(allImagesTable, fullfile(outputFolder, ...
    'STEP63_All_Images_Scale_AUC.csv'));

writetable(meanAUCTable, fullfile(outputFolder, ...
    'STEP63_Mean_AUC_By_Scale.csv'));

writetable(bestScaleTable, fullfile(outputFolder, ...
    'STEP63_Best_Scale_Per_Image.csv'));

writetable(consistencyTable, fullfile(outputFolder, ...
    'STEP63_Scale_Consistency.csv'));

writetable(statisticalComparisonTable, fullfile(outputFolder, ...
    'STEP63_Statistical_Comparison.csv'));

writetable(comparisonPerImageTable, fullfile(outputFolder, ...
    'STEP63_Scale20_vs_Extended_Per_Image.csv'));

%% 14. SAVE MATLAB RESULTS

save(fullfile(outputFolder, ...
    'STEP63_Cross_Image_Results.mat'), ...
    'allImagesTable', ...
    'meanAUCTable', ...
    'bestScaleTable', ...
    'consistencyTable', ...
    'statisticalComparisonTable', ...
    'comparisonPerImageTable', ...
    'aucMatrix', ...
    'allScales', ...
    'originalScales', ...
    'imageNumbers', ...
    'threshold', ...
    'scale20Wins', ...
    'extendedWins', ...
    'ties');

fprintf('\n===== STEP 63 FILES SAVED =====\n');

fprintf('1. STEP63_All_Images_Scale_AUC.csv\n');
fprintf('2. STEP63_Mean_AUC_By_Scale.csv\n');
fprintf('3. STEP63_Best_Scale_Per_Image.csv\n');
fprintf('4. STEP63_Scale_Consistency.csv\n');
fprintf('5. STEP63_Statistical_Comparison.csv\n');
fprintf('6. STEP63_Scale20_vs_Extended_Per_Image.csv\n');
fprintf('7. STEP63_Cross_Image_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 63 COMPLETED =====\n');

%% LOCAL FUNCTION: RANK-BASED AUC

function auc = calculateAUC(tpScores, fnScores)

    tpScores = tpScores(:);
    fnScores = fnScores(:);

    allScores = [tpScores; fnScores];

    labels = [ ...
        true(numel(tpScores),1); ...
        false(numel(fnScores),1)];

    [sortedScores, sortOrder] = sort(allScores);

    sortedLabels = labels(sortOrder);

    % Average ranks for tied scores

    [~, ~, groupIndex] = unique(sortedScores);

    groupCounts = accumarray(groupIndex, 1);

    firstRank = cumsum(groupCounts) - groupCounts + 1;

    averageRanks = firstRank + ...
        (groupCounts - 1) / 2;

    ranks = averageRanks(groupIndex);

    nPositive = numel(tpScores);
    nNegative = numel(fnScores);

    positiveRankSum = sum(ranks(sortedLabels));

    auc = (positiveRankSum - ...
        nPositive * (nPositive + 1) / 2) / ...
        (nPositive * nNegative);

end
