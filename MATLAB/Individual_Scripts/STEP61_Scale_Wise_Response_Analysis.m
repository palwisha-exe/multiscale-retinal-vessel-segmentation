
clc;
clear;
close all;

%% STEP 61: SCALE-WISE FIBERMETRIC RESPONSE ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP61_Scale_Wise_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 61: SCALE-WISE ANALYSIS =====\n');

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

GT = GT & FOV;

%% 2. RECREATE ORIGINAL IMAGE PROCESSING

I_double = im2double(I);

greenChannel = I_double(:,:,2);

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

invertedInput = imcomplement(enhancedImage);

%% 3. RECREATE ORIGINAL SEGMENTATION

scales = 4:2:20;
threshold = 0.80;

combinedResponse = mat2gray( ...
    fibermetric(invertedInput, scales));

segmentation = (combinedResponse >= threshold) & FOV;

TP = segmentation & GT;
FN = ~segmentation & GT;

fprintf('TP pixels: %d\n', nnz(TP));
fprintf('FN pixels: %d\n', nnz(FN));

%% 4. LOAD VESSEL WIDTH INFORMATION

GT_skeleton = bwskel(GT);

distanceMap = bwdist(~GT);

widthMap = 2 * distanceMap;

skeletonTP = GT_skeleton & TP;
skeletonFN = GT_skeleton & FN;

skeletonIndices = find(GT_skeleton);

tpRows = find(skeletonTP(skeletonIndices));
fnRows = find(skeletonFN(skeletonIndices));

skeletonWidths = widthMap(skeletonIndices);

fprintf('TP skeleton pixels: %d\n', numel(tpRows));
fprintf('FN skeleton pixels: %d\n', numel(fnRows));

%% 5. CALCULATE RESPONSE AT EACH SCALE

numberOfScales = numel(scales);
numberOfSkeletonPixels = numel(skeletonIndices);

responseMatrix = zeros( ...
    numberOfSkeletonPixels, numberOfScales);

globalMin = Inf;
globalMax = -Inf;

fprintf('\nCalculating individual scale responses...\n');

for k = 1:numberOfScales

    currentScale = scales(k);

    fprintf('Processing scale: %d\n', currentScale);

    responseMap = fibermetric( ...
        invertedInput, currentScale);

    responseMap = double(responseMap);

    currentMin = min(responseMap(:));
    currentMax = max(responseMap(:));

    globalMin = min(globalMin, currentMin);
    globalMax = max(globalMax, currentMax);

    responseMatrix(:,k) = ...
        responseMap(skeletonIndices);

    clear responseMap;

end

%% 6. COMMON NORMALIZATION

% One shared minimum and maximum are used for all scales.
% Individual scales are NOT normalized separately.

if globalMax > globalMin

    responseMatrix = ...
        (responseMatrix - globalMin) ./ ...
        (globalMax - globalMin);

else

    warning('All scale responses have identical values.');

    responseMatrix(:) = 0;

end

fprintf('\nShared response normalization completed.\n');

%% 7. FIND BEST RESPONDING SCALE PER SKELETON PIXEL

[bestResponse, bestScaleIndex] = ...
    max(responseMatrix, [], 2);

bestScale = scales(bestScaleIndex);

tpBestScale = bestScale(tpRows);
fnBestScale = bestScale(fnRows);

tpBestResponse = bestResponse(tpRows);
fnBestResponse = bestResponse(fnRows);

tpWidths = skeletonWidths(tpRows);
fnWidths = skeletonWidths(fnRows);

fprintf('\n===== BEST SCALE SUMMARY =====\n');

fprintf('TP mean best response: %.5f\n', ...
    mean(tpBestResponse));

fprintf('FN mean best response: %.5f\n', ...
    mean(fnBestResponse));

%% 8. SCALE-WISE RESPONSE STATISTICS

TP_MeanResponse = zeros(numberOfScales,1);
FN_MeanResponse = zeros(numberOfScales,1);

