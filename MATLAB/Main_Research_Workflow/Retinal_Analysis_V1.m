clc;
clear;
close all;

% Set correct project directory
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

if isfolder(projectFolder)
    cd(projectFolder);
    fprintf('Project folder successfully selected!\n');
    fprintf('Current Folder: %s\n', pwd);
else
    error('Project folder not found. Please check the folder location.');
end

% Dataset folders
imageFolder = fullfile('Dataset','images');
manualFolder = fullfile('Dataset','manual1');
maskFolder = fullfile('Dataset','mask');

%% PROJECT INITIALIZATION AND DATASET PATH FIX

clc;
clear;
close all;

% Project folder
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

% Dataset root folder
datasetRoot = fullfile(projectFolder,'Dataset');

% Verify dataset location
if ~isfolder(datasetRoot)

    error('Dataset folder not found. Please verify projectFolder.');

end

% Define dataset subfolders
imageFolder = fullfile(datasetRoot,'images');
manualFolder = fullfile(datasetRoot,'manual1');
maskFolder = fullfile(datasetRoot,'mask');

% Verify subfolders
assert(isfolder(imageFolder),'Images folder not found.');
assert(isfolder(manualFolder),'Manual folder not found.');
assert(isfolder(maskFolder),'Mask folder not found.');

%% VERIFY REQUIRED FILES

fprintf('\n===== DATASET PATH VERIFICATION =====\n');

fprintf('Project Folder: %s\n',projectFolder);
fprintf('Dataset Folder: %s\n',datasetRoot);

fprintf('\n===== IMAGE FILES =====\n');

imageFiles = dir(imageFolder);
imageFiles = imageFiles(~[imageFiles.isdir]);

for k = 1:length(imageFiles)
    fprintf('%s\n',imageFiles(k).name);
end

fprintf('\n===== REQUIRED FILE CHECK =====\n');

requiredFiles = {
    fullfile(imageFolder,'01_dr.JPG')
    fullfile(imageFolder,'01_h.jpg')
    fullfile(manualFolder,'01_dr.tif')
    fullfile(manualFolder,'01_h.tif')
    fullfile(maskFolder,'01_dr_mask.tif')
    fullfile(maskFolder,'01_h_mask.tif')
    };

for k = 1:length(requiredFiles)

    if isfile(requiredFiles{k})
        fprintf('FOUND: %s\n',requiredFiles{k});
    else
        fprintf('MISSING: %s\n',requiredFiles{k});
    end

end

% STEP 2: Visual Inspection

I = imread(fullfile(imageFolder, '01_dr.JPG'));
M = imread(fullfile(manualFolder, '01_dr.tif'));
K = imread(fullfile(maskFolder, '01_dr_mask.tif'));

figure('Name', 'HRF Dataset Visual Inspection');

subplot(1,3,1);
imshow(I);
title('Original Retinal Image');

subplot(1,3,2);
imshow(M);
title('Manual Ground Truth');

subplot(1,3,3);
imshow(K);
title('FOV Mask');

% STEP 3: Image Preprocessing - Green Channel Extraction

% Extract green channel
greenChannel = I(:,:,2);

% Display original and green channel
figure('Name', 'Green Channel Extraction');

subplot(1,2,1);
imshow(I);
title('Original Retinal Image');

subplot(1,2,2);
imshow(greenChannel);
title('Green Channel');

% Display i§mage information
fprintf('\n===== GREEN CHANNEL INFORMATION =====\n');
fprintf('Original Image Size: %d x %d\n', size(I,1), size(I,2));
fprintf('Green Channel Size: %d x %d\n', ...
    size(greenChannel,1), size(greenChannel,2));

% STEP 4: Contrast Enhancement using CLAHE

enhancedImage = adapthisteq(greenChannel);

figure('Name', 'CLAHE Contrast Enhancement');

subplot(1,2,1);
imshow(greenChannel);
title('Original Green Channel');

subplot(1,2,2);
imshow(enhancedImage);
title('CLAHE Enhanced Image');

fprintf('\n===== CLAHE INFORMATION =====\n');
fprintf('Contrast enhancement completed successfully.\n');

% STEP 5: FOV Mask Application

% Convert RGB mask to grayscale
maskGray = rgb2gray(K);

% Convert mask into binary
binaryMask = imbinarize(maskGray);

% Apply FOV mask
maskedImage = enhancedImage;
maskedImage(~binaryMask) = 0;

% Display results
figure('Name', 'FOV Mask Application');

subplot(1,2,1);
imshow(enhancedImage);
title('CLAHE Enhanced Image');

subplot(1,2,2);
imshow(maskedImage);
title('FOV Masked Image');

fprintf('\nFOV masking completed successfully.\n');


% STEP 6: Retinal Blood Vessel Segmentation

% Adaptive thresholding
vesselBW = imbinarize(enhancedImage, ...
    'adaptive', ...
    'Sensitivity', 0.45, ...
    'ForegroundPolarity', 'dark');

% Apply FOV mask
vesselBW = vesselBW & binaryMask;

% Display segmentation results
figure('Name', 'Retinal Vessel Segmentation');

subplot(1,3,1);
imshow(enhancedImage);
title('CLAHE Enhanced Image');

subplot(1,3,2);
imshow(vesselBW);
title('Segmented Blood Vessels');

subplot(1,3,3);
imshow(M);
title('Manual Ground Truth');

% Display information
fprintf('\n===== VESSEL SEGMENTATION =====\n');
fprintf('Segmentation completed.\n');
fprintf('Image dimensions: %d x %d\n', ...
    size(vesselBW,1), size(vesselBW,2));
fprintf('Detected vessel pixels: %d\n', nnz(vesselBW));


% STEP 7: Ground Truth Preparation

% Check manual ground truth intensity values
fprintf('\n===== GROUND TRUTH ANALYSIS =====\n');

fprintf('Minimum Pixel Value: %d\n', min(M(:)));
fprintf('Maximum Pixel Value: %d\n', max(M(:)));

fprintf('Unique Pixel Values:\n');
disp(unique(M(:)));

% Display manual ground truth
figure('Name', 'Ground Truth Analysis');

subplot(1,2,1);
imshow(M, []);
title('Original Manual Ground Truth');

subplot(1,2,2);
imhist(M);
title('Ground Truth Intensity Histogram');

% Display segmentation comparison
figure('Name', 'Segmentation Comparison');

subplot(1,2,1);
imshow(vesselBW);
title('Our Segmentation');

subplot(1,2,2);
imshow(M, []);
title('Manual Ground Truth');


% STEP 8: Binary Ground Truth Generation

% Convert manual ground truth into binary image
groundTruthBW = imbinarize(M);

% Apply FOV mask to ground truth
groundTruthBW = groundTruthBW & binaryMask;

% Display binary ground truth
figure('Name', 'Binary Ground Truth');

subplot(1,2,1);
imshow(M, []);
title('Original Manual Ground Truth');

subplot(1,2,2);
imshow(groundTruthBW);
title('Binary Ground Truth');

% Pixel information
fprintf('\n===== BINARY GROUND TRUTH =====\n');

fprintf('Ground Truth Vessel Pixels: %d\n', nnz(groundTruthBW));
fprintf('Detected Vessel Pixels: %d\n', nnz(vesselBW));

fprintf('Ground Truth Dimensions: %d x %d\n', ...
    size(groundTruthBW,1), size(groundTruthBW,2));


% STEP 9: Segmentation Performance Evaluation

