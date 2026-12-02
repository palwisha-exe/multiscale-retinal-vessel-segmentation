
%% STEP 75.1: PROJECT SETUP AND LOAD FINAL RESULTS

clc;
clear;
close all;

fprintf('\n========================================\n');
fprintf(' STEP 75.1: PROJECT SETUP\n');
fprintf('========================================\n');

% Project directory
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

% STEP 72 results directory
step72Folder = fullfile(projectFolder, 'Results', ...
    'STEP72_Final_Segmentation');

% Output directory for STEP 75
step75Folder = fullfile(projectFolder, 'Results', ...
    'STEP75_Overall_Results_Visualization');

% Create output folder
if ~isfolder(step75Folder)
    mkdir(step75Folder);
end

% Load original STEP 72 results
step72MatFile = fullfile(step72Folder, ...
    'STEP72_Final_Segmentation_Results.mat');

assert(isfile(step72MatFile), ...
    'STEP 72 results MAT file not found.');

loadedResults = load(step72MatFile);

finalResultsTable = loadedResults.finalResultsTable;
summaryTable = loadedResults.summaryTable;

% Verify dataset
assert(height(finalResultsTable) == 15, ...
    'Expected 15 images in the final results.');

requiredMetrics = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

assert(all(ismember(requiredMetrics, ...
    finalResultsTable.Properties.VariableNames)), ...
    'One or more required metrics are missing.');

fprintf('\nSTEP 72 results loaded successfully.\n');

fprintf('Total Images: %d\n', height(finalResultsTable));

fprintf('\nAvailable Metrics:\n');

disp(finalResultsTable(:, requiredMetrics));

fprintf('\nOverall Summary:\n');

disp(summaryTable);

fprintf('\nOutput folder:\n%s\n', step75Folder);