TP_MedianResponse = zeros(numberOfScales,1);
FN_MedianResponse = zeros(numberOfScales,1);

TP_BestScaleCount = zeros(numberOfScales,1);
FN_BestScaleCount = zeros(numberOfScales,1);

for k = 1:numberOfScales

    TP_MeanResponse(k) = mean(responseMatrix(tpRows,k));
    FN_MeanResponse(k) = mean(responseMatrix(fnRows,k));

    TP_MedianResponse(k) = median(responseMatrix(tpRows,k));
    FN_MedianResponse(k) = median(responseMatrix(fnRows,k));

    TP_BestScaleCount(k) = nnz(tpBestScale == scales(k));
    FN_BestScaleCount(k) = nnz(fnBestScale == scales(k));

end

scaleTable = table( ...
    scales', ...
    TP_MeanResponse, ...
    FN_MeanResponse, ...
    TP_MedianResponse, ...
    FN_MedianResponse, ...
    TP_BestScaleCount, ...
    FN_BestScaleCount, ...
    'VariableNames', { ...
    'Scale', ...
    'TP_MeanResponse', ...
    'FN_MeanResponse', ...
    'TP_MedianResponse', ...
    'FN_MedianResponse', ...
    'TP_BestScaleCount', ...
    'FN_BestScaleCount'});

fprintf('\n===== SCALE-WISE RESPONSE STATISTICS =====\n');

disp(scaleTable);

%% 9. BEST SCALE DISTRIBUTION

TP_BestScalePercent = ...
    100 * TP_BestScaleCount / numel(tpRows);

FN_BestScalePercent = ...
    100 * FN_BestScaleCount / numel(fnRows);

bestScaleTable = table( ...
    scales', ...
    TP_BestScaleCount, ...
    FN_BestScaleCount, ...
    TP_BestScalePercent, ...
    FN_BestScalePercent, ...
    'VariableNames', { ...
    'Scale', ...
    'TP_Count', ...
    'FN_Count', ...
    'TP_Percent', ...
    'FN_Percent'});

fprintf('\n===== BEST SCALE DISTRIBUTION =====\n');

disp(bestScaleTable);

%% 10. BEST SCALE BY VESSEL WIDTH

widthEdges = [0 2 4 6 8 10 15 20 30 50 Inf];

widthLabels = {
    '0-2'
    '2-4'
    '4-6'
    '6-8'
    '8-10'
    '10-15'
    '15-20'
    '20-30'
    '30-50'
    '50+'
    };

numberOfBins = numel(widthLabels);

Group = cell(numberOfBins * 2,1);
WidthRangePixels = cell(numberOfBins * 2,1);

PixelCount = zeros(numberOfBins * 2,1);
MeanBestResponse = zeros(numberOfBins * 2,1);
MedianBestResponse = zeros(numberOfBins * 2,1);
MostFrequentBestScale = NaN(numberOfBins * 2,1);

row = 0;

for groupNumber = 1:2

    if groupNumber == 1

        currentWidths = tpWidths;
        currentScales = tpBestScale;
        currentResponses = tpBestResponse;

        groupName = 'TP';

    else

        currentWidths = fnWidths;
        currentScales = fnBestScale;
        currentResponses = fnBestResponse;

        groupName = 'FN';

    end

    for k = 1:numberOfBins

        row = row + 1;

        if k < numberOfBins

            selected = currentWidths >= widthEdges(k) & ...
                currentWidths < widthEdges(k+1);

        else

            selected = currentWidths >= widthEdges(k);

        end

        Group{row} = groupName;
        WidthRangePixels{row} = widthLabels{k};

        PixelCount(row) = nnz(selected);

        if any(selected)

            MeanBestResponse(row) = ...
                mean(currentResponses(selected));

            MedianBestResponse(row) = ...
                median(currentResponses(selected));

            MostFrequentBestScale(row) = ...
                mode(currentScales(selected));

        else

            MeanBestResponse(row) = NaN;
            MedianBestResponse(row) = NaN;
            MostFrequentBestScale(row) = NaN;

        end

    end

