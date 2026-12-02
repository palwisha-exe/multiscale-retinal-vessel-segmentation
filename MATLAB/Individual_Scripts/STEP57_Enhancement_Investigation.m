
clc;
clear;
close all;

%% STEP 57: ENHANCEMENT STAGE INVESTIGATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFile = fullfile(projectFolder, ...
    'Dataset', 'images', '03_h.jpg');

gtFile = fullfile(projectFolder, ...
    'Dataset', 'manual1', '03_h.tif');

fovFile = fullfile(projectFolder, ...
    'Dataset', 'mask', '03_h_mask.tif');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP57_Enhancement_Investigation');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 57: ENHANCEMENT STAGE INVESTIGATION =====\n');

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

GT_FOV = GT & FOV;

%% 2. REPEAT ORIGINAL PROCESSING PIPELINE

I_double = im2double(I);

greenChannel = I_double(:,:,2);

enhancedImage = adapthisteq(greenChannel, ...
    'NumTiles', [8 8], ...
    'ClipLimit', 0.01);

invertedInput = imcomplement(enhancedImage);

scales = 4:2:20;

fiberResponseRaw = fibermetric(invertedInput, scales);

fiberResponse = mat2gray(fiberResponseRaw);

threshold = 0.80;

segmentation = (fiberResponse >= threshold) & FOV;

TP = segmentation & GT_FOV;
FN = ~segmentation & GT_FOV;

fprintf('\nPipeline completed.\n');

fprintf('FiberMetric scales: ');
disp(scales);

fprintf('Threshold: %.2f\n', threshold);

fprintf('TP pixels: %d\n', nnz(TP));
fprintf('FN pixels: %d\n', nnz(FN));

%% 3. DEFINE PROCESSING STAGES

stageNames = {
    'Green Channel'
    'CLAHE Enhanced'
    'Inverted Image'
    'FiberMetric Response'
    };

stageImages = {
    greenChannel
    enhancedImage
    invertedInput
    fiberResponse
    };

%% 4. CALCULATE TP AND FN INTENSITY STATISTICS

numberOfStages = numel(stageImages);

TP_Mean = zeros(numberOfStages,1);
TP_Median = zeros(numberOfStages,1);
TP_Std = zeros(numberOfStages,1);

FN_Mean = zeros(numberOfStages,1);
FN_Median = zeros(numberOfStages,1);
FN_Std = zeros(numberOfStages,1);

for k = 1:numberOfStages

    currentImage = stageImages{k};

    tpValues = currentImage(TP);
    fnValues = currentImage(FN);

    TP_Mean(k) = mean(tpValues);
    TP_Median(k) = median(tpValues);
    TP_Std(k) = std(tpValues);

    FN_Mean(k) = mean(fnValues);
    FN_Median(k) = median(fnValues);
    FN_Std(k) = std(fnValues);

end

stageTable = table( ...
    stageNames, ...
    TP_Mean, TP_Median, TP_Std, ...
    FN_Mean, FN_Median, FN_Std, ...
    'VariableNames', { ...
    'ProcessingStage', ...
    'TP_Mean', 'TP_Median', 'TP_Std', ...
    'FN_Mean', 'FN_Median', 'FN_Std'});

fprintf('\n===== TP VS FN PROCESSING STAGE STATISTICS =====\n');

disp(stageTable);

%% 5. ANALYSE LOW RESPONSE FN PIXELS

lowResponseFN = FN & (fiberResponse < 0.10);

mediumResponseFN = FN & ...
    (fiberResponse >= 0.10) & (fiberResponse < 0.40);

higherResponseFN = FN & ...
    (fiberResponse >= 0.40) & (fiberResponse < threshold);

responseCategory = {
    'Low: 0.00 - 0.10'
    'Medium: 0.10 - 0.40'
    'Higher: 0.40 - 0.80'
    };

pixelCount = [
    nnz(lowResponseFN)
    nnz(mediumResponseFN)
    nnz(higherResponseFN)
    ];

percentage = 100 * pixelCount / nnz(FN);

