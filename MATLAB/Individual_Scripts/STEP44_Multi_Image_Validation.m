
%% STEP 44: MULTI-IMAGE VALIDATION
% Fixed parameters: CLAHE + FiberMetric
% Development image: 01_h
% Held-out validation images: 02_h to 15_h

fprintf('\n========== STEP 44: MULTI-IMAGE VALIDATION ==========\n');

% 1. Set project folders
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
GTFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

resultsFolder = fullfile(projectFolder, 'Results');
segmentationFolder = fullfile(resultsFolder, 'H_Validation_Segmentations');

if ~exist(resultsFolder, 'dir')
    mkdir(resultsFolder);
end

if ~exist(segmentationFolder, 'dir')
    mkdir(segmentationFolder);
end

% 2. Fixed processing parameters
scales = 4:2:20;
threshold = 0.80;

numImages = 15;

% 3. Initialize metric arrays
ImageName = strings(numImages, 1);

Dice = zeros(numImages, 1);
Sensitivity = zeros(numImages, 1);
Specificity = zeros(numImages, 1);
Precision = zeros(numImages, 1);
Accuracy = zeros(numImages, 1);

TP_values = zeros(numImages, 1);
FP_values = zeros(numImages, 1);
FN_values = zeros(numImages, 1);
TN_values = zeros(numImages, 1);

% 4. Process all 15 images
for k = 1:numImages

    imageID = sprintf('%02d_h', k);

    imagePath = fullfile(imageFolder, [imageID '.jpg']);
    GTPath = fullfile(GTFolder, [imageID '.tif']);
    maskPath = fullfile(maskFolder, [imageID '_mask.tif']);

    fprintf('\nProcessing image: %s\n', imageID);

    % Check files
    if ~isfile(imagePath) || ~isfile(GTPath) || ~isfile(maskPath)
        error('Required file missing for image %s.', imageID);
    end

    % Read original image
    I = imread(imagePath);

    % Convert to double
    I_double = im2double(I);

    % Extract green channel
    greenChannel = I_double(:,:,2);

    % CLAHE enhancement
    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    % Invert enhanced image
    invertedInput = imcomplement(enhancedImage);

    % FiberMetric
    response = fibermetric(invertedInput, scales);

    % Normalize response
    response = mat2gray(response);

    % Read ground truth
    GT_raw = imread(GTPath);

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    GT = GT_raw > 0;

    % Read field of view mask
    FOV_raw = imread(maskPath);

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    FOV = FOV_raw > 0;

    % Check image dimensions
    if ~isequal(size(response), size(GT), size(FOV))
        error('Image dimensions do not match for %s.', imageID);
    end

    % Restrict response to field of view
    response(~FOV) = 0;

    % Apply fixed threshold
    prediction = response > threshold;

    % Restrict prediction to field of view
    prediction(~FOV) = 0;

    % Restrict ground truth to field of view
    GT(~FOV) = 0;

    % Calculate confusion matrix values
    TP = sum(prediction(:) & GT(:));
    FP = sum(prediction(:) & ~GT(:) & FOV(:));
    FN = sum(~prediction(:) & GT(:));
    TN = sum(~prediction(:) & ~GT(:) & FOV(:));

    % Calculate performance metrics
    DiceScore = (2 * TP) / (2 * TP + FP + FN);

    SensitivityScore = TP / (TP + FN);

    SpecificityScore = TN / (TN + FP);

    PrecisionScore = TP / (TP + FP);

    AccuracyScore = (TP + TN) / (TP + TN + FP + FN);

    % Store results
    ImageName(k) = imageID;

    Dice(k) = DiceScore;
    Sensitivity(k) = SensitivityScore;
    Specificity(k) = SpecificityScore;
    Precision(k) = PrecisionScore;
    Accuracy(k) = AccuracyScore;

    TP_values(k) = TP;
    FP_values(k) = FP;
    FN_values(k) = FN;
    TN_values(k) = TN;

    % Save segmentation image
    outputPath = fullfile(segmentationFolder, ...
        [imageID '_Segmentation.png']);

    imwrite(uint8(prediction) * 255, outputPath);

    % Display current image metrics
    fprintf('Dice: %.4f\n', DiceScore);
    fprintf('Sensitivity: %.4f\n', SensitivityScore);
    fprintf('Specificity: %.4f\n', SpecificityScore);
    fprintf('Precision: %.4f\n', PrecisionScore);
    fprintf('Accuracy: %.4f\n', AccuracyScore);

end

% 5. Create results table
validationTable = table( ...
    ImageName, TP_values, FP_values, FN_values, TN_values, ...
    Dice, Sensitivity, Specificity, Precision, Accuracy);

% Display all image results
fprintf('\n========== ALL IMAGE RESULTS ==========\n');
disp(validationTable);

% 6. Calculate held-out validation statistics
% 01_h is the development image.
% Only 02_h to 15_h are included in validation summary.

heldOutDice = Dice(2:end);
heldOutSensitivity = Sensitivity(2:end);
heldOutSpecificity = Specificity(2:end);
heldOutPrecision = Precision(2:end);
heldOutAccuracy = Accuracy(2:end);

Metric = ["Dice"; "Sensitivity"; "Specificity"; ...
          "Precision"; "Accuracy"];

Mean = [ ...
    mean(heldOutDice, 'omitnan'); ...
    mean(heldOutSensitivity, 'omitnan'); ...
    mean(heldOutSpecificity, 'omitnan'); ...
    mean(heldOutPrecision, 'omitnan'); ...
    mean(heldOutAccuracy, 'omitnan')];

StandardDeviation = [ ...
    std(heldOutDice, 'omitnan'); ...
    std(heldOutSensitivity, 'omitnan'); ...
    std(heldOutSpecificity, 'omitnan'); ...
    std(heldOutPrecision, 'omitnan'); ...
    std(heldOutAccuracy, 'omitnan')];

summaryTable = table(Metric, Mean, StandardDeviation);

% 7. Display validation summary
fprintf('\n========== HELD-OUT VALIDATION SUMMARY ==========\n');
fprintf('Development image: 01_h\n');
fprintf('Held-out validation images: 02_h to 15_h\n');
fprintf('Fixed threshold: %.2f\n', threshold);

disp(summaryTable);

% 8. Save CSV files
writetable(validationTable, ...
    fullfile(resultsFolder, 'H_MultiImage_Validation.csv'));

writetable(summaryTable, ...
    fullfile(resultsFolder, 'H_Validation_Summary.csv'));

% 9. Save MATLAB results
save(fullfile(resultsFolder, 'H_MultiImage_Validation.mat'), ...
    'validationTable', 'summaryTable', 'scales', 'threshold');

fprintf('\nAll 15 images processed successfully.\n');
fprintf('Validation results saved in Results folder.\n');

fprintf('\n========== STEP 44 COMPLETED ==========\n');
