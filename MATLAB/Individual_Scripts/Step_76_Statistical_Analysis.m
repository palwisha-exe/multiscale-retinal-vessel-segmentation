
%% STEP 76.1: STATISTICAL ANALYSIS SETUP

clc;
clear;
close all;

fprintf('\n========================================\n');
fprintf(' STEP 76.1: STATISTICAL ANALYSIS SETUP\n');
fprintf('========================================\n');

% Project directory
projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

% STEP 72 results file
resultsFile = fullfile(projectFolder, ...
    'Results', ...
    'STEP72_Final_Segmentation', ...
    'STEP72_Final_Segmentation_Results.mat');

% STEP 76 output folder
step76Folder = fullfile(projectFolder, ...
    'Results', ...
    'STEP76_Statistical_Analysis');

% Create output folder
if ~exist(step76Folder, 'dir')
    mkdir(step76Folder);
end

% Load final results
if ~isfile(resultsFile)
    error('STEP 72 results file not found.');
end

loadedData = load(resultsFile);

% Extract results table
finalResultsTable = loadedData.finalResultsTable;

% Verify number of images
totalImages = height(finalResultsTable);

fprintf('\nSTEP 72 results loaded successfully.\n');
fprintf('Total Images: %d\n', totalImages);

% Required metrics
metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

% Verify metric availability
for i = 1:length(metricNames)

    if ~ismember(metricNames{i}, ...
            finalResultsTable.Properties.VariableNames)

        error('Required metric missing: %s', metricNames{i});

    end

end

fprintf('\nAll five performance metrics verified.\n');

fprintf('\nOutput folder:\n%s\n', step76Folder);