% Calculate confusion matrix components
TP = sum(vesselBW(:) & groundTruthBW(:));
FP = sum(vesselBW(:) & ~groundTruthBW(:));
TN = sum(~vesselBW(:) & ~groundTruthBW(:));
FN = sum(~vesselBW(:) & groundTruthBW(:));

% Calculate performance metrics
Accuracy = (TP + TN) / (TP + TN + FP + FN);

Sensitivity = TP / (TP + FN);

Specificity = TN / (TN + FP);

Precision = TP / (TP + FP);

Dice = (2 * TP) / (2 * TP + FP + FN);

% Display results
fprintf('\n===== SEGMENTATION PERFORMANCE =====\n');

fprintf('True Positive: %d\n', TP);
fprintf('False Positive: %d\n', FP);
fprintf('True Negative: %d\n', TN);
fprintf('False Negative: %d\n', FN);

fprintf('\n===== PERFORMANCE METRICS =====\n');

fprintf('Accuracy: %.4f (%.2f%%)\n', Accuracy, Accuracy*100);
fprintf('Sensitivity: %.4f (%.2f%%)\n', Sensitivity, Sensitivity*100);
fprintf('Specificity: %.4f (%.2f%%)\n', Specificity, Specificity*100);
fprintf('Precision: %.4f (%.2f%%)\n', Precision, Precision*100);
fprintf('Dice Score: %.4f\n', Dice);


% STEP 10: Segmentation Visualization & Error Analysis

% Create RGB overlay
overlayImage = im2uint8(I);

% Convert detected vessels to red
redChannel = overlayImage(:,:,1);
greenChannel = overlayImage(:,:,2);
blueChannel = overlayImage(:,:,3);

redChannel(vesselBW) = 255;
greenChannel(vesselBW) = 0;
blueChannel(vesselBW) = 0;

overlayImage = cat(3, redChannel, greenChannel, blueChannel);

% Identify classification errors
falsePositiveMap = vesselBW & ~groundTruthBW;
falseNegativeMap = ~vesselBW & groundTruthBW;

% Display results
figure('Name', 'Segmentation Error Analysis');

subplot(2,2,1);
imshow(I);
title('Original Image');

subplot(2,2,2);
imshow(overlayImage);
title('Detected Vessels Overlay');

subplot(2,2,3);
imshow(falsePositiveMap);
title('False Positives');

subplot(2,2,4);
imshow(falseNegativeMap);
title('False Negatives');

fprintf('\n===== ERROR ANALYSIS =====\n');
fprintf('False Positive Pixels: %d\n', nnz(falsePositiveMap));
fprintf('False Negative Pixels: %d\n', nnz(falseNegativeMap));

disp('STEP 10 completed successfully.');


% STEP 11: Segmentation Diagnosis

fprintf('\n===== SEGMENTATION DIAGNOSTICS =====\n');

% Ground truth pixel distribution
fprintf('White pixels in Manual: %d\n', nnz(M == 255));
fprintf('Black pixelqs in Manual: %d\n', nnz(M == 0));

% FOV mask distribution
maskGray = rgb2gray(K);

fprintf('FOV Mask White Pixels: %d\n', nnz(maskGray > 127));
fprintf('FOV Mask Black Pixels: %d\n', nnz(maskGray <= 127));

% Binary mask distribution
fprintf('Binary FOV Pixels: %d\n', nnz(binaryMask));

% Segmentation distribution
fprintf('Detected Vessel Percentage: %.2f%%\n', ...
    100 * nnz(vesselBW) / numel(vesselBW));

fprintf('Ground Truth Vessel Percentage: %.2f%%\n', ...
    100 * nnz(groundTruthBW) / numel(groundTruthBW));

% Visual inspection
figure('Name', 'Segmentation Diagnostics');

subplot(2,2,1);
imshow(M);
title('Manual Ground Truth');

subplot(2,2,2);
imshow(maskGray, []);
title('Original FOV Mask');

subplot(2,2,3);
imshow(binaryMask);
title('Binary FOV Mask');

subplot(2,2,4);
imshow(vesselBW);
title('Current Segmentation');

disp('Diagnostic analysis completed.');


% STEP 12: Adaptive Threshold Optimization

sensitivityValues = [0.05 0.10 0.15 0.20 0.25];

fprintf('\n===== THRESHOLD OPTIMIZATION =====\n');

figure('Name', 'Threshold Sensitivity Comparison');

for k = 1:length(sensitivityValues)

    currentSensitivity = sensitivityValues(k);

    % Adaptive thresholding
    testBW = imbinarize(enhancedImage, ...
        'adaptive', ...
        'Sensitivity', currentSensitivity, ...
        'ForegroundPolarity', 'dark');

    % Apply FOV mask
    testBW = testBW & binaryMask;

    % Calculate confusion matrix
    TP_test = nnz(testBW & groundTruthBW);
    FP_test = nnz(testBW & ~groundTruthBW);
    FN_test = nnz(~testBW & groundTruthBW);

    % Calculate Dice score
    dice_test = (2 * TP_test) / ...
        (2 * TP_test + FP_test + FN_test);

    % Display percentage
    vesselPercentage = 100 * nnz(testBW) / nnz(binaryMask);

    fprintf('\nSensitivity: %.2f\n', currentSensitivity);
    fprintf('Detected Vessel Percentage: %.2f%%\n', vesselPercentage);
    fprintf('Dice Score: %.4f\n', dice_test);

    % Display segmentation
    subplot(2,3,k);
    imshow(testBW);
    title(sprintf('Sensitivity = %.2f', currentSensitivity));

end

% Display manual ground truth
subplot(2,3,6);
imshow(groundTruthBW);
title('Manual Ground Truth');


% STEP 13: Image Intensity Analysis

fprintf('\n===== IMAGE INTENSITY ANALYSIS =====\n');

fprintf('\nGreen Channel:\n');
fprintf('Minimum: %.4f\n', min(greenChannel(:)));
fprintf('Maximum: %.4f\n', max(greenChannel(:)));
fprintf('Mean: %.4f\n', mean(greenChannel(:)));

fprintf('\nCLAHE Enhanced Image:\n');
fprintf('Minimum: %.4f\n', min(enhancedImage(:)));
fprintf('Maximum: %.4f\n', max(enhancedImage(:)));
fprintf('Mean: %.4f\n', mean(enhancedImage(:)));

% Display histograms
figure('Name', 'Intensity Distribution');

subplot(1,2,1);
imhist(greenChannel);
title('Green Channel Histogram');

subplot(1,2,2);
imhist(enhancedImage);
title('CLAHE Histogram');

% Display intensity images
figure('Name', 'Intensity Inspection');

subplot(1,2,1);
imshow(greenChannel, []);
title('Green Channel');

subplot(1,2,2);
imshow(enhancedImage, []);
title('CLAHE Enhanced');


% STEP 14: Foreground Polarity Comparison

sensitivity = 0.15;

% Dark foreground
darkBW = imbinarize(enhancedImage, ...
    'adaptive', ...
    'Sensitivity', sensitivity, ...
    'ForegroundPolarity', 'dark');

darkBW = darkBW & binaryMask;

% Bright foreground
brightBW = imbinarize(enhancedImage, ...
    'adaptive', ...
    'Sensitivity', sensitivity, ...
    'ForegroundPolarity', 'bright');

brightBW = brightBW & binaryMask;

