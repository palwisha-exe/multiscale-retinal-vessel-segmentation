
clc;
clear;
close all;

%% STEP 60: VESSEL WIDTH AND SCALE INVESTIGATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP60_Vessel_Width_Scale_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 60: VESSEL WIDTH ANALYSIS =====\n');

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

%% 2. LOAD STEP 59 RESULTS

step59File = fullfile(projectFolder, ...
    'Results', 'STEP59_Visual_FN_Verification', ...
    'STEP59_FN_Visual_Results.mat');

S59 = load(step59File);

%% 3. RECREATE ORIGINAL SEGMENTATION

I_double = im2double(I);

greenChannel = I_double(:,:,2);

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

invertedInput = imcomplement(enhancedImage);

scales = 4:2:20;

fiberResponse = mat2gray( ...
    fibermetric(invertedInput, scales));

threshold = 0.80;

segmentation = (fiberResponse >= threshold) & FOV;

TP = segmentation & GT;
FN = ~segmentation & GT;

fprintf('GT vessel pixels: %d\n', nnz(GT));
fprintf('TP pixels: %d\n', nnz(TP));
fprintf('FN pixels: %d\n', nnz(FN));

%% 4. CREATE VESSEL SKELETON

GT_skeleton = bwskel(GT);

fprintf('Skeleton pixels: %d\n', nnz(GT_skeleton));

%% 5. ESTIMATE VESSEL WIDTH

% Distance transform gives distance from vessel interior
% to the nearest background pixel.

distanceMap = bwdist(~GT);

% Approximate vessel diameter at skeleton pixels
widthMap = 2 * distanceMap;

skeletonWidths = widthMap(GT_skeleton);

%% 6. CLASSIFY SKELETON PIXELS

% Assign each skeleton pixel to its nearest GT class:
% TP or FN.

skeletonTP = GT_skeleton & TP;
skeletonFN = GT_skeleton & FN;

widthTP = widthMap(skeletonTP);
widthFN = widthMap(skeletonFN);

fprintf('\n===== SKELETON WIDTH STATISTICS =====\n');

fprintf('\nTP skeleton pixels: %d\n', numel(widthTP));
fprintf('FN skeleton pixels: %d\n', numel(widthFN));

if isempty(widthTP) || isempty(widthFN)
    error('TP or FN skeleton width data is empty.');
end

%% 7. CREATE WIDTH STATISTICS TABLE

Group = {'TP'; 'FN'};

PixelCount = [
    numel(widthTP);
    numel(widthFN)
    ];

MeanWidth = [
    mean(widthTP);
    mean(widthFN)
    ];

MedianWidth = [
    median(widthTP);
    median(widthFN)
    ];

StdWidth = [
    std(widthTP);
    std(widthFN)
    ];

MinWidth = [
    min(widthTP);
    min(widthFN)
    ];

MaxWidth = [
    max(widthTP);
    max(widthFN)
    ];

P25Width = [
    prctile(widthTP,25);
    prctile(widthFN,25)
    ];

P75Width = [
    prctile(widthTP,75);
    prctile(widthFN,75)
    ];

widthTable = table( ...
    Group, PixelCount, MeanWidth, MedianWidth, ...
    StdWidth, MinWidth, MaxWidth, P25Width, P75Width);

disp(widthTable);

%% 8. WIDTH DISTRIBUTION CATEGORIES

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

TP_counts = histcounts(widthTP, widthEdges)';
FN_counts = histcounts(widthFN, widthEdges)';

TP_percent = 100 * TP_counts / sum(TP_counts);
FN_percent = 100 * FN_counts / sum(FN_counts);

widthDistributionTable = table( ...
    widthLabels, TP_counts, FN_counts, ...
    TP_percent, FN_percent, ...
    'VariableNames', { ...
    'WidthRangePixels', ...
    'TP_Count', ...
    'FN_Count', ...
    'TP_Percent', ...
    'FN_Percent'});

fprintf('\n===== WIDTH DISTRIBUTION =====\n');

disp(widthDistributionTable);

%% 9. FIBERMETRIC RESPONSE BY WIDTH

TP_response = fiberResponse(skeletonTP);
FN_response = fiberResponse(skeletonFN);

TP_meanResponse = zeros(numel(widthEdges)-1,1);
FN_meanResponse = zeros(numel(widthEdges)-1,1);

