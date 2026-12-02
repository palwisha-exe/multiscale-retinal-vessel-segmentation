
clc;
close all;

%% STEP 73: FINAL ERROR ANALYSIS
% STEP 72 output verification

fprintf('\n========================================\n');
fprintf(' STEP 73: FINAL ERROR ANALYSIS\n');
fprintf('========================================\n');

% Project paths
projectFolder = pwd;
resultsFolder = fullfile(projectFolder, 'Results');

step72Folder = fullfile(resultsFolder, ...
    'STEP72_Final_Segmentation');

%% Check STEP 72 folder

fprintf('\nSTEP 72 FOLDER:\n');
fprintf('%s\n', step72Folder);

if isfolder(step72Folder)

    files = dir(step72Folder);

    for i = 1:length(files)
        if ~files(i).isdir
            fprintf('%s | %d bytes\n', ...
                files(i).name, files(i).bytes);
        end
    end

else
    fprintf('STEP 72 folder not found.\n');
end

%% Check nested folders

fprintf('\nNESTED STEP 72 FOLDERS:\n');

if isfolder(step72Folder)

    folders = dir(step72Folder);

    for i = 1:length(folders)

        if folders(i).isdir && ...
                ~startsWith(folders(i).name, '.')

            fprintf('\nFolder: %s\n', folders(i).name);

            nestedFiles = dir(fullfile( ...
                step72Folder, folders(i).name));

            for j = 1:length(nestedFiles)

                if ~nestedFiles(j).isdir
                    fprintf('  %s\n', nestedFiles(j).name);
                end

            end
        end
    end
end

%% Check STEP 72 summary CSV

summaryFile = fullfile(resultsFolder, ...
    'H_Performance_Results.csv');

if isfile(summaryFile)

    fprintf('\nSTEP 72 PERFORMANCE SUMMARY:\n');
    disp(readtable(summaryFile));

end

fprintf('\n========================================\n');
fprintf(' STEP 73 INSPECTION COMPLETED\n');
fprintf('========================================\n');


%% STEP 73.2: INSPECT STEP 72 SAVED DATA

fprintf('\n========== STEP 72 MAT FILE INSPECTION ==========\n');

matFile = fullfile(step72Folder, ...
    'STEP72_Final_Segmentation_Results.mat');

if isfile(matFile)

    disp('MAT file found.');

    whos('-file', matFile);

    savedData = load(matFile);

    variableNames = fieldnames(savedData);

    for k = 1:length(variableNames)

        variableName = variableNames{k};
        variableValue = savedData.(variableName);

        fprintf('\nVariable: %s\n', variableName);
        fprintf('Class: %s\n', class(variableValue));
        fprintf('Size: %s\n', mat2str(size(variableValue)));

        if isstruct(variableValue)

            disp('Structure fields:');
            disp(fieldnames(variableValue));

        elseif istable(variableValue)

            disp(variableValue);

        elseif iscell(variableValue)

            disp(variableValue(1:min(5,end)));

        elseif isnumeric(variableValue) || islogical(variableValue)

            disp(variableValue(1:min(10,numel(variableValue))));

        end

    end

else

    fprintf('STEP 72 MAT file not found!\n');

end

fprintf('\n========== INSPECTION COMPLETED ==========\n');


%% STEP 73.3: VERIFY PREDICTION AND GROUND TRUTH IMAGES

clc;

fprintf('\n========== IMAGE DATA VERIFICATION ==========\n');

% Dataset folders
imageFolder = fullfile('Dataset', 'images');
manualFolder = fullfile('Dataset', 'manual1');
maskFolder = fullfile('Dataset', 'mask');

% STEP 72 prediction folder
predictionFolder = fullfile(step72Folder, 'Visualizations');

