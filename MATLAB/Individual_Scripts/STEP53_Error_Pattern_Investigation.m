
clc;
clear;
close all;

%% STEP 53: ERROR PATTERN INVESTIGATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

matFile = fullfile(projectFolder, 'Results', ...
    'STEP52_Worst_Case_Analysis', ...
    'STEP52_03h_Analysis.mat');

outputFolder = fullfile(projectFolder, 'Results', ...
    'STEP53_Error_Pattern_Investigation');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 53: ERROR PATTERN INVESTIGATION =====\n');

%% 1. LOAD STEP 52 RESULTS

if ~isfile(matFile)
    error('STEP 52 MAT file not found: %s', matFile);
end

S = load(matFile);

I = S.I;
GT = logical(S.GT);
FOV = logical(S.FOV);
segmentation = logical(S.segmentation);

fprintf('\nLoaded image: 03_h\n');

%% 2. RECREATE ERROR COMPONENTS

TP = segmentation & GT;
FP = segmentation & ~GT & FOV;
FN = ~segmentation & GT;

%% 3. DIVIDE IMAGE INTO FOUR REGIONS

[rows, cols] = size(GT);

midRow = floor(rows / 2);
midCol = floor(cols / 2);

regionNames = { ...
    'Top_Left'; ...
    'Top_Right'; ...
    'Bottom_Left'; ...
    'Bottom_Right'};

regionMasks = cell(4,1);

regionMasks{1} = false(rows,cols);
regionMasks{1}(1:midRow, 1:midCol) = true;

regionMasks{2} = false(rows,cols);
regionMasks{2}(1:midRow, midCol+1:end) = true;

regionMasks{3} = false(rows,cols);
regionMasks{3}(midRow+1:end, 1:midCol) = true;

regionMasks{4} = false(rows,cols);
regionMasks{4}(midRow+1:end, midCol+1:end) = true;

%% 4. CALCULATE REGIONAL ERROR COUNTS

TP_region = zeros(4,1);
FP_region = zeros(4,1);
FN_region = zeros(4,1);
FOV_region = zeros(4,1);

for k = 1:4

    currentRegion = regionMasks{k} & FOV;

    TP_region(k) = nnz(TP & currentRegion);
    FP_region(k) = nnz(FP & currentRegion);
    FN_region(k) = nnz(FN & currentRegion);
    FOV_region(k) = nnz(currentRegion);

end

regionalTable = table( ...
    string(regionNames), ...
    FOV_region, ...
    TP_region, ...
    FP_region, ...
    FN_region, ...
    'VariableNames', ...
    {'Region','FOV_Pixels','TP','FP','FN'});

disp(' ');
disp('===== REGIONAL ERROR DISTRIBUTION =====');

disp(regionalTable);

%% 5. IDENTIFY CONNECTED ERROR COMPONENTS

FP_components = bwconncomp(FP, 8);
FN_components = bwconncomp(FN, 8);

FP_properties = regionprops(FP_components, 'Area');
FN_properties = regionprops(FN_components, 'Area');

FP_areas = [FP_properties.Area]';
FN_areas = [FN_properties.Area]';

%% 6. CALCULATE COMPONENT STATISTICS

if isempty(FP_areas)
    FP_count = 0;
    FP_meanArea = 0;
    FP_medianArea = 0;
    FP_maxArea = 0;
else
    FP_count = numel(FP_areas);
    FP_meanArea = mean(FP_areas);
    FP_medianArea = median(FP_areas);
    FP_maxArea = max(FP_areas);
end

if isempty(FN_areas)
    FN_count = 0;
    FN_meanArea = 0;
    FN_medianArea = 0;
    FN_maxArea = 0;
else
    FN_count = numel(FN_areas);
    FN_meanArea = mean(FN_areas);
    FN_medianArea = median(FN_areas);
    FN_maxArea = max(FN_areas);
end

errorType = {'False Positive'; 'False Negative'};

