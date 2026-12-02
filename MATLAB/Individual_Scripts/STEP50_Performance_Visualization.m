
clc;
clear;
close all;

%% STEP 50: PERFORMANCE COMPARISON VISUALIZATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

matFile = fullfile(projectFolder, 'Results', ...
    'H_MultiImage_Validation.mat');

outputFolder = fullfile(projectFolder, 'Results', ...
    'STEP50_Performance_Visualization');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 50: PERFORMANCE VISUALIZATION =====\n');

%% 1. LOAD VALIDATION RESULTS

if ~isfile(matFile)
    error('Validation MAT file not found: %s', matFile);
end

S = load(matFile);

validationTable = S.validationTable;

% Exclude development image 01_h
imageNames = string(validationTable.ImageName);
heldOut = imageNames ~= "01_h";

results = validationTable(heldOut, :);

fprintf('\nHeld-out images selected: %d\n', height(results));

%% 2. EXTRACT PERFORMANCE METRICS

diceValues = results.Dice;
sensitivityValues = results.Sensitivity;
specificityValues = results.Specificity;
precisionValues = results.Precision;
accuracyValues = results.Accuracy;

metricNames = {'Dice', 'Sensitivity', 'Specificity', ...
    'Precision', 'Accuracy'};

metricValues = [diceValues, sensitivityValues, ...
    specificityValues, precisionValues, accuracyValues];

meanValues = mean(metricValues, 1);
stdValues = std(metricValues, 0, 1);

%% 3. FIGURE 1: DICE SCORE PER IMAGE

figure('Name', 'Dice Score Per Image', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(diceValues);

hold on;

yline(mean(diceValues), '--r', ...
    sprintf('Mean Dice = %.4f', mean(diceValues)), ...
    'LineWidth', 1.5);

hold off;

xticks(1:height(results));
xticklabels(results.ImageName);
xtickangle(45);

ylim([0 1]);
ylabel('Dice Score');
xlabel('Retinal Images');

title('Dice Score Across 14 Held-Out Images');

grid on;

drawnow;

%% 4. FIGURE 2: ALL PERFORMANCE METRICS

figure('Name', 'Performance Metrics Comparison', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(metricValues, 'grouped');

xticks(1:height(results));
xticklabels(results.ImageName);
xtickangle(45);

ylim([0 1]);

ylabel('Metric Value');
xlabel('Retinal Images');

title('Performance Metrics Across 14 Held-Out Images');

legend(metricNames, 'Location', 'best');

grid on;

drawnow;

%% 5. FIGURE 3: MEAN PERFORMANCE METRICS

figure('Name', 'Mean Performance Metrics', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(meanValues);

hold on;

errorbar(1:length(meanValues), meanValues, stdValues, ...
    'k.', 'LineWidth', 1.5, 'CapSize', 10);

hold off;

xticks(1:length(metricNames));
xticklabels(metricNames);

ylim([0 1]);

ylabel('Mean Metric Value');

title('Mean Performance Across 14 Held-Out Images');

grid on;

drawnow;

%% 6. DISPLAY PERFORMANCE SUMMARY

summaryPerformance = table( ...
    string(metricNames(:)), ...
    meanValues(:), ...
    stdValues(:), ...
    'VariableNames', {'Metric', 'Mean', 'StandardDeviation'});

disp(' ');
disp('===== MEAN PERFORMANCE SUMMARY =====');

disp(summaryPerformance);

%% 7. SAVE SUMMARY TABLE

writetable(summaryPerformance, fullfile(outputFolder, ...
    'STEP50_Performance_Summary.csv'));

fprintf('\nPerformance summary CSV saved successfully.\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 50 COMPLETED =====\n');