% Calculate Dice scores
darkTP = nnz(darkBW & groundTruthBW);
darkFP = nnz(darkBW & ~groundTruthBW);
darkFN = nnz(~darkBW & groundTruthBW);

darkDice = (2*darkTP) / (2*darkTP + darkFP + darkFN);

brightTP = nnz(brightBW & groundTruthBW);
brightFP = nnz(brightBW & ~groundTruthBW);
brightFN = nnz(~brightBW & groundTruthBW);

brightDice = (2*brightTP) / ...
    (2*brightTP + brightFP + brightFN);

% Display results
fprintf('\n===== POLARITY COMPARISON =====\n');

fprintf('Dark Foreground Pixels: %d\n', nnz(darkBW));
fprintf('Dark Foreground Dice: %.4f\n', darkDice);

fprintf('\nBright Foreground Pixels: %d\n', nnz(brightBW));
fprintf('Bright Foreground Dice: %.4f\n', brightDice);

% Visual comparison
figure('Name', 'Foreground Polarity Comparison');

subplot(1,3,1);
imshow(groundTruthBW);
title('Manual Ground Truth');

subplot(1,3,2);
imshow(darkBW);
title('Dark Foreground');

subplot(1,3,3);
imshow(brightBW);
title('Bright Foreground');


% STEP 15: Original Image Verification

% Reload original files independently
Icheck = imread(fullfile(imageFolder, '01_dr.JPG'));
Mcheck = imread(fullfile(manualFolder, '01_dr.tif'));
Kcheck = imread(fullfile(maskFolder, '01_dr_mask.tif'));

% Extract green channel
Gcheck = Icheck(:,:,2);

% Create FOV binary mask
Fcheck = rgb2gray(Kcheck) > 127;

fprintf('\n===== ORIGINAL IMAGE VERIFICATION =====\n');

fprintf('Image Class: %s\n', class(Icheck));
fprintf('Image Maximum: %d\n', max(Icheck(:)));
fprintf('Green Channel Maximum: %d\n', max(Gcheck(:)));
fprintf('Green Channel Overall Mean: %.2f\n', mean(double(Gcheck(:))));

fprintf('Green Channel Mean Inside FOV: %.2f\n', ...
    mean(double(Gcheck(Fcheck))));

fprintf('Ground Truth White Pixels: %d\n', nnz(Mcheck == 255));

fprintf('FOV Pixels: %d\n', nnz(Fcheck));

% Visual verification
figure('Name', 'Original HRF Verification');

subplot(1,3,1);
imshow(Icheck);
title('Original HRF Image');

subplot(1,3,2);
imshow(Gcheck);
title('Green Channel');

subplot(1,3,3);
imshow(Mcheck);
title('Manual Ground Truth');


% STEP 16: Green Channel Consistency Check

fprintf('\n===== GREEN CHANNEL CONSISTENCY =====\n');

fprintf('Original Green Mean: %.4f\n', ...
    mean(double(Icheck(:,:,2)), 'all'));

fprintf('Current Green Mean: %.4f\n', ...
    mean(double(greenChannel), 'all'));

fprintf('Original Green Maximum: %d\n', ...
    max(Icheck(:,:,2), [], 'all'));

fprintf('Current Green Maximum: %.4f\n', ...
    max(greenChannel(:)));

fprintf('Original and Current Dimensions:\n');
disp(size(Icheck(:,:,2)));
disp(size(greenChannel));

% Compare images
figure('Name', 'Green Channel Consistency');

subplot(1,2,1);
imshow(Icheck(:,:,2));
title('Fresh Original Green Channel');

subplot(1,2,2);
imshow(greenChannel, []);
title('Current Green Channel');


% STEP 17: Correct Green Channel Extraction

% Reload original retinal image
I = imread(fullfile(imageFolder, '01_dr.JPG'));

% Extract actual green channel
greenChannel = I(:,:,2);

% Convert to double for processing
greenChannelDouble = im2double(greenChannel);

% Apply CLAHE
enhancedImage = adapthisteq(greenChannelDouble);

% Display results
figure('Name', 'Corrected Preprocessing');

subplot(1,3,1);
imshow(I);
title('Original RGB Image');

subplot(1,3,2);
imshow(greenChannel);
title('Correct Green Channel');

subplot(1,3,3);
imshow(enhancedImage);
title('Correct CLAHE Image');

% Verify
fprintf('\n===== CORRECTED GREEN CHANNEL =====\n');

fprintf('Green Mean: %.4f\n', mean(greenChannel(:)));
fprintf('Green Maximum: %d\n', max(greenChannel(:)));

fprintf('CLAHE Mean: %.4f\n', mean(enhancedImage(:)));
fprintf('CLAHE Maximum: %.4f\n', max(enhancedImage(:)));


% STEP 18: Segmentation Using Corrected Image

% Load correct FOV mask
K = imread(fullfile(maskFolder, '01_dr_mask.tif'));
binaryMask = rgb2gray(K) > 127;

% Load manual ground truth
M = imread(fullfile(manualFolder, '01_dr.tif'));
groundTruthBW = (M == 255) & binaryMask;

% Adaptive thresholding
vesselBW = imbinarize(enhancedImage, ...
    'adaptive', ...
    'Sensitivity', 0.15, ...
    'ForegroundPolarity', 'dark');

% Apply FOV mask
vesselBW = vesselBW & binaryMask;

% Calculate Dice
TP = nnz(vesselBW & groundTruthBW);
FP = nnz(vesselBW & ~groundTruthBW);
FN = nnz(~vesselBW & groundTruthBW);

Dice = (2*TP)/(2*TP + FP + FN);

fprintf('\n===== CORRECTED SEGMENTATION =====\n');
fprintf('Detected Vessel Pixels: %d\n', nnz(vesselBW));
fprintf('Ground Truth Pixels: %d\n', nnz(groundTruthBW));
fprintf('Dice Score: %.4f\n', Dice);

% Display comparison
figure('Name', 'Corrected Segmentation');

subplot(1,3,1);
imshow(enhancedImage);
title('Corrected CLAHE');

subplot(1,3,2);
imshow(vesselBW);
title('New Vessel Segmentation');

subplot(1,3,3);
imshow(groundTruthBW);
title('Manual Ground Truth');

% STEP 20: Vessel Enhancement Using FiberMetric

% Apply vessel enhancement
vesselEnhanced = fibermetric(enhancedImage, 2:2:10);

% Normalize enhanced image
vesselEnhanced = mat2gray(vesselEnhanced);

% Display results
figure('Name', 'FiberMetric Vessel Enhancement');

subplot(1,3,1);
imshow(enhancedImage);
title('CLAHE Image');

subplot(1,3,2);
imshow(vesselEnhanced, []);
title('FiberMetric Enhancement');

subplot(1,3,3);
imshow(groundTruthBW);
title('Manual Ground Truth');

% Display intensity information
fprintf('\n===== FIBERMETRIC RESULTS =====\n');
fprintf('Minimum: %.4f\n', min(vesselEnhanced(:)));
fprintf('Maximum: %.4f\n', max(vesselEnhanced(:)));
fprintf('Mean: %.4f\n', mean(vesselEnhanced(:)));

% STEP 21: FiberMetric-based Vessel Segmentation

% Apply threshold to enhanced vessel image
thresholdValue = graythresh(vesselEnhanced);

vesselBW_Fiber = imbinarize(vesselEnhanced, thresholdValue);

% Apply FOV mask
vesselBW_Fiber = vesselBW_Fiber & binaryMask;