componentTable = table( ...
    string(errorType), ...
    [FP_count; FN_count], ...
    [FP_meanArea; FN_meanArea], ...
    [FP_medianArea; FN_medianArea], ...
    [FP_maxArea; FN_maxArea], ...
    'VariableNames', ...
    {'ErrorType','ComponentCount','MeanArea', ...
    'MedianArea','MaximumArea'});

disp(' ');
disp('===== CONNECTED ERROR COMPONENT ANALYSIS =====');

disp(componentTable);

%% 7. CREATE ERROR OVERLAY

errorOverlay = zeros(size(I), 'uint8');

% True Positive = Green
errorOverlay(:,:,2) = uint8(TP) * 255;

% False Positive = Red
errorOverlay(:,:,1) = uint8(FP) * 255;

% False Negative = Blue
errorOverlay(:,:,3) = uint8(FN) * 255;

%% 8. FIGURE 1: REGIONAL ERROR DISTRIBUTION

figure('Name', 'STEP 53 - Regional Error Analysis', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,2,1);
bar([FP_region FN_region]);

xticks(1:4);
xticklabels(regionNames);
xtickangle(30);

ylabel('Error Pixel Count');
title('FP and FN Across Image Regions');

legend({'False Positive','False Negative'}, ...
    'Location','best');

grid on;

subplot(1,2,2);

regionalErrorRatio = zeros(4,1);

for k = 1:4
    if FOV_region(k) > 0
        regionalErrorRatio(k) = ...
            (FP_region(k) + FN_region(k)) / FOV_region(k);
    end
end

bar(regionalErrorRatio * 100);

xticks(1:4);
xticklabels(regionNames);
xtickangle(30);

ylabel('Error Pixels (% of FOV)');
title('Regional Error Percentage');

grid on;

drawnow;

%% 9. FIGURE 2: ERROR PATTERN VISUALIZATION

figure('Name', 'STEP 53 - Error Pattern', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,3,1);
imshow(I);
title('Original Image');

subplot(1,3,2);
imshow(errorOverlay);
title('Error Overlay: Green TP, Red FP, Blue FN');

subplot(1,3,3);
imshow(FOV);
title('Field of View');

sgtitle('03_h: Spatial Error Pattern Analysis');

drawnow;

%% 10. FIGURE 3: CONNECTED COMPONENT SIZE DISTRIBUTION

figure('Name', 'STEP 53 - Error Component Sizes', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,2,1);

if ~isempty(FP_areas)
    histogram(FP_areas);
else
    text(0.5,0.5,'No FP components', ...
        'HorizontalAlignment','center');
end

xlabel('Component Area (Pixels)');
ylabel('Number of Components');
title('False Positive Component Sizes');
grid on;

subplot(1,2,2);

if ~isempty(FN_areas)
    histogram(FN_areas);
else
    text(0.5,0.5,'No FN components', ...
        'HorizontalAlignment','center');
end

xlabel('Component Area (Pixels)');
ylabel('Number of Components');
title('False Negative Component Sizes');
grid on;

drawnow;

%% 11. SAVE RESULTS

writetable(regionalTable, fullfile(outputFolder, ...
    'STEP53_Regional_Error_Analysis.csv'));

writetable(componentTable, fullfile(outputFolder, ...
    'STEP53_Connected_Component_Analysis.csv'));

save(fullfile(outputFolder, ...
    'STEP53_Error_Pattern_Results.mat'), ...
    'regionalTable', 'componentTable', ...
    'FP_areas', 'FN_areas', ...
    'FP', 'FN', 'TP', 'errorOverlay');

fprintf('\n===== STEP 53 OUTPUT FILES SAVED =====\n');

fprintf('1. STEP53_Regional_Error_Analysis.csv\n');
fprintf('2. STEP53_Connected_Component_Analysis.csv\n');
fprintf('3. STEP53_Error_Pattern_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 53 COMPLETED =====\n');
