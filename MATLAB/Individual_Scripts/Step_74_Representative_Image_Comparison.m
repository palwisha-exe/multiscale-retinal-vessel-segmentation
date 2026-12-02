
%% STEP 74.1: PROJECT PATH SETUP AND DATA VERIFICATION

clc;
clear;
close all;

fprintf('\n========================================\n');
fprintf(' STEP 74.1: PROJECT PATH SETUP\n');
fprintf('========================================\n');

% Main project folder
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

% Dataset folders
imageFolder = fullfile(projectFolder, 'Dataset', 'images');
manualFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

% STEP 72 prediction folder
predictionFolder = fullfile(projectFolder, 'Results', ...
    'STEP72_Final_Segmentation', 'Visualizations');

% STEP 73 results folder
step73Folder = fullfile(projectFolder, 'Results', ...
    'STEP73_Final_Error_Analysis');

% Representative image output folder
representativeFolder = fullfile(step73Folder, ...
    '03_Representative_Images');

% Verify folders
requiredFolders = {
    imageFolder
    manualFolder
    maskFolder
    predictionFolder
    step73Folder
    };

for i = 1:length(requiredFolders)

    if ~isfolder(requiredFolders{i})
        error('Required folder not found: %s', requiredFolders{i});
    end

end

% Create output folder if needed
if ~isfolder(representativeFolder)
    mkdir(representativeFolder);
end

fprintf('\nAll required folders verified successfully.\n');

% Representative images
representativeImages = ["03_h"; "09_h"; "06_h"];

fprintf('\nREPRESENTATIVE IMAGE FILE VERIFICATION:\n');

for i = 1:length(representativeImages)

    name = char(representativeImages(i));

    originalFile = fullfile(imageFolder, [name '.jpg']);
    groundTruthFile = fullfile(manualFolder, [name '.tif']);
    roiFile = fullfile(maskFolder, [name '_mask.tif']);

    predictionFile = fullfile(predictionFolder, ...
        [name '_Segmentation_Mask.png']);

    fprintf('\nImage: %s\n', name);

    fprintf('Original Image: %d\n', isfile(originalFile));
    fprintf('Ground Truth: %d\n', isfile(groundTruthFile));
    fprintf('ROI Mask: %d\n', isfile(roiFile));
    fprintf('Prediction: %d\n', isfile(predictionFile));

    assert(isfile(originalFile), 'Original image missing: %s', name);
    assert(isfile(groundTruthFile), 'Ground truth missing: %s', name);
    assert(isfile(roiFile), 'ROI mask missing: %s', name);
    assert(isfile(predictionFile), 'Prediction missing: %s', name);

end

