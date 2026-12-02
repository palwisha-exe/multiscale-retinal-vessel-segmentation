
clc;
clear;
close all;

%% STEP 72: FINAL SEGMENTATION VISUALIZATION AND EXPORT

fprintf('============================================\n');
fprintf(' STEP 72: FINAL SEGMENTATION EXPORT\n');
fprintf('============================================\n');

%% 1. PROJECT PATHS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP72_Final_Segmentation');

visualFolder = fullfile(outputFolder, 'Visualizations');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

if ~exist(visualFolder, 'dir')
    mkdir(visualFolder);
end

%% 2. FIXED CONFIGURATION

fiberScales = 4:2:44;
threshold = 0.915;

imageNumbers = 1:15;

numImages = numel(imageNumbers);

fprintf('FiberMetric scales: %d to %d\n', ...
    fiberScales(1), fiberScales(end));

fprintf('Threshold: %.3f\n', threshold);

%% 3. PREALLOCATE RESULTS

ImageName = strings(numImages, 1);

TP_values = zeros(numImages, 1);
FP_values = zeros(numImages, 1);
FN_values = zeros(numImages, 1);
TN_values = zeros(numImages, 1);

Dice = zeros(numImages, 1);
Sensitivity = zeros(numImages, 1);
Specificity = zeros(numImages, 1);
Precision = zeros(numImages, 1);
Accuracy = zeros(numImages, 1);

%% 4. PROCESS ALL IMAGES

for imageIndex = 1:numImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n--------------------------------------------\n');
    fprintf('Processing: %s\n', baseName);
    fprintf('--------------------------------------------\n');

    %% Load original image

    I = imread(fullfile(imageFolder, [baseName '.jpg']));

    I_double = im2double(I);

    %% Green channel

    greenChannel = I_double(:,:,2);

    %% CLAHE enhancement

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    %% Inversion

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

    %% Dimension check

    if ~isequal(size(GT), size(FOV), size(invertedInput))
        error('Dimension mismatch in %s', baseName);
    end

    %% Restrict GT to FOV

    GT = GT & FOV;

    %% FiberMetric

    fprintf('Calculating FiberMetric...\n');

    fiberResponse = fibermetric(invertedInput, fiberScales);

    %% Normalize

    normalizedResponse = mat2gray(fiberResponse);

    %% Final segmentation

    segmentation = (normalizedResponse >= threshold) & FOV;

    %% Confusion matrix

    TP = sum(segmentation(:) & GT(:));

    FP = sum(segmentation(:) & ~GT(:) & FOV(:));

    FN = sum(~segmentation(:) & GT(:));

    TN = sum(~segmentation(:) & ~GT(:) & FOV(:));

    %% Performance metrics

    diceScore = 2 * TP / (2 * TP + FP + FN);

    sensitivityScore = TP / (TP + FN);

    specificityScore = TN / (TN + FP);

    precisionScore = TP / (TP + FP);

    accuracyScore = ...
        (TP + TN) / (TP + TN + FP + FN);

    %% Store metrics

    ImageName(imageIndex) = string(baseName);

    TP_values(imageIndex) = TP;
    FP_values(imageIndex) = FP;
    FN_values(imageIndex) = FN;
    TN_values(imageIndex) = TN;

    Dice(imageIndex) = diceScore;
    Sensitivity(imageIndex) = sensitivityScore;
    Specificity(imageIndex) = specificityScore;
    Precision(imageIndex) = precisionScore;
    Accuracy(imageIndex) = accuracyScore;

    %% Save segmentation visualization

    figure('Visible', 'off');

    subplot(1,3,1);
    imshow(I);
    title('Original Image');

    subplot(1,3,2);
    imshow(GT);
    title('Ground Truth');

    subplot(1,3,3);
    imshow(segmentation);
    title('Predicted Segmentation');

    sgtitle(sprintf('%s - Threshold %.3f', ...
        baseName, threshold));

    saveas(gcf, fullfile(visualFolder, ...
        [baseName '_Final_Comparison.png']));

    close(gcf);

    %% Save individual segmentation mask

    imwrite(uint8(segmentation) * 255, ...
        fullfile(visualFolder, ...
        [baseName '_Segmentation_Mask.png']));

    fprintf('Completed: %s | Dice: %.5f\n', ...
        baseName, diceScore);

    clear I I_double greenChannel enhancedImage;
    clear invertedInput fiberResponse normalizedResponse;
    clear segmentation;

end

%% 5. CREATE PERFORMANCE TABLE

finalResultsTable = table( ...
    ImageName, ...
    TP_values, FP_values, FN_values, TN_values, ...
    Dice, Sensitivity, Specificity, Precision, Accuracy);

%% 6. SAVE PER-IMAGE RESULTS

writetable(finalResultsTable, ...
    fullfile(outputFolder, 'STEP72_Final_Metrics.csv'));

%% 7. SUMMARY STATISTICS

Metric = ["Dice"; "Sensitivity"; "Specificity"; ...
          "Precision"; "Accuracy"];

MeanValue = [mean(Dice); mean(Sensitivity); ...
             mean(Specificity); mean(Precision); ...
             mean(Accuracy)];

StdValue = [std(Dice); std(Sensitivity); ...
            std(Specificity); std(Precision); ...
            std(Accuracy)];

summaryTable = table(Metric, MeanValue, StdValue);

writetable(summaryTable, ...
    fullfile(outputFolder, 'STEP72_Final_Summary.csv'));

%% 8. DISPLAY RESULTS

fprintf('\n============================================\n');
fprintf(' PER-IMAGE PERFORMANCE\n');
fprintf('============================================\n');

disp(finalResultsTable);

fprintf('\n============================================\n');
fprintf(' OVERALL PERFORMANCE\n');
fprintf('============================================\n');

disp(summaryTable);

%% 9. PERFORMANCE PLOT

figure('Name', 'STEP72 - Dice Scores', ...
    'NumberTitle', 'off');

bar(Dice);

xlabel('Image Number');
ylabel('Dice Score');

title('Final Segmentation Dice Scores');

xticks(1:numImages);
xticklabels(ImageName);

xtickangle(45);
ylim([0 1]);
grid on;

%% 10. SAVE MAT FILE

save(fullfile(outputFolder, ...
    'STEP72_Final_Segmentation_Results.mat'), ...
    'finalResultsTable', ...
    'summaryTable', ...
    'fiberScales', ...
    'threshold', ...
    'imageNumbers');

%% 11. COMPLETION MESSAGE

fprintf('\n============================================\n');
fprintf(' STEP 72 COMPLETED SUCCESSFULLY\n');
fprintf('============================================\n');

fprintf('Scales: 4:2:44\n');
fprintf('Threshold: %.3f\n', threshold);

fprintf('\nMean Dice: %.5f\n', mean(Dice));
fprintf('Mean Sensitivity: %.5f\n', mean(Sensitivity));
fprintf('Mean Specificity: %.5f\n', mean(Specificity));
fprintf('Mean Precision: %.5f\n', mean(Precision));
fprintf('Mean Accuracy: %.5f\n', mean(Accuracy));

fprintf('\nResults saved in:\n%s\n', outputFolder);

