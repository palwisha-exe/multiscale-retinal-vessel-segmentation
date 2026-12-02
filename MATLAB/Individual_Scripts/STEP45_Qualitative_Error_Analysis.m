
clc;
clear;
close all;

%% STEP 45: QUALITATIVE ERROR ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';
cd(projectFolder);

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, 'Results', ...
    'STEP45_Qualitative_Analysis');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% Images to analyse
imageNames = {'03_h.jpg', '05_h.jpg', '06_h.jpg'};

% Fixed parameters from STEP 44
fiberScales = 4:2:20;
threshold = 0.80;

Results = [];

for k = 1:length(imageNames)

    fprintf('\nProcessing %s...\n', imageNames{k});

    %% Load image
    imageName = imageNames{k};
    [~, baseName, ~] = fileparts(imageName);

    I = imread(fullfile(imageFolder, imageName));

    %% IMPORTANT: Match original STEP 32-40 pipeline
    I_double = im2double(I);

    greenChannel = I_double(:,:,2);

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    invertedInput = imcomplement(enhancedImage);

    %% FiberMetric
    response = fibermetric(invertedInput, fiberScales);
    response = mat2gray(response);

    %% Load Ground Truth
    GT_raw = imread(fullfile(gtFolder, [baseName, '.tif']));

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    GT = GT_raw > 0;

    %% Load FOV mask
    FOV_raw = imread(fullfile(maskFolder, ...
        [baseName, '_mask.tif']));

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    FOV = FOV_raw > 0;

    %% Check dimensions
    if ~isequal(size(GT), size(FOV), size(response))
        error('Image, GT and FOV dimensions do not match for %s', ...
            imageName);
    end

    %% Apply FOV
    response(~FOV) = 0;

    %% Segmentation using fixed threshold
    prediction = response > threshold;
    prediction(~FOV) = 0;

    %% Ground truth inside FOV
    GT(~FOV) = 0;

    %% Calculate confusion values
    TP = nnz(prediction & GT);
    FP = nnz(prediction & ~GT & FOV);
    FN = nnz(~prediction & GT & FOV);

    Dice = (2*TP) / (2*TP + FP + FN);
    Sensitivity = TP / (TP + FN);
    Precision = TP / (TP + FP);

    %% Error maps
    TruePositive = prediction & GT;
    FalsePositive = prediction & ~GT & FOV;
    FalseNegative = ~prediction & GT & FOV;

    %% Create RGB error map
    errorMap = zeros([size(GT), 3], 'uint8');

    % True Positive = Green
    errorMap(:,:,2) = uint8(TruePositive) * 255;

    % False Positive = Red
    errorMap(:,:,1) = uint8(FalsePositive) * 255;

    % False Negative = Blue
    errorMap(:,:,3) = uint8(FalseNegative) * 255;

    %% Save individual outputs
    imwrite(uint8(prediction)*255, ...
        fullfile(outputFolder, [baseName '_Segmentation.png']));

    imwrite(errorMap, ...
        fullfile(outputFolder, [baseName '_ErrorMap.png']));

    %% Display results
    figure('Name', ['STEP 45 - ', baseName], ...
        'Color', 'white');

    subplot(2,2,1);
    imshow(I);
    title('Original Image');

    subplot(2,2,2);
    imshow(GT);
    title('Ground Truth');

    subplot(2,2,3);
    imshow(prediction);
    title('Predicted Segmentation');

    subplot(2,2,4);
    imshow(errorMap);
    title('Error Map: Green TP, Red FP, Blue FN');

    %% Store metrics
    Results = [Results; {baseName, TP, FP, FN, ...
        Dice, Sensitivity, Precision}];

    fprintf('Image: %s\n', baseName);
    fprintf('TP: %d | FP: %d | FN: %d\n', TP, FP, FN);
    fprintf('Dice: %.4f\n', Dice);
    fprintf('Sensitivity: %.4f\n', Sensitivity);
    fprintf('Precision: %.4f\n', Precision);

end

%% Save summary
ResultsTable = cell2table(Results, ...
    'VariableNames', {'Image', 'TP', 'FP', 'FN', ...
    'Dice', 'Sensitivity', 'Precision'});

writetable(ResultsTable, ...
    fullfile(outputFolder, 'STEP45_Error_Analysis.csv'));

disp(' ');
disp('STEP 45 COMPLETED');
disp(ResultsTable);
disp(['Results saved in: ', outputFolder]);