% Calculate Dice Score
TP = nnz(vesselBW_Fiber & groundTruthBW);
FP = nnz(vesselBW_Fiber & ~groundTruthBW);
FN = nnz(~vesselBW_Fiber & groundTruthBW);

Dice_Fiber = (2 * TP) / (2 * TP + FP + FN);

% Display results
fprintf('\n===== FIBERMETRIC SEGMENTATION =====\n');
fprintf('Threshold: %.4f\n', thresholdValue);
fprintf('Detected Vessel Pixels: %d\n', nnz(vesselBW_Fiber));
fprintf('Ground Truth Pixels: %d\n', nnz(groundTruthBW));
fprintf('True Positives: %d\n', TP);
fprintf('False Positives: %d\n', FP);
fprintf('False Negatives: %d\n', FN);
fprintf('Dice Score: %.4f\n', Dice_Fiber);

% Visual comparison
figure('Name', 'FiberMetric Segmentation');

subplot(1,3,1);
imshow(vesselEnhanced, []);
title('FiberMetric Enhanced');

subplot(1,3,2);
imshow(vesselBW_Fiber);
title('Predicted Vessels');

subplot(1,3,3);
imshow(groundTruthBW);
title('Ground Truth');

% STEP 22: FiberMetric Threshold Optimization

thresholds = 0.10:0.05:0.50;

diceScores = zeros(size(thresholds));
detectedPixels = zeros(size(thresholds));

for i = 1:length(thresholds)

    tempBW = vesselEnhanced > thresholds(i);

    tempBW = tempBW & binaryMask;

    TP = nnz(tempBW & groundTruthBW);
    FP = nnz(tempBW & ~groundTruthBW);
    FN = nnz(~tempBW & groundTruthBW);

    diceScores(i) = (2 * TP) / (2 * TP + FP + FN);

    detectedPixels(i) = nnz(tempBW);

end

% Display results
fprintf('\n===== THRESHOLD OPTIMIZATION =====\n');

for i = 1:length(thresholds)

    fprintf('Threshold: %.2f | Detected: %d | Dice: %.4f\n', ...
        thresholds(i), detectedPixels(i), diceScores(i));

end

% Plot Dice scores
figure;
plot(thresholds, diceScores, '-o', 'LineWidth', 2);
xlabel('Threshold');
ylabel('Dice Score');
title('FiberMetric Threshold Optimization');
grid on;


%% STEP 23: SEGMENTATION DATA DIAGNOSTICS

fprintf('\n===== IMAGE DIAGNOSTICS =====\n');

fprintf('VesselEnhanced range: %.4f to %.4f\n', ...
    min(vesselEnhanced(:)), max(vesselEnhanced(:)));

fprintf('Ground Truth vessel pixels: %d\n', ...
    nnz(groundTruthBW));

fprintf('Binary Mask pixels: %d\n', ...
    nnz(binaryMask));

fprintf('VesselEnhanced dimensions: %s\n', ...
    mat2str(size(vesselEnhanced)));

fprintf('GroundTruth dimensions: %s\n', ...
    mat2str(size(groundTruthBW)));

fprintf('BinaryMask dimensions: %s\n', ...
    mat2str(size(binaryMask)));

%% Display comparison

figure;

subplot(1,3,1);
imshow(vesselEnhanced, []);
title('Enhanced Vessel Image');

subplot(1,3,2);
imshow(groundTruthBW);
title('Ground Truth');

subplot(1,3,3);
imshow(vesselEnhanced > 0.45 & binaryMask);
title('Predicted Segmentation');


%% STEP 24: GROUND TRUTH AND PREDICTION VALIDATION

fprintf('\n===== STEP 24: VALIDATION =====\n');

% Ground truth distribution
fprintf('Ground Truth TRUE pixels: %d\n', nnz(groundTruthBW));
fprintf('Ground Truth FALSE pixels: %d\n', nnz(~groundTruthBW));

% Prediction at best threshold
predictedBW = (vesselEnhanced > 0.45) & binaryMask;

fprintf('Predicted vessel pixels: %d\n', nnz(predictedBW));

% Overlap
TP = nnz(predictedBW & groundTruthBW);
FP = nnz(predictedBW & ~groundTruthBW);
FN = nnz(~predictedBW & groundTruthBW);

fprintf('True Positives: %d\n', TP);
fprintf('False Positives: %d\n', FP);
fprintf('False Negatives: %d\n', FN);

% Dice
diceNormal = (2*TP)/(2*TP+FP+FN);

fprintf('Normal Dice: %.4f\n', diceNormal);

% Test inverted ground truth
invertedGT = ~groundTruthBW & binaryMask;

TP2 = nnz(predictedBW & invertedGT);
FP2 = nnz(predictedBW & ~invertedGT);
FN2 = nnz(~predictedBW & invertedGT);

diceInverted = (2*TP2)/(2*TP2+FP2+FN2);

fprintf('Inverted Ground Truth Dice: %.4f\n', diceInverted);

% Visualization
figure;

subplot(2,2,1);
imshow(groundTruthBW);
title('Original Ground Truth');

subplot(2,2,2);
imshow(~groundTruthBW);
title('Inverted Ground Truth');

subplot(2,2,3);
imshow(predictedBW);
title('Predicted Vessels');

subplot(2,2,4);
imshowpair(groundTruthBW, predictedBW);
title('Ground Truth vs Prediction');


%% STEP 25: GROUND TRUTH POLARITY VERIFICATION

fprintf('\n===== STEP 25: POLARITY VERIFICATION =====\n');

% Restrict both ground truth versions to retinal FOV
GT_normal = groundTruthBW & binaryMask;
GT_inverted = ~groundTruthBW & binaryMask;

% Prediction
prediction = (vesselEnhanced > 0.45) & binaryMask;

% Calculate Dice for normal GT
TP_normal = nnz(prediction & GT_normal);
FP_normal = nnz(prediction & ~GT_normal & binaryMask);
FN_normal = nnz(~prediction & GT_normal);

dice_normal = 2*TP_normal / ...
    (2*TP_normal + FP_normal + FN_normal);

% Calculate Dice for inverted GT
TP_inverted = nnz(prediction & GT_inverted);
FP_inverted = nnz(prediction & ~GT_inverted & binaryMask);
FN_inverted = nnz(~prediction & GT_inverted);

dice_inverted = 2*TP_inverted / ...
    (2*TP_inverted + FP_inverted + FN_inverted);

fprintf('Normal GT Dice: %.4f\n', dice_normal);
fprintf('Inverted GT Dice: %.4f\n', dice_inverted);

fprintf('Normal GT vessel pixels: %d\n', nnz(GT_normal));
fprintf('Inverted GT vessel pixels: %d\n', nnz(GT_inverted));

% Visualization
figure;

subplot(1,3,1);
imshow(groundTruthBW);
title('Original GT');

subplot(1,3,2);
imshow(GT_normal);
title('Normal GT inside FOV');

subplot(1,3,3);
imshow(GT_inverted);
title('Inverted GT inside FOV');



%% STEP 26: COMPARE IMAGE VARIANTS

figure('Name','Image 01 Comparison');

subplot(1,3,1);
imshow(imread(fullfile(imageFolder,'01_dr.JPG')));
title('01 - DR');

subplot(1,3,2);
imshow(imread(fullfile('Dataset','images','01_g.jpg')));
title('01 - G');