fprintf('\n========================================\n');
fprintf(' STEP 74.1 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 74.2: LOAD AND INSPECT REPRESENTATIVE IMAGES

fprintf('\n========================================\n');
fprintf(' STEP 74.2: IMAGE LOADING AND INSPECTION\n');
fprintf('========================================\n');

% Prepare storage
representativeData = struct();

for i = 1:length(representativeImages)

    name = char(representativeImages(i));

    fprintf('\n----------------------------------------\n');
    fprintf('IMAGE: %s\n', name);
    fprintf('----------------------------------------\n');

    % Load original fundus image
    originalImage = imread(fullfile(imageFolder, ...
        [name '.jpg']));

    % Load ground truth
    groundTruth = imread(fullfile(manualFolder, ...
        [name '.tif']));

    % Load ROI mask
    roiMask = imread(fullfile(maskFolder, ...
        [name '_mask.tif']));

    % Load STEP 72 prediction
    prediction = imread(fullfile(predictionFolder, ...
        [name '_Segmentation_Mask.png']));

    % Convert ground truth to binary
    if ndims(groundTruth) == 3
        groundTruth = groundTruth(:,:,1);
    end

    groundTruth = groundTruth > 0;

    % Convert ROI to binary
    if ndims(roiMask) == 3
        roiMask = roiMask(:,:,1);
    end

    roiMask = roiMask > 0;

    % Convert prediction to binary
    prediction = prediction == 255;

    % Verify dimensions
    assert(isequal(size(groundTruth), size(roiMask)), ...
        'Ground truth and ROI dimensions differ.');

    assert(isequal(size(groundTruth), size(prediction)), ...
        'Ground truth and prediction dimensions differ.');

    assert(isequal(size(originalImage,1), size(groundTruth,1)) && ...
        isequal(size(originalImage,2), size(groundTruth,2)), ...
        'Original image dimensions differ.');

    % Store loaded images
    representativeData(i).ImageName = name;
    representativeData(i).Original = originalImage;
    representativeData(i).GroundTruth = groundTruth;
    representativeData(i).ROI = roiMask;
    representativeData(i).Prediction = prediction;

    % Display dimensions
    fprintf('Original Image Size: %s\n', ...
        mat2str(size(originalImage)));

    fprintf('Ground Truth Size: %s\n', ...
        mat2str(size(groundTruth)));

    fprintf('ROI Size: %s\n', ...
        mat2str(size(roiMask)));

    fprintf('Prediction Size: %s\n', ...
        mat2str(size(prediction)));

    fprintf('All dimensions verified successfully.\n');

end

fprintf('\n========================================\n');
fprintf(' STEP 74.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 74.3: PREPARE SEGMENTATION COMPARISON MASKS

fprintf('\n========================================\n');
fprintf(' STEP 74.3: PREPARE COMPARISON MASKS\n');
fprintf('========================================\n');

for i = 1:length(representativeData)

    name = representativeData(i).ImageName;

    % Retrieve data
    GT = representativeData(i).GroundTruth;
    ROI = representativeData(i).ROI;
    prediction = representativeData(i).Prediction;

    % Restrict ground truth and prediction to ROI
    GT_ROI = GT & ROI;
    Prediction_ROI = prediction & ROI;

    % Calculate pixel-level comparison masks
    TP_mask = Prediction_ROI & GT_ROI;
    FP_mask = Prediction_ROI & ~GT_ROI & ROI;
    FN_mask = ~Prediction_ROI & GT_ROI;
    TN_mask = ~Prediction_ROI & ~GT_ROI & ROI;

    % Store comparison masks
    representativeData(i).GT_ROI = GT_ROI;
    representativeData(i).Prediction_ROI = Prediction_ROI;
    representativeData(i).TP_mask = TP_mask;
    representativeData(i).FP_mask = FP_mask;
    representativeData(i).FN_mask = FN_mask;
    representativeData(i).TN_mask = TN_mask;

    % Display pixel counts
    fprintf('\nIMAGE: %s\n', name);

    fprintf('True Positive: %d\n', nnz(TP_mask));
    fprintf('False Positive: %d\n', nnz(FP_mask));
    fprintf('False Negative: %d\n', nnz(FN_mask));
    fprintf('True Negative: %d\n', nnz(TN_mask));

    % Verify pixel classification
    totalPixels = nnz(ROI);

    classifiedPixels = nnz(TP_mask) + nnz(FP_mask) + ...
        nnz(FN_mask) + nnz(TN_mask);

    fprintf('ROI Pixels: %d\n', totalPixels);
    fprintf('Classified Pixels: %d\n', classifiedPixels);

    assert(totalPixels == classifiedPixels, ...
        'Pixel classification mismatch in %s.', name);

end

fprintf('\n========================================\n');
fprintf(' STEP 74.3 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 74.4: GENERATE SEGMENTATION COMPARISON FIGURES

fprintf('\n========================================\n');
fprintf(' STEP 74.4: COMPARISON FIGURE GENERATION\n');
fprintf('========================================\n');

for i = 1:length(representativeData)

    name = representativeData(i).ImageName;

    fprintf('\nGenerating figure: %s\n', name);

    % Retrieve images
    originalImage = representativeData(i).Original;
    GT = representativeData(i).GT_ROI;
    prediction = representativeData(i).Prediction_ROI;

    TP_mask = representativeData(i).TP_mask;
    FP_mask = representativeData(i).FP_mask;
    FN_mask = representativeData(i).FN_mask;

    % Create RGB error map
    errorMap = zeros([size(GT), 3], 'uint8');

    errorMap(:,:,1) = uint8(FP_mask) * 255;
    errorMap(:,:,2) = uint8(TP_mask) * 255;
    errorMap(:,:,3) = uint8(FN_mask) * 255;

    % Create comparison figure
    fig = figure('Name', ...
        ['Segmentation Comparison - ' name], ...
        'Color', 'white', ...
        'Position', [50 100 1800 550]);

    tiledlayout(1, 4, ...
        'TileSpacing', 'compact', ...
        'Padding', 'compact');

    % Panel 1: Original image
    nexttile;
    imshow(originalImage);
    title('Original Fundus Image');

    % Panel 2: Ground truth
    nexttile;
    imshow(GT);
    title('Ground Truth');

    % Panel 3: Prediction
    nexttile;
    imshow(prediction);
    title('Predicted Segmentation');

    % Panel 4: Error map
    nexttile;
    imshow(errorMap);
    title('Error Map (TP / FP / FN)');

    % Overall title
    sgtitle(['Representative Image: ' name], ...
        'FontSize', 16, ...
        'FontWeight', 'bold');

    % Save high-resolution figure
    outputFile = fullfile(representativeFolder, ...
        [name '_Segmentation_Comparison.png']);

    exportgraphics(fig, outputFile, ...
        'Resolution', 300);

    fprintf('Figure saved: %s\n', outputFile);

end

fprintf('\n========================================\n');
fprintf(' STEP 74.4 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 74.5: VERIFY REPRESENTATIVE COMPARISON FIGURES

fprintf('\n========================================\n');
fprintf(' STEP 74.5: FIGURE OUTPUT VERIFICATION\n');
fprintf('========================================\n');

numberOfImages = length(representativeImages);

ImageName = strings(numberOfImages, 1);
FileName = strings(numberOfImages, 1);
ImageWidth = zeros(numberOfImages, 1);
ImageHeight = zeros(numberOfImages, 1);
FileSize_MB = zeros(numberOfImages, 1);
VerificationStatus = strings(numberOfImages, 1);

for i = 1:numberOfImages

    name = representativeImages(i);

    outputFile = fullfile(representativeFolder, ...
        [char(name) '_Segmentation_Comparison.png']);

    fprintf('\nChecking figure: %s\n', name);

    assert(isfile(outputFile), ...
        'Comparison figure missing: %s', name);

    imageInfo = imfinfo(outputFile);
    fileInfo = dir(outputFile);

    ImageName(i) = name;
    FileName(i) = string(outputFile);
    ImageWidth(i) = imageInfo.Width;
    ImageHeight(i) = imageInfo.Height;
    FileSize_MB(i) = fileInfo.bytes / (1024^2);

    if imageInfo.Width > imageInfo.Height && fileInfo.bytes > 0
        VerificationStatus(i) = "PASS";
    else
        VerificationStatus(i) = "CHECK";
    end

    fprintf('Width: %d pixels\n', imageInfo.Width);
    fprintf('Height: %d pixels\n', imageInfo.Height);
    fprintf('File Size: %.2f MB\n', FileSize_MB(i));
    fprintf('Status: %s\n', VerificationStatus(i));

end

verificationTable = table( ...
    ImageName, ImageWidth, ImageHeight, ...
    FileSize_MB, VerificationStatus);

disp(verificationTable);

verificationFile = fullfile(representativeFolder, ...
    'STEP74_Figure_Verification.csv');

writetable(verificationTable, verificationFile);

fprintf('\nVerification report saved:\n');
fprintf('%s\n', verificationFile);

assert(all(VerificationStatus == "PASS"), ...
    'One or more figures require checking.');

fprintf('\n========================================\n');
fprintf(' STEP 74.5 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 74.6: REPRESENTATIVE IMAGE METRICS COMPARISON

fprintf('\n========================================\n');
fprintf(' STEP 74.6: METRICS COMPARISON\n');
fprintf('========================================\n');

% Load original STEP 72 results
step72MatFile = fullfile(projectFolder, 'Results', ...
    'STEP72_Final_Segmentation', ...
    'STEP72_Final_Segmentation_Results.mat');

assert(isfile(step72MatFile), ...
    'STEP 72 results MAT file not found.');

loadedResults = load(step72MatFile);

finalResultsTable = loadedResults.finalResultsTable;

fprintf('\nSTEP 72 reference results loaded successfully.\n');
fprintf('Total reference images: %d\n', height(finalResultsTable));

% Prepare comparison table
numberOfImages = length(representativeData);

ImageName = strings(numberOfImages, 1);

Calculated_Dice = zeros(numberOfImages, 1);
Reference_Dice = zeros(numberOfImages, 1);
Dice_Difference = zeros(numberOfImages, 1);

Calculated_Sensitivity = zeros(numberOfImages, 1);
Reference_Sensitivity = zeros(numberOfImages, 1);
Sensitivity_Difference = zeros(numberOfImages, 1);

Calculated_Specificity = zeros(numberOfImages, 1);
Reference_Specificity = zeros(numberOfImages, 1);
Specificity_Difference = zeros(numberOfImages, 1);

Calculated_Precision = zeros(numberOfImages, 1);
Reference_Precision = zeros(numberOfImages, 1);
Precision_Difference = zeros(numberOfImages, 1);

Calculated_Accuracy = zeros(numberOfImages, 1);
Reference_Accuracy = zeros(numberOfImages, 1);
Accuracy_Difference = zeros(numberOfImages, 1);

VerificationStatus = strings(numberOfImages, 1);

fprintf('\n========================================\n');
fprintf(' CALCULATING REPRESENTATIVE METRICS\n');
fprintf('========================================\n');

for i = 1:numberOfImages

    name = string(representativeData(i).ImageName);

    % Retrieve masks
    TP = nnz(representativeData(i).TP_mask);
    FP = nnz(representativeData(i).FP_mask);
    FN = nnz(representativeData(i).FN_mask);
    TN = nnz(representativeData(i).TN_mask);

    % Calculate metrics
    dice = (2 * TP) / (2 * TP + FP + FN);

    sensitivity = TP / (TP + FN);

    specificity = TN / (TN + FP);

    precision = TP / (TP + FP);

    accuracy = (TP + TN) / (TP + FP + FN + TN);

    % Find matching STEP 72 reference row
    referenceIndex = find( ...
        string(finalResultsTable.ImageName) == name, 1);

    assert(~isempty(referenceIndex), ...
        'Reference result not found for %s.', name);

    reference = finalResultsTable(referenceIndex, :);

    % Store calculated and reference metrics
    ImageName(i) = name;

    Calculated_Dice(i) = dice;
    Reference_Dice(i) = reference.Dice;
    Dice_Difference(i) = abs(dice - reference.Dice);

    Calculated_Sensitivity(i) = sensitivity;
    Reference_Sensitivity(i) = reference.Sensitivity;
    Sensitivity_Difference(i) = abs(sensitivity - reference.Sensitivity);

    Calculated_Specificity(i) = specificity;
    Reference_Specificity(i) = reference.Specificity;
    Specificity_Difference(i) = abs(specificity - reference.Specificity);

    Calculated_Precision(i) = precision;
    Reference_Precision(i) = reference.Precision;
    Precision_Difference(i) = abs(precision - reference.Precision);

    Calculated_Accuracy(i) = accuracy;
    Reference_Accuracy(i) = reference.Accuracy;
    Accuracy_Difference(i) = abs(accuracy - reference.Accuracy);

    % Verify all metrics
    allDifferences = [ ...
        Dice_Difference(i), ...
        Sensitivity_Difference(i), ...
        Specificity_Difference(i), ...
        Precision_Difference(i), ...
        Accuracy_Difference(i)];

    if all(allDifferences < 1e-10)
        VerificationStatus(i) = "PASS";
    else
        VerificationStatus(i) = "CHECK";
    end

    fprintf('\nImage: %s\n', name);
    fprintf('Calculated Dice: %.10f\n', dice);
    fprintf('Reference Dice:  %.10f\n', reference.Dice);
    fprintf('Dice Difference: %.10f\n', Dice_Difference(i));
    fprintf('Verification: %s\n', VerificationStatus(i));

end

fprintf('\n========================================\n');
fprintf(' STEP 74.6.1 COMPLETED\n');
fprintf('========================================\n');


%% STEP 74.6.2: CREATE AND EXPORT METRICS COMPARISON REPORT

fprintf('\n========================================\n');
fprintf(' STEP 74.6.2: COMPARISON REPORT\n');
fprintf('========================================\n');

metricsComparisonTable = table( ...
    ImageName, ...
    Calculated_Dice, Reference_Dice, Dice_Difference, ...
    Calculated_Sensitivity, Reference_Sensitivity, Sensitivity_Difference, ...
    Calculated_Specificity, Reference_Specificity, Specificity_Difference, ...
    Calculated_Precision, Reference_Precision, Precision_Difference, ...
    Calculated_Accuracy, Reference_Accuracy, Accuracy_Difference, ...
    VerificationStatus);

disp(metricsComparisonTable);

% Export comparison report
comparisonCSV = fullfile(representativeFolder, ...
    'STEP74_Representative_Metrics_Comparison.csv');

writetable(metricsComparisonTable, comparisonCSV);

fprintf('\nMetrics comparison report saved:\n');
fprintf('%s\n', comparisonCSV);

% Verify all representative images
assert(all(VerificationStatus == "PASS"), ...
    'One or more representative images failed verification.');

fprintf('\nAll five metrics verified for all three images.\n');

fprintf('\n========================================\n');
fprintf(' STEP 74.6.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 74.6.2: CREATE AND EXPORT METRICS COMPARISON REPORT

fprintf('\n========================================\n');
fprintf(' STEP 74.6.2: COMPARISON REPORT\n');
fprintf('========================================\n');

metricsComparisonTable = table( ...
    ImageName, ...
    Calculated_Dice, Reference_Dice, Dice_Difference, ...
    Calculated_Sensitivity, Reference_Sensitivity, Sensitivity_Difference, ...
    Calculated_Specificity, Reference_Specificity, Specificity_Difference, ...
    Calculated_Precision, Reference_Precision, Precision_Difference, ...
    Calculated_Accuracy, Reference_Accuracy, Accuracy_Difference, ...
    VerificationStatus);

disp(metricsComparisonTable);

% Export comparison report
comparisonCSV = fullfile(representativeFolder, ...
    'STEP74_Representative_Metrics_Comparison.csv');

writetable(metricsComparisonTable, comparisonCSV);

fprintf('\nMetrics comparison report saved:\n');
fprintf('%s\n', comparisonCSV);

% Verify all representative images
assert(all(VerificationStatus == "PASS"), ...
    'One or more representative images failed verification.');

fprintf('\nAll five metrics verified for all three images.\n');

fprintf('\n========================================\n');
fprintf(' STEP 74.6.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');