end

widthScaleTable = table( ...
    Group, ...
    WidthRangePixels, ...
    PixelCount, ...
    MeanBestResponse, ...
    MedianBestResponse, ...
    MostFrequentBestScale);

fprintf('\n===== BEST SCALE BY VESSEL WIDTH =====\n');

disp(widthScaleTable);

%% 11. FIGURE 1: RESPONSE AT EACH SCALE

figure('Name', 'STEP 61 - Scale Responses', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(scales, TP_MeanResponse, ...
    '-o', 'LineWidth', 1.5);

hold on;

plot(scales, FN_MeanResponse, ...
    '-s', 'LineWidth', 1.5);

hold off;

xlabel('FiberMetric Scale');
ylabel('Mean Common-Normalized Response');

title('Mean Response at Individual Scales');

legend('TP', 'FN');
xticks(scales);
grid on;

%% 12. FIGURE 2: BEST SCALE FREQUENCY

figure('Name', 'STEP 61 - Best Scale Distribution', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(scales, ...
    [TP_BestScalePercent FN_BestScalePercent]);

xlabel('Best Responding Scale');
ylabel('Percentage of Skeleton Pixels');

title('Best Scale Distribution: TP vs FN');

legend('TP', 'FN');
xticks(scales);
grid on;

%% 13. FIGURE 3: RESPONSE BY WIDTH

figure('Name', 'STEP 61 - Response by Vessel Width', ...
    'NumberTitle', 'off', 'Color', 'white');

tpWidthRows = 1:numberOfBins;
fnWidthRows = numberOfBins+1:2*numberOfBins;

plot(1:numberOfBins, ...
    MeanBestResponse(tpWidthRows), ...
    '-o', 'LineWidth', 1.5);

hold on;

plot(1:numberOfBins, ...
    MeanBestResponse(fnWidthRows), ...
    '-s', 'LineWidth', 1.5);

hold off;

xticks(1:numberOfBins);
xticklabels(widthLabels);

xlabel('Estimated Vessel Width (Pixels)');
ylabel('Mean Best Response');

title('Best FiberMetric Response by Vessel Width');

legend('TP', 'FN');
grid on;

%% 14. FIGURE 4: BEST SCALE MAP

bestScaleMap = zeros(size(GT));

bestScaleMap(skeletonIndices) = bestScale;

figure('Name', 'STEP 61 - Best Scale Map', ...
    'NumberTitle', 'off', 'Color', 'white');

imagesc(bestScaleMap);
axis image;
colorbar;

title('Best Responding FiberMetric Scale at GT Skeleton');

xlabel('Image X');
ylabel('Image Y');

%% 15. SAVE RESULTS

writetable(scaleTable, fullfile(outputFolder, ...
    'STEP61_Scale_Response_Statistics.csv'));

writetable(bestScaleTable, fullfile(outputFolder, ...
    'STEP61_Best_Scale_Distribution.csv'));

writetable(widthScaleTable, fullfile(outputFolder, ...
    'STEP61_Best_Scale_By_Width.csv'));

save(fullfile(outputFolder, ...
    'STEP61_Scale_Wise_Results.mat'), ...
    'scaleTable', ...
    'bestScaleTable', ...
    'widthScaleTable', ...
    'responseMatrix', ...
    'bestResponse', ...
    'bestScale', ...
    'bestScaleMap', ...
    'skeletonIndices', ...
    'skeletonWidths', ...
    'scales', ...
    'globalMin', ...
    'globalMax', ...
    'threshold');

fprintf('\n===== STEP 61 FILES SAVED =====\n');

fprintf('1. STEP61_Scale_Response_Statistics.csv\n');
fprintf('2. STEP61_Best_Scale_Distribution.csv\n');
fprintf('3. STEP61_Best_Scale_By_Width.csv\n');
fprintf('4. STEP61_Scale_Wise_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 61 COMPLETED =====\n');