subplot(1,3,3);
imshow(imread(fullfile('Dataset','images','01_h.jpg')));
title('01 - H');


%% STEP 27: IMAGE AND GROUND TRUTH COMPARISON

figure('Name','Retinal Image and Ground Truth');

subplot(2,2,1);
imshow(imread(fullfile('Dataset','images','01_dr.JPG')));
title('Original DR');

subplot(2,2,2);
imshow(imread(fullfile('Dataset','images','01_g.jpg')));
title('High Contrast G');

subplot(2,2,3);
imshow(imread(fullfile('Dataset','images','01_h.jpg')));
title('H Image');

subplot(2,2,4);
imshow(groundTruthBW);
title('Manual Ground Truth');


%% STEP 28: VERIFY IMAGE AND ANNOTATION PAIRS

figure('Name','Image and Manual Annotation Comparison');

subplot(3,2,1);
imshow(imread(fullfile('Dataset','images','01_dr.JPG')));
title('01 DR Image');

subplot(3,2,2);
imshow(imread(fullfile('Dataset','manual1','01_dr.tif')));
title('01 DR Ground Truth');

subplot(3,2,3);
imshow(imread(fullfile('Dataset','images','01_g.jpg')));
title('01 G Image');

subplot(3,2,4);
imshow(imread(fullfile('Dataset','manual1','01_g.tif')));
title('01 G Ground Truth');

subplot(3,2,5);
imshow(imread(fullfile('Dataset','images','01_h.jpg')));
title('01 H Image');

subplot(3,2,6);
imshow(imread(fullfile('Dataset','manual1','01_h.tif')));
title('01 H Ground Truth');

figure('Name','H Image Validation');

subplot(1,3,1);
imshow(imread(fullfile('Dataset','images','01_h.jpg')));
title('01 H Image');

subplot(1,3,2);
imshow(imread(fullfile('Dataset','manual1','01_h.tif')));
title('01 H Ground Truth');

subplot(1,3,3);
imshow(vesselEnhanced,[]);
title('Current FiberMetric Enhancement');



%% STEP 30: H DATASET - FRESH VARIABLE VERSION

clear hImage hGroundTruth hMask hDisplay
clear hGroundTruthBW hMaskBW

% Load files
H_original = imread(fullfile('Dataset','images','01_h.jpg'));
H_GT_raw = imread(fullfile('Dataset','manual1','01_h.tif'));
H_FOV_raw = imread(fullfile('Dataset','mask','01_h_mask.tif'));

%% Convert ground truth to 2D

if ndims(H_GT_raw) == 3
    H_GT_raw = H_GT_raw(:,:,1);
end

H_GT = H_GT_raw > 0;

%% Convert mask to 2D

if ndims(H_FOV_raw) == 3
    H_FOV_raw = H_FOV_raw(:,:,1);
end

H_FOV = H_FOV_raw > 0;

%% Diagnostics

fprintf('\n===== H DATASET DIAGNOSTICS =====\n');

fprintf('Original image: %s\n',mat2str(size(H_original)));
fprintf('Ground truth: %s\n',mat2str(size(H_GT)));
fprintf('FOV mask: %s\n',mat2str(size(H_FOV)));

fprintf('GT pixels: %d\n',nnz(H_GT));
fprintf('FOV pixels: %d\n',nnz(H_FOV));

fprintf('GT dimensions: %d\n',ndims(H_GT));
fprintf('FOV dimensions: %d\n',ndims(H_FOV));

%% Display

figure('Name','H Dataset Inspection');

subplot(1,3,1);
imshow(H_original);
title('H Original');

subplot(1,3,2);
imshow(H_GT);
title('H Ground Truth');

subplot(1,3,3);
imshow(H_FOV);
title('H FOV Mask');


%% STEP 31: H GROUND TRUTH VALIDATION

fprintf('\n===== STEP 31: H GROUND TRUTH VALIDATION =====\n');

% Ground truth inside retinal FOV
H_GT_inside = H_GT & H_FOV;

% Ground truth outside retinal FOV
H_GT_outside = H_GT & ~H_FOV;

fprintf('Total GT pixels: %d\n',nnz(H_GT));

fprintf('GT pixels inside FOV: %d\n',nnz(H_GT_inside));

fprintf('GT pixels outside FOV: %d\n',nnz(H_GT_outside));

fprintf('FOV background pixels: %d\n',nnz(H_FOV & ~H_GT));

% Display
figure('Name','H Ground Truth Validation');

subplot(2,2,1);
imshow(H_original);
title('Original H Image');

subplot(2,2,2);
imshow(H_GT);
title('H Ground Truth');

subplot(2,2,3);
imshow(H_FOV);
title('H FOV Mask');

subplot(2,2,4);
imshow(H_GT_inside);
title('Ground Truth Inside FOV');


%% STEP 32: H IMAGE PREPROCESSING AND FIBERMETRIC

fprintf('\n===== STEP 32: H PREPROCESSING =====\n');

% Convert H image to double
H_double = im2double(H_original);

% Extract green channel
H_green = H_double(:,:,2);

% Apply CLAHE
H_CLAHE = adapthisteq(H_green, ...
    'NumTiles',[8 8], ...
    'ClipLimit',0.01);

% Apply FiberMetric
H_fiberResponse = fibermetric(H_CLAHE,2:2:10);

% Normalize response
H_fiberResponse = mat2gray(H_fiberResponse);

% Restrict enhancement to FOV
H_fiberResponse(~H_FOV) = 0;

% Diagnostics
fprintf('Green channel range: %.4f to %.4f\n', ...
    min(H_green(:)),max(H_green(:)));

fprintf('CLAHE range: %.4f to %.4f\n', ...
    min(H_CLAHE(:)),max(H_CLAHE(:)));

fprintf('FiberMetric range: %.4f to %.4f\n', ...
    min(H_fiberResponse(:)),max(H_fiberResponse(:)));

% Display
figure('Name','H FiberMetric Processing');

subplot(2,2,1);
imshow(H_original);
title('Original H Image');

subplot(2,2,2);
imshow(H_green,[]);
title('Green Channel');

subplot(2,2,3);
imshow(H_CLAHE,[]);
title('CLAHE Enhanced');

subplot(2,2,4);
imshow(H_fiberResponse,[]);
title('FiberMetric Response');


%% STEP 33: H FIBERMETRIC THRESHOLD OPTIMIZATION

H_thresholds = 0.10:0.05:0.50;

H_diceScores = zeros(size(H_thresholds));
H_detectedPixels = zeros(size(H_thresholds));

for i = 1:length(H_thresholds)

    H_tempBW = H_fiberResponse > H_thresholds(i);

    H_tempBW = H_tempBW & H_FOV;

    TP = nnz(H_tempBW & H_GT);

    FP = nnz(H_tempBW & ~H_GT & H_FOV);

    FN = nnz(~H_tempBW & H_GT & H_FOV);

    H_diceScores(i) = (2*TP) / ...
        (2*TP + FP + FN);

    H_detectedPixels(i) = nnz(H_tempBW);

end

%% Display Results

fprintf('\n===== H THRESHOLD OPTIMIZATION =====\n');

for i = 1:length(H_thresholds)

    fprintf('Threshold: %.2f | Detected: %d | Dice: %.4f\n', ...
        H_thresholds(i), ...
        H_detectedPixels(i), ...
        H_diceScores(i));

end

%% Find Best Threshold

[H_bestDice,H_bestIndex] = max(H_diceScores);

