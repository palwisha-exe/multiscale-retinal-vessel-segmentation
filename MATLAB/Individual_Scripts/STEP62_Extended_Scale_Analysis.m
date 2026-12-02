
clc;
clear;
close all;

%% STEP 62: EXTENDED SCALE AND DISCRIMINATION ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP62_Extended_Scale_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 62: EXTENDED SCALE ANALYSIS =====\n');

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

GT = (GT_raw > 0) & (FOV_raw > 0);
FOV = FOV_raw > 0;

%% 2. RECREATE ORIGINAL PIPELINE

I_double = im2double(I);

greenChannel = I_double(:,:,2);

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

invertedInput = imcomplement(enhancedImage);

%% 3. ORIGINAL SEGMENTATION - UNCHANGED

originalScales = 4:2:20;
threshold = 0.80;

originalResponse = mat2gray( ...
    fibermetric(invertedInput, originalScales));

segmentation = (originalResponse >= threshold) & FOV;

TP = segmentation & GT;
FN = ~segmentation & GT;

fprintf('\nOriginal segmentation parameters:\n');
fprintf('Scales: 4:2:20\n');
fprintf('Threshold: %.2f\n', threshold);

fprintf('TP pixels: %d\n', nnz(TP));
fprintf('FN pixels: %d\n', nnz(FN));

%% 4. CREATE GROUND TRUTH SKELETON

GT_skeleton = bwskel(GT);

skeletonIndices = find(GT_skeleton);

skeletonTP = TP(skeletonIndices);
skeletonFN = FN(skeletonIndices);

tpIndices = find(skeletonTP);
fnIndices = find(skeletonFN);

nTP = numel(tpIndices);
nFN = numel(fnIndices);

fprintf('\nTP skeleton pixels: %d\n', nTP);
fprintf('FN skeleton pixels: %d\n', nFN);

if nTP == 0 || nFN == 0
    error('TP or FN skeleton group is empty.');
end

%% 5. DEFINE EXTENDED SCALE RANGE

% Original scales: 4 to 20
% Additional scales: 22 to 30

scales = 4:2:30;

numberOfScales = numel(scales);
numberOfSkeletonPixels = numel(skeletonIndices);

fprintf('\nScales to investigate:\n');
disp(scales);

%% 6. CALCULATE INDIVIDUAL SCALE RESPONSES

responseMatrix = zeros( ...
    numberOfSkeletonPixels, numberOfScales);

fprintf('\nCalculating FiberMetric responses...\n');

for k = 1:numberOfScales

    currentScale = scales(k);

    fprintf('Processing scale: %d\n', currentScale);

    responseMap = fibermetric( ...
        invertedInput, currentScale);

    responseMap = double(responseMap);

    % Keep original raw response.
    % No separate normalization is needed for AUC.

    responseMatrix(:,k) = ...
        responseMap(skeletonIndices);

    clear responseMap;

end

fprintf('\nAll scale responses calculated.\n');

%% 7. CALCULATE SCALE-WISE AUC AND STATISTICS

TP_MeanResponse = zeros(numberOfScales,1);
FN_MeanResponse = zeros(numberOfScales,1);

TP_MedianResponse = zeros(numberOfScales,1);
FN_MedianResponse = zeros(numberOfScales,1);

AUC = zeros(numberOfScales,1);

MeanResponseDifference = zeros(numberOfScales,1);

for k = 1:numberOfScales

    currentResponses = responseMatrix(:,k);

    tpScores = currentResponses(tpIndices);
    fnScores = currentResponses(fnIndices);

    TP_MeanResponse(k) = mean(tpScores);
    FN_MeanResponse(k) = mean(fnScores);

    TP_MedianResponse(k) = median(tpScores);
    FN_MedianResponse(k) = median(fnScores);

    MeanResponseDifference(k) = ...
        TP_MeanResponse(k) - FN_MeanResponse(k);

    %% AUC USING RANK-SUM METHOD

    % TP = positive class
    % FN = negative class

    allScores = [tpScores; fnScores];

    labels = [ ...
        true(numel(tpScores),1); ...
        false(numel(fnScores),1)];

    [sortedScores, sortOrder] = sort(allScores);

    sortedLabels = labels(sortOrder);

    % Calculate average ranks for tied values.

    [~, ~, groupIndex] = unique(sortedScores);

    groupCounts = accumarray(groupIndex, 1);

    firstRank = cumsum(groupCounts) - groupCounts + 1;

    averageRanks = firstRank + ...
        (groupCounts - 1) / 2;

    ranks = averageRanks(groupIndex);

    positiveRankSum = sum(ranks(sortedLabels));

    nPositive = nnz(labels);
    nNegative = numel(labels) - nPositive;

    AUC(k) = (positiveRankSum - ...
        nPositive * (nPositive + 1) / 2) / ...
        (nPositive * nNegative);

end

%% 8. CREATE SCALE ANALYSIS TABLE

