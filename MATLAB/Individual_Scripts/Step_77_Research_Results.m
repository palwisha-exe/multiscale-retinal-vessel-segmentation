%% STEP 77.1: RESEARCH RESULTS SETUP

clc;
clear;
close all;

fprintf('\n========================================\n');
fprintf(' STEP 77.1: RESEARCH RESULTS SETUP\n');
fprintf('========================================\n');

% Project folder
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

% Load STEP72 results
step72File = fullfile(projectFolder, ...
    'Results', 'STEP72_Final_Segmentation', ...
    'STEP72_Final_Segmentation_Results.mat');

if ~isfile(step72File)
    error('STEP72 results MAT file not found.');
end

loadedData = load(step72File);

% Verify required variables
requiredVariables = {
    'finalResultsTable'
    'summaryTable'
    'threshold'
    'fiberScales'
    };

for i = 1:length(requiredVariables)

    if ~isfield(loadedData, requiredVariables{i})
        error('Missing variable: %s', requiredVariables{i});
    end

end

% Extract research data
finalResultsTable = loadedData.finalResultsTable;
summaryTable = loadedData.summaryTable;
threshold = loadedData.threshold;
fiberScales = loadedData.fiberScales;

% Create STEP77 output folder
step77Folder = fullfile(projectFolder, ...
    'Results', 'STEP77_Research_Results');

if ~exist(step77Folder, 'dir')
    mkdir(step77Folder);
end

% Display dataset information
fprintf('\nDataset images: %d\n', height(finalResultsTable));

fprintf('Segmentation threshold: %.3f\n', threshold);

fprintf('Number of fiber scales: %d\n', ...
    length(fiberScales));

fprintf('\nAvailable performance metrics:\n');

disp(finalResultsTable.Properties.VariableNames);

fprintf('\nSTEP72 research results loaded successfully.\n');

fprintf('\nOutput folder:\n%s\n', step77Folder);