H_bestThreshold = H_thresholds(H_bestIndex);

fprintf('\n===== BEST H RESULT =====\n');

fprintf('Best Threshold: %.2f\n',H_bestThreshold);

fprintf('Best Dice Score: %.4f\n',H_bestDice);

%% Plot

figure('Name','H Threshold Optimization');

plot(H_thresholds,H_diceScores,'-o','LineWidth',2);

xlabel('Threshold');
ylabel('Dice Score');

title('H FiberMetric Threshold Optimization');

grid on;


%% STEP 34: H SEGMENTATION PERFORMANCE EVALUATION

fprintf('\n===== STEP 34: H SEGMENTATION EVALUATION =====\n');

% Apply best threshold
H_finalPrediction = (H_fiberResponse > H_bestThreshold) & H_FOV;

% Calculate confusion metrics
H_TP = nnz(H_finalPrediction & H_GT);

H_FP = nnz(H_finalPrediction & ~H_GT & H_FOV);

H_FN = nnz(~H_finalPrediction & H_GT & H_FOV);

H_TN = nnz(~H_finalPrediction & ~H_GT & H_FOV);

% Performance metrics
H_Dice = (2*H_TP) / (2*H_TP + H_FP + H_FN);

H_Sensitivity = H_TP / (H_TP + H_FN);

H_Precision = H_TP / (H_TP + H_FP);

H_Specificity = H_TN / (H_TN + H_FP);

H_Accuracy = (H_TP + H_TN) / ...
    (H_TP + H_TN + H_FP + H_FN);

% Display results
fprintf('Best Threshold: %.2f\n', H_bestThreshold);

fprintf('True Positives: %d\n', H_TP);
fprintf('False Positives: %d\n', H_FP);
fprintf('False Negatives: %d\n', H_FN);
fprintf('True Negatives: %d\n', H_TN);

fprintf('\n===== PERFORMANCE METRICS =====\n');

fprintf('Dice Score: %.4f\n', H_Dice);
fprintf('Sensitivity: %.4f\n', H_Sensitivity);
fprintf('Precision: %.4f\n', H_Precision);
fprintf('Specificity: %.4f\n', H_Specificity);
fprintf('Accuracy: %.4f\n', H_Accuracy);

%% Visualization

figure('Name','H Segmentation Evaluation');

subplot(2,2,1);
imshow(H_original);
title('Original H Image');

subplot(2,2,2);
imshow(H_GT);
title('Ground Truth');

subplot(2,2,3);
imshow(H_finalPrediction);
title('FiberMetric Prediction');

subplot(2,2,4);
imshowpair(H_GT & H_FOV,H_finalPrediction);
title('Ground Truth vs Prediction');

%% STEP 35: H GROUND TRUTH ANNOTATION DIAGNOSTICS

fprintf('\n===== STEP 35: H GROUND TRUTH DIAGNOSTICS =====\n');

%% 1. Reload original annotation
H_GT_check = imread(fullfile('Dataset','manual1','01_h.tif'));

% Convert RGB annotation to grayscale if required
if ndims(H_GT_check) == 3
    H_GT_check = H_GT_check(:,:,1);
end

%% 2. Check intensity values
H_uniqueValues = unique(H_GT_check);