responseCategoryTable = table( ...
    responseCategory, pixelCount, percentage, ...
    'VariableNames', { ...
    'ResponseCategory', 'PixelCount', 'PercentageOfFN'});

fprintf('\n===== FN RESPONSE CATEGORIES =====\n');

disp(responseCategoryTable);

%% 6. FIGURE 1: PROCESSING STAGES

figure('Name', 'STEP 57 - Enhancement Stages', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(2,3,1);
imshow(I);
title('Original Retinal Image');

subplot(2,3,2);
imshow(greenChannel, []);
title('Green Channel');

subplot(2,3,3);
imshow(enhancedImage, []);
title('CLAHE Enhanced');

subplot(2,3,4);
imshow(invertedInput, []);
title('Inverted Image');

subplot(2,3,5);
imshow(fiberResponse, []);
title('FiberMetric Response');

subplot(2,3,6);
imshow(segmentation);
title('Final Segmentation');

sgtitle('STEP 57: Enhancement Pipeline');

drawnow;

%% 7. FIGURE 2: TP VS FN INTENSITY DISTRIBUTIONS

figure('Name', 'STEP 57 - TP FN Distributions', ...
    'NumberTitle', 'off', 'Color', 'white');

for k = 1:numberOfStages

    currentImage = stageImages{k};

    tpValues = currentImage(TP);
    fnValues = currentImage(FN);

    subplot(2,2,k);

    histogram(tpValues, 50, ...
        'Normalization', 'probability', ...
        'DisplayStyle', 'stairs', ...
        'LineWidth', 1.5);

    hold on;

    histogram(fnValues, 50, ...
        'Normalization', 'probability', ...
        'DisplayStyle', 'stairs', ...
        'LineWidth', 1.5);

    if k == 4
        xline(threshold, '--k', 'Threshold 0.80');
    end

    hold off;

    xlabel('Pixel Intensity / Response');
    ylabel('Probability');

    title(stageNames{k});

    legend('True Positive', 'False Negative');

    grid on;

end

sgtitle('TP vs FN Distribution Across Processing Stages');

drawnow;

%% 8. FIGURE 3: LOW RESPONSE FN REGIONS

if ndims(I) == 2
    overlayImage = repmat(im2double(I), [1 1 3]);
else
    overlayImage = im2double(I);
end

redChannel = overlayImage(:,:,1);
greenChannel = overlayImage(:,:,2);
blueChannel = overlayImage(:,:,3);

redChannel(lowResponseFN) = 1;
greenChannel(lowResponseFN) = 0;
blueChannel(lowResponseFN) = 0;

overlayImage(:,:,1) = redChannel;
overlayImage(:,:,2) = greenChannel;
overlayImage(:,:,3) = blueChannel;

figure('Name', 'STEP 57 - Low Response FN', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,3,1);
imshow(I);
title('Original Image');

subplot(1,3,2);
imshow(fiberResponse, []);
title('FiberMetric Response');

subplot(1,3,3);
imshow(overlayImage);
title('Low Response FN in Red');

sgtitle('Locations of FN Pixels with Response Below 0.10');

drawnow;

%% 9. SAVE TABLES AND RESULTS

writetable(stageTable, fullfile(outputFolder, ...
    'STEP57_Stage_Statistics.csv'));

writetable(responseCategoryTable, fullfile(outputFolder, ...
    'STEP57_FN_Response_Categories.csv'));

save(fullfile(outputFolder, ...
    'STEP57_Enhancement_Results.mat'), ...
    'stageTable', ...
    'responseCategoryTable', ...
    'greenChannel', ...
    'enhancedImage', ...
    'invertedInput', ...
    'fiberResponse', ...
    'TP', 'FN', 'FOV', 'GT', ...
    'lowResponseFN', ...
    'scales', 'threshold');

fprintf('\n===== STEP 57 FILES SAVED =====\n');

fprintf('1. STEP57_Stage_Statistics.csv\n');
fprintf('2. STEP57_FN_Response_Categories.csv\n');
fprintf('3. STEP57_Enhancement_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 57 COMPLETED =====\n');