fprintf('\n========================================\n');
fprintf(' STEP 77.1 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 77.2: OVERALL PERFORMANCE TABLE

fprintf('\n========================================\n');
fprintf(' STEP 77.2: OVERALL PERFORMANCE TABLE\n');
fprintf('========================================\n');

% Define performance metrics
metricNames = {
    'Dice'
    'Sensitivity'
    'Specificity'
    'Precision'
    'Accuracy'
    };

% Calculate statistical values
metricMean = zeros(5,1);
metricStd = zeros(5,1);
metricMin = zeros(5,1);
metricMax = zeros(5,1);

for i = 1:length(metricNames)

    values = finalResultsTable.(metricNames{i});

    metricMean(i) = mean(values);
    metricStd(i) = std(values);
    metricMin(i) = min(values);
    metricMax(i) = max(values);

end

% Create research summary table
researchSummaryTable = table( ...
    metricNames, ...
    metricMean, ...
    metricStd, ...
    metricMin, ...
    metricMax, ...
    'VariableNames', { ...
    'Metric', 'Mean', 'StandardDeviation', ...
    'Minimum', 'Maximum'});

% Display results
fprintf('\nOVERALL PERFORMANCE SUMMARY:\n\n');

disp(researchSummaryTable);

% Export CSV
outputFile = fullfile(step77Folder, ...
    'STEP77_Overall_Performance_Table.csv');

writetable(researchSummaryTable, outputFile);

fprintf('\nResearch performance table saved:\n%s\n', ...
    outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 77.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 77.3: PER-IMAGE PERFORMANCE TABLE

fprintf('\n========================================\n');
fprintf(' STEP 77.3: PER-IMAGE PERFORMANCE TABLE\n');
fprintf('========================================\n');

% Select image name and performance metrics
perImageTable = finalResultsTable(:, {
    'ImageName', ...
    'Dice', ...
    'Sensitivity', ...
    'Specificity', ...
    'Precision', ...
    'Accuracy'
    });

% Display all image results
fprintf('\nINDIVIDUAL IMAGE PERFORMANCE:\n\n');

disp(perImageTable);

% Export CSV
outputFile = fullfile(step77Folder, ...
    'STEP77_Per_Image_Performance_Table.csv');

writetable(perImageTable, outputFile);

fprintf('\nPer-image performance table saved:\n%s\n', ...
    outputFile);

% Verify number of images
fprintf('\nTotal images included: %d\n', ...
    height(perImageTable));

fprintf('\n========================================\n');
fprintf(' STEP 77.3 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 77.4: BEST AND WORST IMAGE ANALYSIS

fprintf('\n========================================\n');
fprintf(' STEP 77.4: IMAGE PERFORMANCE RANKING\n');
fprintf('========================================\n');

% Sort all images by Dice score
rankedImages = sortrows(perImageTable, ...
    'Dice', 'descend');

% Add ranking column
rankValues = (1:height(rankedImages))';

rankedImages = addvars(rankedImages, rankValues, ...
    'Before', 1, ...
    'NewVariableNames', 'Rank');

% Select top 3 and bottom 3
topThreeImages = rankedImages(1:3, :);

bottomThreeImages = rankedImages(end-2:end, :);

% Display results
fprintf('\nTOP 3 PERFORMING IMAGES:\n\n');
disp(topThreeImages);

fprintf('\nBOTTOM 3 PERFORMING IMAGES:\n\n');
disp(bottomThreeImages);

% Export complete ranking
writetable(rankedImages, fullfile(step77Folder, ...
    'STEP77_Image_Performance_Ranking.csv'));

% Export top 3
writetable(topThreeImages, fullfile(step77Folder, ...
    'STEP77_Top_3_Images.csv'));

% Export bottom 3
writetable(bottomThreeImages, fullfile(step77Folder, ...
    'STEP77_Bottom_3_Images.csv'));

fprintf('\nRanking and comparison files exported successfully.\n');

fprintf('\n========================================\n');
fprintf(' STEP 77.4 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 77.5: POOLED CONFUSION MATRIX ANALYSIS

fprintf('\n========================================\n');
fprintf(' STEP 77.5: POOLED CONFUSION MATRIX\n');
fprintf('========================================\n');

% Sum confusion matrix values across all images
totalTP = sum(finalResultsTable.TP_values);
totalFP = sum(finalResultsTable.FP_values);
totalFN = sum(finalResultsTable.FN_values);
totalTN = sum(finalResultsTable.TN_values);

% Calculate pooled metrics
pooledDice = (2 * totalTP) / ...
    (2 * totalTP + totalFP + totalFN);

pooledSensitivity = totalTP / ...
    (totalTP + totalFN);

pooledSpecificity = totalTN / ...
    (totalTN + totalFP);

pooledPrecision = totalTP / ...
    (totalTP + totalFP);

pooledAccuracy = (totalTP + totalTN) / ...
    (totalTP + totalFP + totalFN + totalTN);

% Display confusion matrix counts
fprintf('\nPOOLED CONFUSION MATRIX COUNTS:\n');

fprintf('Total TP: %.0f\n', totalTP);
fprintf('Total FP: %.0f\n', totalFP);
fprintf('Total FN: %.0f\n', totalFN);
fprintf('Total TN: %.0f\n', totalTN);

% Create summary table
pooledMetricNames = {
    'Dice'
    'Sensitivity'
    'Specificity'
    'Precision'
    'Accuracy'
    };

pooledValues = [
    pooledDice
    pooledSensitivity
    pooledSpecificity
    pooledPrecision
    pooledAccuracy
    ];

pooledSummaryTable = table( ...
    pooledMetricNames, pooledValues, ...
    'VariableNames', {'Metric', 'PooledValue'});

fprintf('\nPOOLED PERFORMANCE METRICS:\n\n');

disp(pooledSummaryTable);

% Export confusion matrix summary
confusionTable = table( ...
    totalTP, totalFP, totalFN, totalTN, ...
    'VariableNames', {'TP', 'FP', 'FN', 'TN'});

writetable(confusionTable, fullfile(step77Folder, ...
    'STEP77_Pooled_Confusion_Matrix.csv'));

writetable(pooledSummaryTable, fullfile(step77Folder, ...
    'STEP77_Pooled_Performance_Metrics.csv'));

fprintf('\nPooled confusion matrix files exported.\n');

fprintf('\n========================================\n');
fprintf(' STEP 77.5 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 77.6: IMAGE-WISE VS POOLED COMPARISON

fprintf('\n========================================\n');
fprintf(' STEP 77.6: PERFORMANCE COMPARISON\n');
fprintf('========================================\n');

% Extract image-wise mean and pooled values
imageWiseMean = researchSummaryTable.Mean;
pooledValues = pooledSummaryTable.PooledValue;

% Calculate difference
metricDifference = pooledValues - imageWiseMean;

% Create comparison table
comparisonTable = table( ...
    metricNames, ...
    imageWiseMean, ...
    pooledValues, ...
    metricDifference, ...
    'VariableNames', { ...
    'Metric', ...
    'ImageWiseMean', ...
    'PooledValue', ...
    'Difference'});

% Display comparison
fprintf('\nIMAGE-WISE VS POOLED PERFORMANCE:\n\n');

disp(comparisonTable);

% Export comparison
outputFile = fullfile(step77Folder, ...
    'STEP77_ImageWise_vs_Pooled_Comparison.csv');

writetable(comparisonTable, outputFile);

fprintf('\nComparison table saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 77.6 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 77.7: RESEARCH RESULTS INTERPRETATION

fprintf('\n========================================\n');
fprintf(' STEP 77.7: RESEARCH INTERPRETATION\n');
fprintf('========================================\n');

% Identify strongest and weakest mean metrics
[~, bestMetricIndex] = max(researchSummaryTable.Mean);
[~, worstMetricIndex] = min(researchSummaryTable.Mean);

bestMetric = metricNames{bestMetricIndex};
worstMetric = metricNames{worstMetricIndex};

% Identify best and worst performing images
[bestDice, bestImageIndex] = max(finalResultsTable.Dice);
[worstDice, worstImageIndex] = min(finalResultsTable.Dice);

bestImage = finalResultsTable.ImageName{bestImageIndex};
worstImage = finalResultsTable.ImageName{worstImageIndex};

% Display interpretation
fprintf('\nDATASET SUMMARY:\n');
fprintf('Total images evaluated: %d\n', height(finalResultsTable));

fprintf('\nOVERALL PERFORMANCE:\n');
fprintf('Mean Dice: %.5f\n', researchSummaryTable.Mean(1));
fprintf('Mean Sensitivity: %.5f\n', researchSummaryTable.Mean(2));
fprintf('Mean Specificity: %.5f\n', researchSummaryTable.Mean(3));
fprintf('Mean Precision: %.5f\n', researchSummaryTable.Mean(4));
fprintf('Mean Accuracy: %.5f\n', researchSummaryTable.Mean(5));

fprintf('\nSTRONGEST MEAN METRIC:\n');
fprintf('%s: %.5f\n', bestMetric, ...
    researchSummaryTable.Mean(bestMetricIndex));

fprintf('\nLOWEST MEAN METRIC:\n');
fprintf('%s: %.5f\n', worstMetric, ...
    researchSummaryTable.Mean(worstMetricIndex));

fprintf('\nBEST PERFORMING IMAGE:\n');
fprintf('%s | Dice: %.5f\n', bestImage, bestDice);

fprintf('\nLOWEST PERFORMING IMAGE:\n');
fprintf('%s | Dice: %.5f\n', worstImage, worstDice);

fprintf('\n========================================\n');
fprintf(' STEP 77.7 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');