fprintf('\nUnique pixel values:\n');
disp(H_uniqueValues');

fprintf('Minimum intensity: %d\n',min(H_GT_check(:)));
fprintf('Maximum intensity: %d\n',max(H_GT_check(:)));

%% 3. Count pixels for each intensity value
fprintf('\n===== PIXEL VALUE DISTRIBUTION =====\n');

for i = 1:length(H_uniqueValues)

    H_valueCount = nnz(H_GT_check == H_uniqueValues(i));

    fprintf('Value %d: %d pixels (%.2f%%)\n', ...
        H_uniqueValues(i), ...
        H_valueCount, ...
        100 * H_valueCount / numel(H_GT_check));

end

%% 4. Compare current binary annotation
H_GT_current = H_GT_check > 0;

fprintf('\n===== CURRENT BINARY ANNOTATION =====\n');
fprintf('Positive pixels: %d\n',nnz(H_GT_current));
fprintf('Negative pixels: %d\n',nnz(~H_GT_current));

%% 5. Visualize annotation
figure('Name','H Ground Truth Pixel Inspection');

subplot(1,3,1);
imshow(H_GT_check,[]);
title('Original GT TIFF');

subplot(1,3,2);
imshow(H_GT_current);
title('Current GT: Value > 0');

subplot(1,3,3);
imhist(H_GT_check);
title('Ground Truth Intensity Histogram');

%% 6. Inspect a smaller region
figure('Name','H Ground Truth Zoom Inspection');

subplot(1,2,1);
imshow(H_original);
xlim([1000 1800]);
ylim([800 1400]);
title('Original H Image - Region');

subplot(1,2,2);
imshow(H_GT_current);
xlim([1000 1800]);
ylim([800 1400]);
title('Ground Truth - Same Region');

 
%% STEP 36: H FIBERMETRIC RESPONSE ANALYSIS

fprintf('\n===== STEP 36: RESPONSE ANALYSIS =====\n');

%% 1. Extract response values

H_vesselResponses = H_fiberResponse(H_GT & H_FOV);
H_backgroundResponses = H_fiberResponse(~H_GT & H_FOV);

%% 2. Calculate statistics

fprintf('\n===== VESSEL RESPONSE =====\n');

fprintf('Mean: %.4f\n',mean(H_vesselResponses));
fprintf('Median: %.4f\n',median(H_vesselResponses));
fprintf('Maximum: %.4f\n',max(H_vesselResponses));
fprintf('Minimum: %.4f\n',min(H_vesselResponses));

fprintf('\n===== BACKGROUND RESPONSE =====\n');

fprintf('Mean: %.4f\n',mean(H_backgroundResponses));
fprintf('Median: %.4f\n',median(H_backgroundResponses));
fprintf('Maximum: %.4f\n',max(H_backgroundResponses));
fprintf('Minimum: %.4f\n',min(H_backgroundResponses));

%% 3. Compare response distributions

figure('Name','H Response Distribution');

histogram(H_vesselResponses,50, ...
    'Normalization','probability');

hold on;

histogram(H_backgroundResponses,50, ...
    'Normalization','probability');

xlabel('FiberMetric Response');
ylabel('Probability');
title('Vessel vs Background Response Distribution');

legend('Vessel Pixels','Background Pixels');
hold off;

%% 4. Display response map

figure('Name','H FiberMetric Response Map');

subplot(1,3,1);
imshow(H_original);
title('Original H Image');

subplot(1,3,2);
imshow(H_GT);
title('Ground Truth');

subplot(1,3,3);
imshow(H_fiberResponse,[]);
title('FiberMetric Response');

%% 5. Calculate response separation

H_responseDifference = ...
    mean(H_vesselResponses) - mean(H_backgroundResponses);

fprintf('\n===== RESPONSE SEPARATION =====\n');
fprintf('Mean response difference: %.4f\n',H_responseDifference);

if H_responseDifference > 0
    fprintf('Vessel response is higher on average.\n');
else
    fprintf('Background response is higher on average.\n');
end

%% STEP 37: H INVERTED FIBERMETRIC EXPERIMENT

fprintf('\n===== STEP 37: INVERTED FIBERMETRIC =====\n');

%% 1. Invert CLAHE enhanced image
H_invertedInput = imcomplement(H_CLAHE);

%% 2. Apply FiberMetric to inverted image
H_invertedResponse = fibermetric(H_invertedInput,2:2:10);

%% 3. Normalize response
H_invertedResponse = mat2gray(H_invertedResponse);

% Remove pixels outside field of view
H_invertedResponse(~H_FOV) = 0;

%% 4. Analyze vessel and background responses

H_invVesselResponses = H_invertedResponse(H_GT & H_FOV);

H_invBackgroundResponses = ...
    H_invertedResponse(~H_GT & H_FOV);

fprintf('\n===== INVERTED VESSEL RESPONSE =====\n');

fprintf('Mean: %.4f\n',mean(H_invVesselResponses));
fprintf('Median: %.4f\n',median(H_invVesselResponses));
fprintf('Maximum: %.4f\n',max(H_invVesselResponses));

fprintf('\n===== INVERTED BACKGROUND RESPONSE =====\n');

fprintf('Mean: %.4f\n',mean(H_invBackgroundResponses));
fprintf('Median: %.4f\n',median(H_invBackgroundResponses));
fprintf('Maximum: %.4f\n',max(H_invBackgroundResponses));

H_invDifference = ...
    mean(H_invVesselResponses) - mean(H_invBackgroundResponses);

fprintf('\nMean response difference: %.4f\n',H_invDifference);

%% 5. Threshold optimization

H_invThresholds = 0.05:0.05:0.80;

H_invDiceScores = zeros(size(H_invThresholds));
H_invDetectedPixels = zeros(size(H_invThresholds));

for i = 1:length(H_invThresholds)

    H_invPrediction = ...
        (H_invertedResponse > H_invThresholds(i)) & H_FOV;

    TP = nnz(H_invPrediction & H_GT);
    FP = nnz(H_invPrediction & ~H_GT & H_FOV);
    FN = nnz(~H_invPrediction & H_GT & H_FOV);

    H_invDiceScores(i) = ...
        (2*TP)/(2*TP + FP + FN);

    H_invDetectedPixels(i) = nnz(H_invPrediction);

    fprintf('Threshold: %.2f | Detected: %d | Dice: %.4f\n', ...
        H_invThresholds(i), ...
        H_invDetectedPixels(i), ...
        H_invDiceScores(i));

end

%% 6. Find best threshold

[H_invBestDice,H_invBestIndex] = max(H_invDiceScores);

H_invBestThreshold = H_invThresholds(H_invBestIndex);

fprintf('\n===== BEST INVERTED RESULT =====\n');

fprintf('Best Threshold: %.2f\n',H_invBestThreshold);
fprintf('Best Dice Score: %.4f\n',H_invBestDice);

%% 7. Visual comparison

figure('Name','H Original vs Inverted FiberMetric');

subplot(2,2,1);
imshow(H_CLAHE,[]);
title('Original CLAHE');

subplot(2,2,2);
imshow(H_invertedInput,[]);
title('Inverted CLAHE');

subplot(2,2,3);
imshow(H_fiberResponse,[]);
title('Original FiberMetric');

subplot(2,2,4);
imshow(H_invertedResponse,[]);
title('Inverted FiberMetric');

%% 8. Plot threshold comparison

figure('Name','H Inverted Threshold Optimization');

plot(H_invThresholds,H_invDiceScores,'-o','LineWidth',1.5);

xlabel('Threshold');
ylabel('Dice Score');
title('Inverted FiberMetric Threshold Optimization');

grid on;
%% STEP 39: FIBERMETRIC SCALE OPTIMIZATION
% H Dataset - Inverted CLAHE

fprintf('\n===== STEP 39: SCALE OPTIMIZATION =====\n');

%% 1. Define scale combinations

H_scaleSets = {
    1:1:5
    2:2:10
    3:2:15
    4:2:20
};

H_scaleNames = {
    '1:1:5'
    '2:2:10'
    '3:2:15'
    '4:2:20'
};

%% 2. Define threshold range

H_scaleThresholds = 0.05:0.05:0.80;

H_scaleBestDice = zeros(length(H_scaleSets),1);
H_scaleBestThreshold = zeros(length(H_scaleSets),1);
H_scaleBestDetected = zeros(length(H_scaleSets),1);

H_scaleResponses = cell(length(H_scaleSets),1);

%% 3. Test each scale combination

for s = 1:length(H_scaleSets)

    fprintf('\nTesting Scale Set: %s\n',H_scaleNames{s});

    % Apply FiberMetric to inverted CLAHE image
    H_tempResponse = fibermetric( ...
        H_invertedInput,H_scaleSets{s});

    % Normalize response
    H_tempResponse = mat2gray(H_tempResponse);

    % Apply FOV
    H_tempResponse(~H_FOV) = 0;

    % Store response
    H_scaleResponses{s} = H_tempResponse;

    H_tempDice = zeros(size(H_scaleThresholds));
    H_tempDetected = zeros(size(H_scaleThresholds));

    %% Evaluate thresholds

    for t = 1:length(H_scaleThresholds)

        H_tempPrediction = ...
            (H_tempResponse > H_scaleThresholds(t)) & H_FOV;

        TP = nnz(H_tempPrediction & H_GT);

        FP = nnz(H_tempPrediction & ~H_GT & H_FOV);

        FN = nnz(~H_tempPrediction & H_GT & H_FOV);

        H_tempDice(t) = ...
            (2*TP)/(2*TP + FP + FN);

        H_tempDetected(t) = nnz(H_tempPrediction);

    end

    %% Find best threshold for current scale

    [H_scaleBestDice(s),H_bestT] = max(H_tempDice);

    H_scaleBestThreshold(s) = H_scaleThresholds(H_bestT);

    H_scaleBestDetected(s) = H_tempDetected(H_bestT);

    fprintf('Best Threshold: %.2f\n',H_scaleBestThreshold(s));

    fprintf('Best Dice: %.4f\n',H_scaleBestDice(s));

    fprintf('Detected Pixels: %d\n',H_scaleBestDetected(s));

end

%% 4. Compare all scale combinations

fprintf('\n===== SCALE COMPARISON RESULTS =====\n');

for s = 1:length(H_scaleSets)

    fprintf('Scale: %s | Threshold: %.2f | Dice: %.4f | Detected: %d\n', ...
        H_scaleNames{s}, ...
        H_scaleBestThreshold(s), ...
        H_scaleBestDice(s), ...
        H_scaleBestDetected(s));

end

%% 5. Identify best scale

[H_overallBestDice,H_overallBestIndex] = max(H_scaleBestDice);

H_overallBestScale = H_scaleSets{H_overallBestIndex};

H_overallBestThreshold = H_scaleBestThreshold(H_overallBestIndex);

H_overallBestResponse = H_scaleResponses{H_overallBestIndex};

H_overallBestPrediction = ...
    (H_overallBestResponse > H_overallBestThreshold) & H_FOV;

fprintf('\n===== BEST SCALE RESULT =====\n');

fprintf('Best Scale Set: %s\n',H_scaleNames{H_overallBestIndex});

fprintf('Best Threshold: %.2f\n',H_overallBestThreshold);

fprintf('Best Dice Score: %.4f\n',H_overallBestDice);

%% 6. Plot scale comparison

figure('Name','FiberMetric Scale Comparison');

bar(H_scaleBestDice);

xticks(1:length(H_scaleNames));

xticklabels(H_scaleNames);

xlabel('FiberMetric Scale Sets');

ylabel('Best Dice Score');

title('Scale Optimization - Inverted FiberMetric');

grid on;

%% 7. Display best segmentation

figure('Name','Best Scale Segmentation');

subplot(1,3,1);
imshow(H_original);
title('Original H Image');

subplot(1,3,2);
imshow(H_GT);
title('Ground Truth');

subplot(1,3,3);
imshow(H_overallBestPrediction);
title('Best Scale Prediction');

%% STEP 40: BEST SEGMENTATION VISUALIZATION

% Best scale configuration
bestScales = 4:2:20;
bestThreshold = 0.80;

% Generate inverted CLAHE input
H_invertedInput = imcomplement(H_CLAHE);

% Apply best FiberMetric scales
H_bestResponse = fibermetric(H_invertedInput, bestScales);

% Normalize response
H_bestResponse = mat2gray(H_bestResponse);

% Apply FOV mask
H_bestResponse(~H_FOV) = 0;

% Generate binary segmentation
H_bestSegmentation = H_bestResponse > bestThreshold;
H_bestSegmentation(~H_FOV) = 0;

% Display results
figure('Name','STEP 40 - Best Segmentation');

subplot(2,2,1);
imshow(H_original);
title('Original H Image');

subplot(2,2,2);
imshow(H_GT);
title('Ground Truth');

subplot(2,2,3);
imshow(H_bestResponse,[]);
title('Best FiberMetric Response');

subplot(2,2,4);
imshow(H_bestSegmentation);
title('Best Segmentation - Dice 0.6512');

fprintf('\n===== STEP 40: VISUALIZATION COMPLETE =====\n');
fprintf('Best Scale: 4:2:20\n');
fprintf('Best Threshold: %.2f\n',bestThreshold);
fprintf('Best Dice: 0.6512\n');
fprintf('Detected Pixels: %d\n',nnz(H_bestSegmentation));


%% STEP 41: BEST SEGMENTATION PERFORMANCE EVALUATION

% Convert masks to logical
GT = logical(H_GT);
Pred = logical(H_bestSegmentation);
FOV = logical(H_FOV);

% Evaluate only inside FOV
GT = GT & FOV;
Pred = Pred & FOV;

% Confusion matrix values
TP = nnz(Pred & GT);
FP = nnz(Pred & ~GT & FOV);
FN = nnz(~Pred & GT & FOV);
TN = nnz(~Pred & ~GT & FOV);

% Performance metrics
Dice = (2*TP)/(2*TP + FP + FN);
Sensitivity = TP/(TP + FN);
Specificity = TN/(TN + FP);
Precision = TP/(TP + FP);
Accuracy = (TP + TN)/(TP + TN + FP + FN);

% Display results
fprintf('\n===== STEP 41: PERFORMANCE EVALUATION =====\n');

fprintf('True Positive: %d\n',TP);
fprintf('False Positive: %d\n',FP);
fprintf('False Negative: %d\n',FN);
fprintf('True Negative: %d\n',TN);

fprintf('\n===== PERFORMANCE METRICS =====\n');
fprintf('Dice Score: %.4f\n',Dice);
fprintf('Sensitivity: %.4f\n',Sensitivity);
fprintf('Specificity: %.4f\n',Specificity);
fprintf('Precision: %.4f\n',Precision);
fprintf('Accuracy: %.4f\n',Accuracy);

fprintf('\n===== STEP 41 COMPLETED =====\n');

%% STEP 42: SAVE BEST EXPERIMENTAL RESULTS

% Create results folder
resultsFolder = fullfile(pwd,'Results');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

% Save segmentation images
imwrite(uint8(H_bestSegmentation)*255, ...
    fullfile(resultsFolder,'H_Best_Segmentation.png'));

imwrite(uint8(H_GT)*255, ...
    fullfile(resultsFolder,'H_Ground_Truth.png'));

% Save response image
imwrite(im2uint8(mat2gray(H_bestResponse)), ...
    fullfile(resultsFolder,'H_FiberMetric_Response.png'));

% Save numerical results
BestResults = table( ...
    4, 20, bestThreshold, Dice, Sensitivity, ...
    Specificity, Precision, Accuracy, TP, FP, FN, TN, ...
    'VariableNames', ...
    {'ScaleStart','ScaleEnd','Threshold','Dice', ...
    'Sensitivity','Specificity','Precision','Accuracy', ...
    'TP','FP','FN','TN'});

writetable(BestResults, ...
    fullfile(resultsFolder,'H_Performance_Results.csv'));

% Save MATLAB workspace variables
save(fullfile(resultsFolder,'H_Experiment_Results.mat'), ...
    'H_original','H_GT','H_FOV', ...
    'H_bestResponse','H_bestSegmentation', ...
    'BestResults');

fprintf('\n===== STEP 42: RESULTS SAVED =====\n');
fprintf('Results Folder: %s\n',resultsFolder);
fprintf('Segmentation, Ground Truth, Response and Metrics saved.\n');


%% STEP 43: MULTI-IMAGE DATASET VERIFICATION

clc;

% Project directory
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';
cd(projectFolder);

% Dataset directories
imageFolder = fullfile(projectFolder,'Dataset','images');
manualFolder = fullfile(projectFolder,'Dataset','manual1');
maskFolder = fullfile(projectFolder,'Dataset','mask');

% Results directory
resultsFolder = fullfile(projectFolder,'Results');

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end

fprintf('\n===== STEP 43: MULTI-IMAGE DATASET VERIFICATION =====\n');

% Find all H images
H_files = dir(fullfile(imageFolder,'*_h.jpg'));

% Initialize result arrays
ImageName = strings(length(H_files),1);
GroundTruthStatus = strings(length(H_files),1);
FOVStatus = strings(length(H_files),1);

% Check corresponding files
for i = 1:length(H_files)

    currentImage = H_files(i).name;

    [~,baseName,~] = fileparts(currentImage);

    GT_file = fullfile(manualFolder,[baseName,'.tif']);
    FOV_file = fullfile(maskFolder,[baseName,'_mask.tif']);

    ImageName(i) = string(currentImage);

    if isfile(GT_file)
        GroundTruthStatus(i) = "FOUND";
    else
        GroundTruthStatus(i) = "MISSING";
    end

    if isfile(FOV_file)
        FOVStatus(i) = "FOUND";
    else
        FOVStatus(i) = "MISSING";
    end

    fprintf('\nImage: %s\n',currentImage);
    fprintf('Ground Truth: %s\n',GroundTruthStatus(i));
    fprintf('FOV Mask: %s\n',FOVStatus(i));

end

% Create verification table
VerificationResults = table( ...
    ImageName,GroundTruthStatus,FOVStatus);

% Display table
disp(' ');
disp('===== COMPLETE DATASET VERIFICATION TABLE =====');
disp(VerificationResults);

% Count available files
TotalImages = length(H_files);
AvailableGT = sum(GroundTruthStatus == "FOUND");
AvailableFOV = sum(FOVStatus == "FOUND");

fprintf('\n===== VERIFICATION SUMMARY =====\n');
fprintf('Total H Images: %d\n',TotalImages);
fprintf('Available Ground Truth: %d\n',AvailableGT);
fprintf('Available FOV Masks: %d\n',AvailableFOV);

% Save verification report
writetable(VerificationResults, ...
    fullfile(resultsFolder,'H_Dataset_Verification.csv'));

fprintf('\nVerification report saved successfully.\n');
fprintf('===== STEP 43 VERIFICATION COMPLETED =====\n');