fprintf('\n========================================\n');
fprintf(' STEP 76.1 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 76.2: DESCRIPTIVE STATISTICAL ANALYSIS

fprintf('\n========================================\n');
fprintf(' STEP 76.2: DESCRIPTIVE STATISTICS\n');
fprintf('========================================\n');

% Metric names
metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

% Initialize statistics
MeanValue = zeros(5,1);
MedianValue = zeros(5,1);
StdValue = zeros(5,1);
Minimum = zeros(5,1);
Maximum = zeros(5,1);
RangeValue = zeros(5,1);

% Calculate statistics for each metric
for i = 1:length(metricNames)

    values = finalResultsTable.(metricNames{i});

    MeanValue(i) = mean(values);
    MedianValue(i) = median(values);
    StdValue(i) = std(values);
    Minimum(i) = min(values);
    Maximum(i) = max(values);
    RangeValue(i) = max(values) - min(values);

end

% Create statistical summary table
statisticalSummary = table( ...
    metricNames', ...
    MeanValue, ...
    MedianValue, ...
    StdValue, ...
    Minimum, ...
    Maximum, ...
    RangeValue, ...
    'VariableNames', { ...
    'Metric', ...
    'Mean', ...
    'Median', ...
    'StandardDeviation', ...
    'Minimum', ...
    'Maximum', ...
    'Range'});

% Display results
fprintf('\nDESCRIPTIVE STATISTICAL SUMMARY:\n\n');

disp(statisticalSummary);

% Save results
outputFile = fullfile(step76Folder, ...
    'STEP76_Descriptive_Statistics.csv');

writetable(statisticalSummary, outputFile);

fprintf('\nStatistical summary saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 76.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 76.3: NORMALITY TESTING

fprintf('\n========================================\n');
fprintf(' STEP 76.3: NORMALITY ANALYSIS\n');
fprintf('========================================\n');

metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

KSTestResult = zeros(5,1);
PValue = zeros(5,1);

for i = 1:length(metricNames)

    values = finalResultsTable.(metricNames{i});

    % Standardize values
    zValues = (values - mean(values)) / std(values);

    % Kolmogorov-Smirnov normality test
    [h, p] = kstest(zValues);

    KSTestResult(i) = h;
    PValue(i) = p;

end

% Create results table
normalityResults = table( ...
    metricNames', ...
    KSTestResult, ...
    PValue, ...
    'VariableNames', ...
    {'Metric', 'RejectNormality', 'PValue'});

fprintf('\nNORMALITY TEST RESULTS:\n\n');

disp(normalityResults);

% Save results
outputFile = fullfile(step76Folder, ...
    'STEP76_Normality_Test_Results.csv');

writetable(normalityResults, outputFile);

fprintf('\nResults saved:\n%s\n', outputFile);

fprintf('\nInterpretation:\n');

for i = 1:5

    if PValue(i) < 0.05
        fprintf('%s: Evidence against normality (p < 0.05).\n', ...
            metricNames{i});
    else
        fprintf('%s: No significant evidence against normality (p >= 0.05).\n', ...
            metricNames{i});
    end

end

fprintf('\n========================================\n');
fprintf(' STEP 76.3 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 76.3B: CORRECTED NORMALITY TEST

fprintf('\n========================================\n');
fprintf(' STEP 76.3B: LILLIEFORS NORMALITY TEST\n');
fprintf('========================================\n');

metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

RejectNormality = zeros(5,1);
PValue = zeros(5,1);

for i = 1:length(metricNames)

    values = finalResultsTable.(metricNames{i});

    % Lilliefors test for normality
    [h, p] = lillietest(values);

    RejectNormality(i) = h;
    PValue(i) = p;

end

% Create corrected results table
correctedNormalityResults = table( ...
    metricNames', ...
    RejectNormality, ...
    PValue, ...
    'VariableNames', ...
    {'Metric', 'RejectNormality', 'PValue'});

fprintf('\nCORRECTED NORMALITY TEST RESULTS:\n\n');

disp(correctedNormalityResults);

% Save corrected results
outputFile = fullfile(step76Folder, ...
    'STEP76_Corrected_Normality_Results.csv');

writetable(correctedNormalityResults, outputFile);

fprintf('\nCorrected results saved:\n%s\n', outputFile);

fprintf('\nInterpretation at significance level 0.05:\n');

for i = 1:5

    if RejectNormality(i) == 1
        fprintf('%s: Reject normality (p < 0.05).\n', ...
            metricNames{i});
    else
        fprintf('%s: No significant evidence against normality (p >= 0.05).\n', ...
            metricNames{i});
    end

end

fprintf('\n========================================\n');
fprintf(' STEP 76.3B COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 76.4: METRIC DISTRIBUTION VISUALIZATION

fprintf('\n========================================\n');
fprintf(' STEP 76.4: DISTRIBUTION VISUALIZATION\n');
fprintf('========================================\n');

metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

fig = figure('Name', 'Metric Distributions', ...
    'Color', 'white', ...
    'Position', [100 100 1400 850]);

for i = 1:5

    values = finalResultsTable.(metricNames{i});

    subplot(2,3,i);

    % Histogram with probability density
    histogram(values, 7, ...
        'Normalization', 'pdf');

    hold on;

    % Normal distribution curve
    x = linspace(min(values), max(values), 200);

    mu = mean(values);
    sigma = std(values);

    y = normpdf(x, mu, sigma);

    plot(x, y, 'LineWidth', 2);

    xlabel('Metric Value');
    ylabel('Probability Density');

    title([metricNames{i}, ' Distribution']);

    grid on;
    box on;

end

sgtitle('Distribution of Segmentation Performance Metrics', ...
    'FontSize', 15, 'FontWeight', 'bold');

% Save figure
outputFile = fullfile(step76Folder, ...
    'STEP76_Metric_Distributions.png');

exportgraphics(fig, outputFile, 'Resolution', 300);

fprintf('\nDistribution figure saved:\n%s\n', outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 76.4 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 76.5: 95% CONFIDENCE INTERVAL ANALYSIS

fprintf('\n========================================\n');
fprintf(' STEP 76.5: 95% CONFIDENCE INTERVALS\n');
fprintf('========================================\n');

metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

sampleSize = height(finalResultsTable);
degreesFreedom = sampleSize - 1;

% 95% two-sided t critical value
tCritical = tinv(0.975, degreesFreedom);

MeanValue = zeros(5,1);
StandardError = zeros(5,1);
LowerCI = zeros(5,1);
UpperCI = zeros(5,1);

for i = 1:length(metricNames)

    values = finalResultsTable.(metricNames{i});

    MeanValue(i) = mean(values);

    StandardError(i) = std(values) / sqrt(sampleSize);

    marginError = tCritical * StandardError(i);

    LowerCI(i) = MeanValue(i) - marginError;

    UpperCI(i) = MeanValue(i) + marginError;

end

% Create confidence interval table
confidenceTable = table( ...
    metricNames', ...
    MeanValue, ...
    StandardError, ...
    LowerCI, ...
    UpperCI, ...
    'VariableNames', ...
    {'Metric', 'Mean', 'StandardError', ...
    'Lower95CI', 'Upper95CI'});

fprintf('\n95%% CONFIDENCE INTERVAL RESULTS:\n\n');

disp(confidenceTable);

% Save results
outputFile = fullfile(step76Folder, ...
    'STEP76_Confidence_Intervals.csv');

writetable(confidenceTable, outputFile);

fprintf('\nConfidence intervals saved:\n%s\n', outputFile);

fprintf('\nSample Size: %d images\n', sampleSize);
fprintf('Degrees of Freedom: %d\n', degreesFreedom);
fprintf('Confidence Level: 95%%\n');

fprintf('\n========================================\n');
fprintf(' STEP 76.5 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 76.6: CONFIDENCE INTERVAL VISUALIZATION

fprintf('\n========================================\n');
fprintf(' STEP 76.6: CONFIDENCE INTERVAL PLOT\n');
fprintf('========================================\n');

% Load values from confidence interval analysis
metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

means = confidenceTable.Mean;

lowerError = means - confidenceTable.Lower95CI;
upperError = confidenceTable.Upper95CI - means;

% Create figure
fig = figure('Name', '95 Percent Confidence Intervals', ...
    'Color', 'white', ...
    'Position', [100 100 1200 650]);

% Plot means with confidence interval error bars
errorbar(1:5, means, lowerError, upperError, ...
    'o', ...
    'LineWidth', 2, ...
    'MarkerSize', 8, ...
    'CapSize', 12);

% Axis formatting
xticks(1:5);
xticklabels(metricNames);

xlim([0.5 5.5]);
ylim([0 1.05]);

xlabel('Performance Metrics');
ylabel('Metric Value');

title('Mean Performance with 95% Confidence Intervals');

grid on;
box on;

set(gca, 'FontSize', 11);

% Save figure
outputFile = fullfile(step76Folder, ...
    'STEP76_Confidence_Interval_Plot.png');

exportgraphics(fig, outputFile, 'Resolution', 300);

fprintf('\nConfidence interval figure saved:\n%s\n', ...
    outputFile);

fprintf('\n========================================\n');
fprintf(' STEP 76.6 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');

%% STEP 76.7: FINAL OUTPUT VERIFICATION

fprintf('\n========================================\n');
fprintf(' STEP 76.7: FINAL OUTPUT VERIFICATION\n');
fprintf('========================================\n');

expectedFiles = {
    'STEP76_Descriptive_Statistics.csv'
    'STEP76_Corrected_Normality_Results.csv'
    'STEP76_Metric_Distributions.png'
    'STEP76_Confidence_Intervals.csv'
    'STEP76_Confidence_Interval_Plot.png'
    };

for i = 1:length(expectedFiles)

    filePath = fullfile(step76Folder, expectedFiles{i});

    if isfile(filePath)
        fileInfo = dir(filePath);

        fprintf('PASS: %s | %.2f KB\n', ...
            expectedFiles{i}, fileInfo.bytes / 1024);
    else
        fprintf('FAIL: %s\n', expectedFiles{i});
    end

end

fprintf('\n========================================\n');
fprintf(' STEP 76.7 VERIFICATION COMPLETED\n');
fprintf('========================================\n');