for k = 1:numel(widthEdges)-1

    if k < numel(widthEdges)-1
        tpIdx = widthTP >= widthEdges(k) & ...
            widthTP < widthEdges(k+1);

        fnIdx = widthFN >= widthEdges(k) & ...
            widthFN < widthEdges(k+1);
    else
        tpIdx = widthTP >= widthEdges(k);
        fnIdx = widthFN >= widthEdges(k);
    end

    if any(tpIdx)
        TP_meanResponse(k) = mean(TP_response(tpIdx));
    else
        TP_meanResponse(k) = NaN;
    end

    if any(fnIdx)
        FN_meanResponse(k) = mean(FN_response(fnIdx));
    else
        FN_meanResponse(k) = NaN;
    end
end

responseByWidthTable = table( ...
    widthLabels, ...
    TP_meanResponse, ...
    FN_meanResponse, ...
    'VariableNames', { ...
    'WidthRangePixels', ...
    'TP_MeanFiberResponse', ...
    'FN_MeanFiberResponse'});

fprintf('\n===== FIBERMETRIC RESPONSE BY WIDTH =====\n');

disp(responseByWidthTable);

%% 10. FIGURE: GROUND TRUTH AND SKELETON

figure('Name', 'STEP 60 - Vessel Skeleton', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,3,1);
imshow(I);
title('Original Image');

subplot(1,3,2);
imshow(GT);
title('Ground Truth');

subplot(1,3,3);
imshow(GT_skeleton);
title('Ground Truth Skeleton');

sgtitle('Vessel Skeleton Extraction');

%% 11. FIGURE: WIDTH MAP

figure('Name', 'STEP 60 - Vessel Width Map', ...
    'NumberTitle', 'off', 'Color', 'white');

imshow(widthMap, []);
colorbar;
title('Estimated Vessel Width (Pixels)');

%% 12. FIGURE: TP VS FN WIDTH DISTRIBUTION

figure('Name', 'STEP 60 - Width Distribution', ...
    'NumberTitle', 'off', 'Color', 'white');

histogram(widthTP, widthEdges, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold on;

histogram(widthFN, widthEdges, ...
    'Normalization', 'probability', ...
    'DisplayStyle', 'stairs', ...
    'LineWidth', 1.5);

hold off;

xlabel('Estimated Vessel Width (Pixels)');
ylabel('Probability');
title('TP vs FN Vessel Width Distribution');

legend('TP', 'FN');
grid on;

%% 13. FIGURE: FIBERMETRIC RESPONSE BY WIDTH

figure('Name', 'STEP 60 - Response by Width', ...
    'NumberTitle', 'off', 'Color', 'white');

plot(1:numel(widthLabels), TP_meanResponse, ...
    '-o', 'LineWidth', 1.5);

hold on;

plot(1:numel(widthLabels), FN_meanResponse, ...
    '-s', 'LineWidth', 1.5);

yline(threshold, '--', 'Threshold 0.80');

hold off;

xticks(1:numel(widthLabels));
xticklabels(widthLabels);

xlabel('Estimated Vessel Width (Pixels)');
ylabel('Mean FiberMetric Response');

title('FiberMetric Response vs Vessel Width');

legend('TP', 'FN', 'Threshold');
grid on;

%% 14. SAVE RESULTS

writetable(widthTable, fullfile(outputFolder, ...
    'STEP60_Vessel_Width_Statistics.csv'));

writetable(widthDistributionTable, fullfile(outputFolder, ...
    'STEP60_Width_Distribution.csv'));

writetable(responseByWidthTable, fullfile(outputFolder, ...
    'STEP60_Response_By_Width.csv'));

save(fullfile(outputFolder, ...
    'STEP60_Vessel_Width_Results.mat'), ...
    'widthTable', ...
    'widthDistributionTable', ...
    'responseByWidthTable', ...
    'GT_skeleton', ...
    'widthMap', ...
    'TP', 'FN', ...
    'scales', 'threshold');

fprintf('\n===== STEP 60 FILES SAVED =====\n');

fprintf('1. STEP60_Vessel_Width_Statistics.csv\n');
fprintf('2. STEP60_Width_Distribution.csv\n');
fprintf('3. STEP60_Response_By_Width.csv\n');
fprintf('4. STEP60_Vessel_Width_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 60 COMPLETED =====\n');