scaleTable = table( ...
    scales', ...
    TP_MeanResponse, ...
    FN_MeanResponse, ...
    TP_MedianResponse, ...
    FN_MedianResponse, ...
    MeanResponseDifference, ...
    AUC, ...
    'VariableNames', { ...
    'Scale', ...
    'TP_MeanResponse', ...
    'FN_MeanResponse', ...
    'TP_MedianResponse', ...
    'FN_MedianResponse', ...
    'MeanResponseDifference', ...
    'AUC'});

fprintf('\n===== EXTENDED SCALE STATISTICS =====\n');

disp(scaleTable);

%% 9. IDENTIFY BEST AUC SCALE

[bestAUC, bestIndex] = max(AUC);

bestScale = scales(bestIndex);

fprintf('\n===== BEST AUC RESULT =====\n');

fprintf('Best scale: %d\n', bestScale);
fprintf('Best AUC: %.5f\n', bestAUC);

%% 10. COMPARE ORIGINAL AND EXTENDED SCALES

originalScaleMask = scales <= 20;
extendedScaleMask = scales > 20;

originalAUC = AUC(originalScaleMask);
extendedAUC = AUC(extendedScaleMask);

meanOriginalAUC = mean(originalAUC);
meanExtendedAUC = mean(extendedAUC);

fprintf('\n===== ORIGINAL VS EXTENDED SCALE COMPARISON =====\n');

fprintf('Mean original-scale AUC: %.5f\n', ...
    meanOriginalAUC);

fprintf('Mean extended-scale AUC: %.5f\n', ...
    meanExtendedAUC);

fprintf('Best original-scale AUC: %.5f\n', ...
    max(originalAUC));

fprintf('Best extended-scale AUC: %.5f\n', ...
    max(extendedAUC));

%% 11. FIGURE 1: AUC BY SCALE

figure('Name', 'STEP 62 - AUC by Scale', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(scales, AUC, '-o', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 7);

hold on;

yline(0.50, '--', 'Chance Level');

xline(20, ':', 'Original Scale Limit');

hold off;

xlabel('FiberMetric Scale');
ylabel('ROC-AUC');

title('Scale-wise TP vs FN Discrimination');

xticks(scales);
ylim([0 1]);
grid on;

%% 12. FIGURE 2: TP AND FN RESPONSE MEANS

figure('Name', 'STEP 62 - Response Comparison', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(scales, TP_MeanResponse, ...
    '-o', 'LineWidth', 1.5);

hold on;

plot(scales, FN_MeanResponse, ...
    '-s', 'LineWidth', 1.5);

xline(20, ':', 'Original Scale Limit');

hold off;

xlabel('FiberMetric Scale');
ylabel('Mean Raw FiberMetric Response');

title('TP vs FN Response Across Scales');

legend('TP', 'FN');
xticks(scales);
grid on;

%% 13. FIGURE 3: RESPONSE DISTRIBUTION AT SCALE 20 AND 30

figure('Name', 'STEP 62 - Selected Scale Distributions', ...
    'NumberTitle', 'off', 'Color', 'white');

selectedScales = [20 30];

for k = 1:numel(selectedScales)

    scaleIndex = find(scales == selectedScales(k));

    tpScores = responseMatrix(tpIndices, scaleIndex);
    fnScores = responseMatrix(fnIndices, scaleIndex);

    subplot(1,2,k);

    histogram(tpScores, 50, ...
        'Normalization', 'probability', ...
        'DisplayStyle', 'stairs', ...
        'LineWidth', 1.5);

    hold on;

    histogram(fnScores, 50, ...
        'Normalization', 'probability', ...
        'DisplayStyle', 'stairs', ...
        'LineWidth', 1.5);

    hold off;

    title(sprintf('Scale %d | AUC %.3f', ...
        selectedScales(k), AUC(scaleIndex)));

    xlabel('Raw FiberMetric Response');
    ylabel('Probability');

    legend('TP', 'FN');
    grid on;

end

sgtitle('Response Distributions at Scale 20 and 30');

%% 14. SAVE RESULTS

writetable(scaleTable, fullfile(outputFolder, ...
    'STEP62_Extended_Scale_Statistics.csv'));

comparisonTable = table( ...
    meanOriginalAUC, ...
    meanExtendedAUC, ...
    max(originalAUC), ...
    max(extendedAUC), ...
    bestScale, ...
    bestAUC, ...
    'VariableNames', { ...
    'MeanOriginalAUC', ...
    'MeanExtendedAUC', ...
    'BestOriginalAUC', ...
    'BestExtendedAUC', ...
    'OverallBestScale', ...
    'OverallBestAUC'});

writetable(comparisonTable, fullfile(outputFolder, ...
    'STEP62_Original_Extended_Comparison.csv'));

save(fullfile(outputFolder, ...
    'STEP62_Extended_Scale_Results.mat'), ...
    'scaleTable', ...
    'comparisonTable', ...
    'responseMatrix', ...
    'scales', ...
    'AUC', ...
    'bestScale', ...
    'bestAUC', ...
    'TP', 'FN', ...
    'threshold');

fprintf('\n===== STEP 62 FILES SAVED =====\n');

fprintf('1. STEP62_Extended_Scale_Statistics.csv\n');
fprintf('2. STEP62_Original_Extended_Comparison.csv\n');
fprintf('3. STEP62_Extended_Scale_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 62 COMPLETED =====\n');