fprintf('\n========================================\n');
fprintf(' STEP 75.1 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 75.2: DICE SCORE DISTRIBUTION ACROSS 15 IMAGES

fprintf('\n========================================\n');
fprintf(' STEP 75.2: DICE SCORE VISUALIZATION\n');
fprintf('========================================\n');

% Extract Dice scores
imageNames = string(finalResultsTable.ImageName);
diceScores = finalResultsTable.Dice;

% Calculate mean and standard deviation
meanDice = mean(diceScores);
stdDice = std(diceScores);

% Create figure
fig = figure('Name', 'Dice Score Distribution', ...
    'Color', 'white', ...
    'Position', [100 100 1200 650]);

bar(diceScores, 0.65);

hold on;

% Mean Dice reference line
yline(meanDice, '--r', ...
    sprintf('Mean Dice = %.5f', meanDice), ...
    'LineWidth', 2, ...
    'FontSize', 11);

% Labels and title
xticks(1:length(imageNames));
xticklabels(imageNames);
xtickangle(45);

xlabel('Retinal Fundus Images', ...
    'FontSize', 12, 'FontWeight', 'bold');

ylabel('Dice Coefficient', ...
    'FontSize', 12, 'FontWeight', 'bold');

title('Dice Score Distribution Across 15 Retinal Images', ...
    'FontSize', 15, 'FontWeight', 'bold');

ylim([0 1]);
grid on;
box on;

set(gca, 'FontSize', 10);

% Add standard deviation information
subtitle(sprintf('Mean = %.5f | Standard Deviation = %.5f', ...
    meanDice, stdDice));

% Save figure
outputFile = fullfile(step75Folder, ...
    'STEP75_Dice_Score_Distribution.png');

exportgraphics(fig, outputFile, 'Resolution', 300);

fprintf('\nMean Dice: %.5f\n', meanDice);
fprintf('Standard Deviation: %.5f\n', stdDice);

fprintf('\nFigure saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 75.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 75.3: SENSITIVITY, SPECIFICITY AND PRECISION

fprintf('\n========================================\n');
fprintf(' STEP 75.3: METRICS COMPARISON\n');
fprintf('========================================\n');

% Extract metrics
sensitivity = finalResultsTable.Sensitivity;
specificity = finalResultsTable.Specificity;
precision = finalResultsTable.Precision;

% Arrange data
metricData = [sensitivity, specificity, precision];

% Create figure
fig = figure('Name', 'Sensitivity Specificity Precision', ...
    'Color', 'white', ...
    'Position', [100 100 1400 650]);

bar(metricData, 'grouped');

% Axis labels
xticks(1:length(imageNames));
xticklabels(imageNames);
xtickangle(45);

xlabel('Retinal Fundus Images', ...
    'FontSize', 12, 'FontWeight', 'bold');

ylabel('Metric Value', ...
    'FontSize', 12, 'FontWeight', 'bold');

title('Sensitivity, Specificity and Precision Across 15 Images', ...
    'FontSize', 15, 'FontWeight', 'bold');

legend({'Sensitivity', 'Specificity', 'Precision'}, ...
    'Location', 'southoutside', ...
    'Orientation', 'horizontal');

ylim([0 1]);
grid on;
box on;

set(gca, 'FontSize', 10);

% Save figure
outputFile = fullfile(step75Folder, ...
    'STEP75_Sensitivity_Specificity_Precision.png');

exportgraphics(fig, outputFile, 'Resolution', 300);

fprintf('\nMean Sensitivity: %.5f\n', mean(sensitivity));
fprintf('Mean Specificity: %.5f\n', mean(specificity));
fprintf('Mean Precision: %.5f\n', mean(precision));

fprintf('\nFigure saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 75.3 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 75.4: ACCURACY DISTRIBUTION ACROSS 15 IMAGES

fprintf('\n========================================\n');
fprintf(' STEP 75.4: ACCURACY VISUALIZATION\n');
fprintf('========================================\n');

% Extract accuracy values
accuracy = finalResultsTable.Accuracy;

% Calculate mean and standard deviation
meanAccuracy = mean(accuracy);
stdAccuracy = std(accuracy);

% Create figure
fig = figure('Name', 'Accuracy Distribution', ...
    'Color', 'white', ...
    'Position', [100 100 1200 650]);

bar(accuracy, 0.65);

hold on;

% Mean accuracy reference line
yline(meanAccuracy, '--r', ...
    sprintf('Mean Accuracy = %.5f', meanAccuracy), ...
    'LineWidth', 2, ...
    'FontSize', 11);

% Axis labels
xticks(1:length(imageNames));
xticklabels(imageNames);
xtickangle(45);

xlabel('Retinal Fundus Images', ...
    'FontSize', 12, 'FontWeight', 'bold');

ylabel('Accuracy', ...
    'FontSize', 12, 'FontWeight', 'bold');

title('Accuracy Distribution Across 15 Retinal Images', ...
    'FontSize', 15, 'FontWeight', 'bold');

ylim([0 1]);
grid on;
box on;

set(gca, 'FontSize', 10);

subtitle(sprintf('Mean = %.5f | Standard Deviation = %.5f', ...
    meanAccuracy, stdAccuracy));

% Save figure
outputFile = fullfile(step75Folder, ...
    'STEP75_Accuracy_Distribution.png');

exportgraphics(fig, outputFile, 'Resolution', 300);

fprintf('\nMean Accuracy: %.5f\n', meanAccuracy);
fprintf('Standard Deviation: %.5f\n', stdAccuracy);

fprintf('\nFigure saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 75.4 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 75.5: OVERALL PERFORMANCE SUMMARY

fprintf('\n========================================\n');
fprintf(' STEP 75.5: OVERALL PERFORMANCE SUMMARY\n');
fprintf('========================================\n');

% Metric names
metricNames = {'Dice', 'Sensitivity', 'Specificity', ...
    'Precision', 'Accuracy'};

% Calculate mean and standard deviation
meanValues = [
    mean(finalResultsTable.Dice)
    mean(finalResultsTable.Sensitivity)
    mean(finalResultsTable.Specificity)
    mean(finalResultsTable.Precision)
    mean(finalResultsTable.Accuracy)
    ];

stdValues = [
    std(finalResultsTable.Dice)
    std(finalResultsTable.Sensitivity)
    std(finalResultsTable.Specificity)
    std(finalResultsTable.Precision)
    std(finalResultsTable.Accuracy)
    ];

% Create figure
fig = figure('Name', 'Overall Performance Summary', ...
    'Color', 'white', ...
    'Position', [100 100 1200 650]);

bar(meanValues, 0.6);

hold on;

% Add standard deviation error bars
errorbar(1:5, meanValues, stdValues, ...
    'k.', 'LineWidth', 1.5, 'CapSize', 12);

% Axis labels
xticks(1:5);
xticklabels(metricNames);

ylabel('Metric Value', ...
    'FontSize', 12, 'FontWeight', 'bold');

xlabel('Performance Metrics', ...
    'FontSize', 12, 'FontWeight', 'bold');

title('Overall Segmentation Performance Across 15 Images', ...
    'FontSize', 15, 'FontWeight', 'bold');

ylim([0 1.05]);

grid on;
box on;

set(gca, 'FontSize', 11);

% Save figure
outputFile = fullfile(step75Folder, ...
    'STEP75_Overall_Performance_Summary.png');

exportgraphics(fig, outputFile, 'Resolution', 300);

% Display results
fprintf('\nOVERALL PERFORMANCE:\n');

for i = 1:5
    fprintf('%s: %.5f +/- %.5f\n', ...
        metricNames{i}, meanValues(i), stdValues(i));
end

fprintf('\nFigure saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 75.5 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 75.6: FINAL FIGURE VERIFICATION

fprintf('\n========================================\n');
fprintf(' STEP 75.6: FINAL FIGURE VERIFICATION\n');
fprintf('========================================\n');

figureNames = {
    'STEP75_Dice_Score_Distribution.png'
    'STEP75_Sensitivity_Specificity_Precision.png'
    'STEP75_Accuracy_Distribution.png'
    'STEP75_Overall_Performance_Summary.png'
    };

for i = 1:length(figureNames)

    figurePath = fullfile(step75Folder, figureNames{i});

    if isfile(figurePath)

        fileInfo = dir(figurePath);
        imageInfo = imfinfo(figurePath);

        fprintf('\nFigure: %s\n', figureNames{i});
        fprintf('Status: PASS\n');
        fprintf('Dimensions: %d x %d pixels\n', ...
            imageInfo.Width, imageInfo.Height);
        fprintf('File Size: %.2f MB\n', ...
            fileInfo.bytes / (1024 * 1024));

    else

        fprintf('\nFigure: %s\n', figureNames{i});
        fprintf('Status: FAILED - File not found\n');

    end
end

fprintf('\n========================================\n');
fprintf(' STEP 75.6 VERIFICATION COMPLETED\n');
fprintf('========================================\n');