fprintf('\nORIGINAL IMAGES:\n');
disp({dir(fullfile(imageFolder, '*')).name}');

fprintf('\nGROUND TRUTH FILES:\n');
disp({dir(fullfile(manualFolder, '*')).name}');

fprintf('\nROI MASK FILES:\n');
disp({dir(fullfile(maskFolder, '*')).name}');

fprintf('\nSTEP 72 PREDICTION FILES:\n');
disp({dir(fullfile(predictionFolder, '*Segmentation_Mask.png')).name}');

%% Inspect representative images

testName = '06_h';

predictionFile = fullfile(predictionFolder, ...
    [testName '_Segmentation_Mask.png']);

fprintf('\nTesting image: %s\n', testName);

if isfile(predictionFile)

    prediction = imread(predictionFile);

    fprintf('Prediction size: %s\n', ...
        mat2str(size(prediction)));

    fprintf('Prediction class: %s\n', class(prediction));

    figure;
    imshow(prediction, []);
    title('STEP 72 Saved Prediction - 06\_h');

else

    fprintf('Prediction image not found.\n');

end

fprintf('\n========== VERIFICATION COMPLETE ==========\n');


%% STEP 73.4: PIXEL DATA VERIFICATION

fprintf('\n========================================\n');
fprintf(' STEP 73.4: PIXEL DATA VERIFICATION\n');
fprintf('========================================\n');

testName = '06_h';

% File paths
predictionFile = fullfile(predictionFolder, ...
    [testName '_Segmentation_Mask.png']);

groundTruthFile = fullfile(manualFolder, ...
    [testName '.tif']);

roiFile = fullfile(maskFolder, ...
    [testName '_mask.tif']);

%% Load images

prediction = imread(predictionFile);
groundTruth = imread(groundTruthFile);
roiMask = imread(roiFile);

%% Display dimensions

fprintf('\nIMAGE DIMENSIONS:\n');

fprintf('Prediction: %s\n', mat2str(size(prediction)));
fprintf('Ground Truth: %s\n', mat2str(size(groundTruth)));
fprintf('ROI Mask: %s\n', mat2str(size(roiMask)));

%% Inspect pixel values

fprintf('\nPREDICTION PIXEL VALUES:\n');
predictionValues = unique(prediction(:));
disp(predictionValues(1:min(20,end)));

fprintf('\nGROUND TRUTH PIXEL VALUES:\n');
gtValues = unique(groundTruth(:));
disp(gtValues(1:min(20,end)));

fprintf('\nROI MASK PIXEL VALUES:\n');
roiValues = unique(roiMask(:));
disp(roiValues(1:min(20,end)));

%% Display all three images

figure('Name','STEP 73 Pixel Verification', ...
    'Position',[100 100 1400 500]);

subplot(1,3,1);
imshow(prediction,[]);
title('STEP 72 Prediction');

subplot(1,3,2);
imshow(groundTruth,[]);
title('Manual Ground Truth');

subplot(1,3,3);
imshow(roiMask,[]);
title('ROI Mask');

fprintf('\nSTEP 73.4 VERIFICATION COMPLETED\n');


%% STEP 73.5: PIXEL-LEVEL ERROR ANALYSIS

fprintf('\n========================================\n');
fprintf(' STEP 73.5: PIXEL-LEVEL ERROR ANALYSIS\n');
fprintf('========================================\n');

% Output folders
step73Folder = fullfile(resultsFolder, ...
    'STEP73_Final_Error_Analysis');

errorFolder = fullfile(step73Folder, ...
    '01_Error_Maps');

if ~exist(errorFolder, 'dir')
    mkdir(errorFolder);
end

% Test image
testName = '06_h';

%% Load prediction, ground truth and ROI

prediction = imread(fullfile(predictionFolder, ...
    [testName '_Segmentation_Mask.png']));

groundTruth = imread(fullfile(manualFolder, ...
    [testName '.tif']));

roiRGB = imread(fullfile(maskFolder, ...
    [testName '_mask.tif']));

%% Convert to binary masks

prediction = prediction == 255;
if ndims(groundTruth) == 3
    groundTruth = groundTruth(:,:,1);
end

groundTruth = groundTruth > 0;

% Convert RGB ROI to logical mask
if ndims(roiRGB) == 3
    roiRGB = roiRGB(:,:,1);
end

roi = roiRGB > 0;

%% Verify dimensions

assert(isequal(size(prediction), size(groundTruth)), ...
    'Prediction and ground truth dimensions differ.');

assert(isequal(size(prediction), size(roi)), ...
    'Prediction and ROI dimensions differ.');

%% Restrict analysis to valid ROI

P = prediction & roi;
G = groundTruth & roi;

%% Calculate confusion components

TP = nnz(P & G);
FP = nnz(P & ~G & roi);
FN = nnz(~P & G & roi);
TN = nnz(~P & ~G & roi);

%% Calculate performance metrics

Dice = (2*TP) / (2*TP + FP + FN);

Sensitivity = TP / (TP + FN);

Specificity = TN / (TN + FP);

Precision = TP / (TP + FP);

Accuracy = (TP + TN) / (TP + TN + FP + FN);

%% Display results

fprintf('\nIMAGE: %s\n', testName);

fprintf('\nTP: %d\n', TP);
fprintf('FP: %d\n', FP);
fprintf('FN: %d\n', FN);
fprintf('TN: %d\n', TN);

fprintf('\nDICE: %.5f\n', Dice);
fprintf('Sensitivity: %.5f\n', Sensitivity);
fprintf('Specificity: %.5f\n', Specificity);
fprintf('Precision: %.5f\n', Precision);
fprintf('Accuracy: %.5f\n', Accuracy);

%% Generate color-coded error map

% Green = True Positive
% Red   = False Positive
% Blue  = False Negative
% Black = True Negative / Outside ROI

errorMap = zeros([size(roi), 3], 'uint8');

% Create pixel-level error masks
TP_mask = P & G;
FP_mask = P & ~G & roi;
FN_mask = ~P & G & roi;

% Green = True Positive
% Red = False Positive
% Blue = False Negative
% Black = True Negative / Outside ROI

errorMap = zeros([size(roi), 3], 'uint8');

errorMap(:,:,1) = uint8(FP_mask) * 255;
errorMap(:,:,2) = uint8(TP_mask) * 255;
errorMap(:,:,3) = uint8(FN_mask) * 255;

%% Save error map

errorFile = fullfile(errorFolder, ...
    [testName '_STEP73_Error_Map.png']);

imwrite(errorMap, errorFile);

fprintf('\nError map saved:\n%s\n', errorFile);

%% Display error map

figure('Name', 'STEP 73 Error Map');

imshow(errorMap);

title(['Pixel-Level Error Map: ' testName]);

%% Compare with STEP 72 saved metrics

savedData = load(fullfile(step72Folder, ...
    'STEP72_Final_Segmentation_Results.mat'));

savedTable = savedData.finalResultsTable;

rowIndex = find(strcmp(string(savedTable.ImageName), ...
    testName), 1);

if ~isempty(rowIndex)

    fprintf('\n========== STEP 72 COMPARISON ==========\n');

    fprintf('STEP 72 Dice: %.5f\n', ...
        savedTable.Dice(rowIndex));

    fprintf('STEP 73 Dice: %.5f\n', Dice);

    fprintf('Dice Difference: %.8f\n', ...
        abs(savedTable.Dice(rowIndex) - Dice));

else

    fprintf('Image not found in STEP 72 results table.\n');

end

fprintf('\nSTEP 73.5 COMPLETED\n');


%% STEP 73.6: ALL 15 IMAGES ERROR ANALYSIS

fprintf('\n========================================\n');
fprintf(' STEP 73.6: ALL 15 IMAGES ERROR ANALYSIS\n');
fprintf('========================================\n');

% Create output folders
errorFolder = fullfile(step73Folder, '01_Error_Maps');

if ~exist(errorFolder, 'dir')
    mkdir(errorFolder);
end

% Load STEP 72 reference metrics
savedData = load(fullfile(step72Folder, ...
    'STEP72_Final_Segmentation_Results.mat'));

savedTable = savedData.finalResultsTable;

% Prepare results table
numImages = 15;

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
DiceDifference = zeros(numImages, 1);

for i = 1:numImages

    testName = sprintf('%02d_h', i);

    fprintf('\nProcessing: %s\n', testName);

    % Load images
    prediction = imread(fullfile(predictionFolder, ...
        [testName '_Segmentation_Mask.png']));

    groundTruth = imread(fullfile(manualFolder, ...
        [testName '.tif']));

    roiRGB = imread(fullfile(maskFolder, ...
        [testName '_mask.tif']));

    % Convert to binary masks
    % Convert prediction
    prediction = prediction == 255;

    % Match STEP 72 ground truth processing exactly
    if ndims(groundTruth) == 3
        groundTruth = groundTruth(:,:,1);
    end

    groundTruth = groundTruth > 0;

    % Match STEP 72 ROI processing exactly
    if ndims(roiRGB) == 3
        roiRGB = roiRGB(:,:,1);
    end

    roi = roiRGB > 0;

    % Verify dimensions
    assert(isequal(size(prediction), size(groundTruth)), ...
        'Prediction and ground truth dimensions differ.');

    assert(isequal(size(prediction), size(roi)), ...
        'Prediction and ROI dimensions differ.');

    % Restrict to ROI
    P = prediction & roi;
    G = groundTruth & roi;

    % Pixel-level error masks
    TP_mask = P & G;
    FP_mask = P & ~G & roi;
    FN_mask = ~P & G & roi;
    TN_mask = ~P & ~G & roi;

    % Confusion components
    TP = nnz(TP_mask);
    FP = nnz(FP_mask);
    FN = nnz(FN_mask);
    TN = nnz(TN_mask);

    % Metrics
    Dice(i) = (2*TP) / (2*TP + FP + FN);
    Sensitivity(i) = TP / (TP + FN);
    Specificity(i) = TN / (TN + FP);
    Precision(i) = TP / (TP + FP);
    Accuracy(i) = (TP + TN) / (TP + TN + FP + FN);

    % Store values
    ImageName(i) = testName;
    TP_values(i) = TP;
    FP_values(i) = FP;
    FN_values(i) = FN;
    TN_values(i) = TN;

    % Compare with STEP 72
    rowIndex = find(strcmp(string(savedTable.ImageName), ...
        testName), 1);

    if isempty(rowIndex)
        error('Image %s not found in STEP 72 results.', testName);
    end

    DiceDifference(i) = abs( ...
        savedTable.Dice(rowIndex) - Dice(i));

    % Generate correct RGB error map
    errorMap = zeros([size(roi), 3], 'uint8');

    errorMap(:,:,1) = uint8(FP_mask) * 255; % Red
    errorMap(:,:,2) = uint8(TP_mask) * 255; % Green
    errorMap(:,:,3) = uint8(FN_mask) * 255; % Blue

    % Save error map
    imwrite(errorMap, fullfile(errorFolder, ...
        [testName '_STEP73_Error_Map.png']));

    fprintf('Dice: %.5f | Difference: %.8f\n', ...
        Dice(i), DiceDifference(i));

end

% Create quantitative results table
resultsTable = table(ImageName, TP_values, FP_values, ...
    FN_values, TN_values, Dice, Sensitivity, ...
    Specificity, Precision, Accuracy, DiceDifference);

% Save CSV
writetable(resultsTable, fullfile(step73Folder, ...
    'STEP73_All_Images_Error_Analysis.csv'));

% Display results
fprintf('\n========== ALL IMAGES RESULTS ==========\n');
disp(resultsTable);

% Summary statistics
fprintf('\n========== SUMMARY ==========\n');
fprintf('Mean Dice: %.5f\n', mean(Dice));
fprintf('Mean Sensitivity: %.5f\n', mean(Sensitivity));
fprintf('Mean Specificity: %.5f\n', mean(Specificity));
fprintf('Mean Precision: %.5f\n', mean(Precision));
fprintf('Mean Accuracy: %.5f\n', mean(Accuracy));

fprintf('\nMaximum Dice: %.5f (%s)\n', ...
    max(Dice), ImageName(find(Dice == max(Dice), 1)));

fprintf('Minimum Dice: %.5f (%s)\n', ...
    min(Dice), ImageName(find(Dice == min(Dice), 1)));

fprintf('\nMaximum Dice Difference: %.8f\n', ...
    max(DiceDifference));

fprintf('\nSTEP 73.6 COMPLETED\n');


%% STEP 73.7: VERIFY DICE DIFFERENCES

fprintf('\n========================================\n');
fprintf(' STEP 73.7: DICE DIFFERENCE INVESTIGATION\n');
fprintf('========================================\n');

imagesToCheck = ["11_h"; "12_h"; "13_h"];

for i = 1:length(imagesToCheck)

    name = imagesToCheck(i);

    currentRow = find(resultsTable.ImageName == name, 1);

    savedRow = find(strcmp(string(savedTable.ImageName), ...
        name), 1);

    fprintf('\n----------------------------------------\n');
    fprintf('IMAGE: %s\n', name);

    fprintf('\nSTEP 72 SAVED COUNTS:\n');
    fprintf('TP: %.0f\n', savedTable.TP_values(savedRow));
    fprintf('FP: %.0f\n', savedTable.FP_values(savedRow));
    fprintf('FN: %.0f\n', savedTable.FN_values(savedRow));
    fprintf('TN: %.0f\n', savedTable.TN_values(savedRow));

    fprintf('\nSTEP 73 RECALCULATED COUNTS:\n');
    fprintf('TP: %.0f\n', resultsTable.TP_values(currentRow));
    fprintf('FP: %.0f\n', resultsTable.FP_values(currentRow));
    fprintf('FN: %.0f\n', resultsTable.FN_values(currentRow));
    fprintf('TN: %.0f\n', resultsTable.TN_values(currentRow));

    fprintf('\nDICE COMPARISON:\n');
    fprintf('STEP 72: %.10f\n', savedTable.Dice(savedRow));
    fprintf('STEP 73: %.10f\n', resultsTable.Dice(currentRow));

end

fprintf('\nSTEP 73.7 COMPLETED\n');



