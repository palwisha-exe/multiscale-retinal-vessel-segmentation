
clc;
clear;
close all;

%% STEP 51: STATISTICAL PERFORMANCE ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

matFile = fullfile(projectFolder, 'Results', ...
    'H_MultiImage_Validation.mat');

outputFolder = fullfile(projectFolder, 'Results', ...
    'STEP51_Statistical_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 51: STATISTICAL PERFORMANCE ANALYSIS =====\n');

%% 1. LOAD VALIDATION DATA

if ~isfile(matFile)
    error('Validation MAT file not found: %s', matFile);
end

S = load(matFile);

validationTable = S.validationTable;

% Exclude development image 01_h
imageNames = string(validationTable.ImageName);
heldOut = imageNames ~= "01_h";

results = validationTable(heldOut, :);

fprintf('\nNumber of held-out images: %d\n', height(results));

%% 2. SELECT PERFORMANCE METRICS

metricNames = {'Dice', 'Sensitivity', 'Specificity', ...
    'Precision', 'Accuracy'};

metricValues = [results.Dice, ...
    results.Sensitivity, ...
    results.Specificity, ...
    results.Precision, ...
    results.Accuracy];

%% 3. CALCULATE STATISTICAL MEASURES

meanValues = mean(metricValues, 1);
medianValues = median(metricValues, 1);

stdValues = std(metricValues, 0, 1);

minValues = min(metricValues, [], 1);
maxValues = max(metricValues, [], 1);

rangeValues = maxValues - minValues;

% Coefficient of Variation (%)
cvValues = (stdValues ./ meanValues) * 100;

%% 4. CREATE STATISTICAL SUMMARY TABLE

statisticalSummary = table( ...
    string(metricNames(:)), ...
    meanValues(:), ...
    medianValues(:), ...
    stdValues(:), ...
    minValues(:), ...
    maxValues(:), ...
    rangeValues(:), ...
    cvValues(:), ...
    'VariableNames', { ...
    'Metric', 'Mean', 'Median', 'StandardDeviation', ...
    'Minimum', 'Maximum', 'Range', 'CV_Percent'});

disp(' ');
disp('===== STATISTICAL SUMMARY =====');

disp(statisticalSummary);

%% 5. IDENTIFY BEST AND WORST DICE SCORES

[diceBest, bestIndex] = max(results.Dice);
[diceWorst, worstIndex] = min(results.Dice);

fprintf('\n===== DICE SCORE ANALYSIS =====\n');

fprintf('Best Image: %s\n', ...
    char(string(results.ImageName(bestIndex))));

fprintf('Best Dice Score: %.5f\n', diceBest);

fprintf('\nWorst Image: %s\n', ...
    char(string(results.ImageName(worstIndex))));

fprintf('Worst Dice Score: %.5f\n', diceWorst);

%% 6. SAVE STATISTICAL SUMMARY

summaryFile = fullfile(outputFolder, ...
    'STEP51_Statistical_Summary.csv');

writetable(statisticalSummary, summaryFile);

%% 7. SAVE IMAGE-WISE DICE RANKING

diceRanking = sortrows(results(:, ...
    {'ImageName', 'Dice'}), 'Dice', 'descend');

disp(' ');
disp('===== IMAGE-WISE DICE RANKING =====');

disp(diceRanking);

rankingFile = fullfile(outputFolder, ...
    'STEP51_Dice_Ranking.csv');

writetable(diceRanking, rankingFile);

%% 8. SAVE MATLAB RESULTS

save(fullfile(outputFolder, ...
    'STEP51_Statistical_Results.mat'), ...
    'statisticalSummary', 'diceRanking', ...
    'meanValues', 'medianValues', 'stdValues', ...
    'minValues', 'maxValues', 'rangeValues', ...
    'cvValues', 'bestIndex', 'worstIndex');

fprintf('\n===== OUTPUT FILES SAVED =====\n');

fprintf('1. STEP51_Statistical_Summary.csv\n');
fprintf('2. STEP51_Dice_Ranking.csv\n');
fprintf('3. STEP51_Statistical_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 51 COMPLETED =====\n');
