
%% STEP 78.1: RESEARCH PRESENTATION SETUP

clc;

fprintf('\n========================================\n');
fprintf(' STEP 78.1: RESEARCH PRESENTATION SETUP\n');
fprintf('========================================\n');

% Define project directory
projectRoot = '/MATLAB Drive/Retinal_Vessel_Analysis';

% Define STEP72 source file
step72File = fullfile(projectRoot, ...
    'Results', ...
    'STEP72_Final_Segmentation', ...
    'STEP72_Final_Segmentation_Results.mat');

% Verify source file
if ~isfile(step72File)
    error('STEP72 results file not found.');
end

% Load research results
loadedData = load(step72File);

finalResultsTable = loadedData.finalResultsTable;
summaryTable = loadedData.summaryTable;
threshold = loadedData.threshold;
fiberScales = loadedData.fiberScales;

% Create STEP78 output directories
step78Folder = fullfile(projectRoot, ...
    'Results', 'STEP78_Research_Presentation');

tableFolder = fullfile(step78Folder, 'Tables');
figureFolder = fullfile(step78Folder, 'Figures');

if ~exist(step78Folder, 'dir')
    mkdir(step78Folder);
end

if ~exist(tableFolder, 'dir')
    mkdir(tableFolder);
end

if ~exist(figureFolder, 'dir')
    mkdir(figureFolder);
end

% Verify dataset and metrics
fprintf('\nDATA VERIFICATION:\n');

fprintf('Total images: %d\n', height(finalResultsTable));
fprintf('Segmentation threshold: %.3f\n', threshold);
fprintf('Number of fiber scales: %d\n', numel(fiberScales));

fprintf('\nAvailable evaluation metrics:\n');
disp(finalResultsTable.Properties.VariableNames);

% Verify required metrics
requiredMetrics = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

for i = 1:numel(requiredMetrics)
    if ~ismember(requiredMetrics{i}, ...
            finalResultsTable.Properties.VariableNames)
        error('Missing metric: %s', requiredMetrics{i});
    end
end

fprintf('\nOutput directory:\n%s\n', step78Folder);

fprintf('\n========================================\n');
fprintf(' STEP 78.1 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 78.2: PUBLICATION-READY PERFORMANCE TABLE

fprintf('\n========================================\n');
fprintf(' STEP 78.2: PERFORMANCE TABLE\n');
fprintf('========================================\n');

% Define metric names
metricNames = {'Dice'; 'Sensitivity'; ...
    'Specificity'; 'Precision'; 'Accuracy'};

% Initialize arrays
meanValues = zeros(5,1);
stdValues = zeros(5,1);
minValues = zeros(5,1);
maxValues = zeros(5,1);

% Calculate statistics
for i = 1:numel(metricNames)

    values = finalResultsTable.(metricNames{i});

    meanValues(i) = mean(values);
    stdValues(i) = std(values);
    minValues(i) = min(values);
    maxValues(i) = max(values);

end

% Create Mean ± SD column
meanSD = strings(5,1);

for i = 1:5
    meanSD(i) = sprintf('%.4f ± %.4f', ...
        meanValues(i), stdValues(i));
end

% Create publication table
publicationTable = table( ...
    metricNames, ...
    meanSD, ...
    meanValues, ...
    stdValues, ...
    minValues, ...
    maxValues, ...
    'VariableNames', { ...
    'Metric', ...
    'Mean_Plus_Minus_SD', ...
    'Mean', ...
    'StandardDeviation', ...
    'Minimum', ...
    'Maximum'});

% Display results
fprintf('\nPUBLICATION-READY PERFORMANCE TABLE:\n\n');

disp(publicationTable);

% Export CSV
csvFile = fullfile(tableFolder, ...
    'STEP78_Publication_Performance_Table.csv');

writetable(publicationTable, csvFile);

fprintf('\nPublication table saved:\n%s\n', csvFile);

fprintf('\n========================================\n');
fprintf(' STEP 78.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 78.3: DICE SCORE PUBLICATION FIGURE

fprintf('\n========================================\n');
fprintf(' STEP 78.3: DICE SCORE FIGURE\n');
fprintf('========================================\n');

% Extract image names and Dice scores
imageNames = string(finalResultsTable.ImageName);
diceScores = finalResultsTable.Dice;

% Create figure
fig = figure('Color', 'w', ...
    'Position', [100 100 1200 650]);

% Plot Dice scores
bar(diceScores);

% Configure axes
ax = gca;
ax.XTick = 1:numel(imageNames);
ax.XTickLabel = imageNames;
ax.XTickLabelRotation = 45;

ax.FontSize = 11;
ax.LineWidth = 1;

xlabel('Retinal Fundus Images', ...
    'FontSize', 13, 'FontWeight', 'bold');

ylabel('Dice Similarity Coefficient', ...
    'FontSize', 13, 'FontWeight', 'bold');

title('Image-wise Retinal Vessel Segmentation Performance', ...
    'FontSize', 15, 'FontWeight', 'bold');

ylim([0 1]);
grid on;
box on;

% Add mean Dice reference line
hold on;

meanDice = mean(diceScores);

yline(meanDice, '--r', ...
    sprintf('Mean Dice = %.4f', meanDice), ...
    'LineWidth', 1.5, ...
    'LabelHorizontalAlignment', 'left');

hold off;

% Save high-resolution figure
figureFile = fullfile(figureFolder, ...
    'STEP78_Dice_Score_Distribution.png');

exportgraphics(fig, figureFile, ...
    'Resolution', 300);

fprintf('\nMean Dice: %.5f\n', meanDice);

fprintf('\nFigure saved:\n%s\n', figureFile);

fprintf('\n========================================\n');
fprintf(' STEP 78.3 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');


%% STEP 78.4: COMBINED PERFORMANCE METRICS FIGURE

fprintf('\n========================================\n');
fprintf(' STEP 78.4: COMBINED METRICS FIGURE\n');
fprintf('========================================\n');

% Define metrics
metricNames = {'Dice', 'Sensitivity', ...
    'Specificity', 'Precision', 'Accuracy'};

% Calculate mean values
metricMeans = zeros(1,5);

for i = 1:5
    metricMeans(i) = mean(finalResultsTable.(metricNames{i}));
end

% Calculate standard deviations
metricSD = zeros(1,5);

for i = 1:5
    metricSD(i) = std(finalResultsTable.(metricNames{i}));
end

% Create figure
fig = figure('Color', 'w', ...
    'Position', [100 100 1100 650]);

% Plot mean performance with standard deviation
bar(metricMeans);

hold on;

errorbar(1:5, metricMeans, metricSD, ...
    'k.', 'LineWidth', 1.5, 'CapSize', 10);

hold off;

% Configure axes
ax = gca;
ax.XTick = 1:5;
ax.XTickLabel = metricNames;
ax.FontSize = 12;
ax.LineWidth = 1;

ylabel('Performance Score', ...
    'FontSize', 13, 'FontWeight', 'bold');

xlabel('Evaluation Metrics', ...
    'FontSize', 13, 'FontWeight', 'bold');

title('Overall Retinal Vessel Segmentation Performance', ...
    'FontSize', 15, 'FontWeight', 'bold');

ylim([0 1.08]);
grid on;
box on;

% Save figure
figureFile = fullfile(figureFolder, ...
    'STEP78_Overall_Performance_Metrics.png');

exportgraphics(fig, figureFile, ...
    'Resolution', 300);

fprintf('\nOVERALL PERFORMANCE VALUES:\n');

for i = 1:5
    fprintf('%s: %.5f ± %.5f\n', ...
        metricNames{i}, metricMeans(i), metricSD(i));
end

fprintf('\nFigure saved:\n%s\n', figureFile);

fprintf('\n========================================\n');
fprintf(' STEP 78.4 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');



%% STEP 78.5: REPRESENTATIVE IMAGE COMPARISON

fprintf('\n========================================\n');
fprintf(' STEP 78.5: REPRESENTATIVE COMPARISON\n');
fprintf('========================================\n');

% STEP74 representative image folder
representativeFolder = fullfile(projectRoot, ...
    'Results', ...
    'STEP73_Final_Error_Analysis', ...
    '03_Representative_Images');

% Define representative images
representativeNames = {'03_h', '09_h', '06_h'};

representativeLabels = { ...
    'Lowest Dice: 03_h (0.69935)', ...
    'Intermediate Dice: 09_h (0.73496)', ...
    'Highest Dice: 06_h (0.79435)'};

% Create high-resolution figure
fig = figure('Color', 'w', ...
    'Position', [50 50 2000 1400], ...
    'Renderer', 'painters');

tiledlayout(3, 1, ...
    'TileSpacing', 'loose', ...
    'Padding', 'compact');

% Load and display each comparison
for i = 1:3

    imageFile = fullfile(representativeFolder, ...
        [representativeNames{i}, ...
        '_Segmentation_Comparison.png']);

    if ~isfile(imageFile)
        error('Representative figure not found: %s', imageFile);
    end

    comparisonImage = imread(imageFile);

    nexttile;

    imshow(comparisonImage);

    title(representativeLabels{i}, ...
        'FontSize', 18, ...
        'FontWeight', 'bold', ...
        'FontName', 'Arial', ...
        'Color', 'black');

end

% Overall title
sgtitle('Representative Retinal Vessel Segmentation Results', ...
    'FontSize', 22, ...
    'FontWeight', 'bold', ...
    'FontName', 'Arial', ...
    'Color', 'black');

% Export figure at 600 DPI
figureFile = fullfile(figureFolder, ...
    'STEP78_Representative_Image_Comparison.png');

exportgraphics(fig, figureFile, ...
    'Resolution', 600);

fprintf('\nRepresentative images included:\n');

for i = 1:3
    fprintf('%s\n', representativeLabels{i});
end

fprintf('\nFigure saved:\n%s\n', figureFile);

fprintf('\n========================================\n');
fprintf(' STEP 78.5 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');




%% STEP 78.6: FINAL PUBLICATION FILE VERIFICATION

fprintf('\n========================================\n');
fprintf(' STEP 78.6: FINAL FILE VERIFICATION\n');
fprintf('========================================\n');

% Expected figure files
figureNames = {
    'STEP78_Dice_Score_Distribution.png'
    'STEP78_Overall_Performance_Metrics.png'
    'STEP78_Representative_Image_Comparison.png'
};

% Expected table files
tableNames = {
    'STEP78_Publication_Performance_Table.csv'
};

% Verify figures
fprintf('\nFIGURE VERIFICATION:\n\n');

figureStatus = strings(numel(figureNames),1);

for i = 1:numel(figureNames)

    filePath = fullfile(figureFolder, figureNames{i});

    if isfile(filePath)

        info = imfinfo(filePath);

        fileInfo = dir(filePath);

        figureStatus(i) = "PASS";

        fprintf('PASS: %s\n', figureNames{i});
        fprintf('Dimensions: %d x %d pixels\n', ...
            info.Width, info.Height);
        fprintf('File size: %.2f MB\n\n', ...
            fileInfo.bytes / (1024^2));

    else

        figureStatus(i) = "FAIL";

        fprintf('FAIL: %s\n\n', figureNames{i});

    end

end

% Verify tables
fprintf('\nTABLE VERIFICATION:\n\n');

tableStatus = strings(numel(tableNames),1);

for i = 1:numel(tableNames)

    filePath = fullfile(tableFolder, tableNames{i});

    if isfile(filePath)

        fileInfo = dir(filePath);

        tableStatus(i) = "PASS";

        fprintf('PASS: %s\n', tableNames{i});
        fprintf('File size: %.2f KB\n\n', ...
            fileInfo.bytes / 1024);

    else

        tableStatus(i) = "FAIL";

        fprintf('FAIL: %s\n\n', tableNames{i});

    end

end

% Overall verification
totalPassed = sum(figureStatus == "PASS") + ...
    sum(tableStatus == "PASS");

totalFiles = numel(figureNames) + numel(tableNames);

fprintf('\nFINAL VERIFICATION SUMMARY:\n');
fprintf('Files verified: %d\n', totalFiles);
fprintf('Files passed: %d\n', totalPassed);
fprintf('Files failed: %d\n', totalFiles-totalPassed);

if totalPassed == totalFiles

    fprintf('\nALL PUBLICATION FILES VERIFIED SUCCESSFULLY.\n');

else

    warning('Some publication files require attention.');

end

fprintf('\n========================================\n');
fprintf(' STEP 78.6 COMPLETED\n');
fprintf('========================================\n');

%% STEP 79.1: PUBLICATION TABLE CAPTION

fprintf('\n========================================\n');
fprintf(' STEP 79.1: PUBLICATION TABLE CAPTION\n');
fprintf('========================================\n');

tableCaption = ...
    ['Table 1. Overall performance of the proposed retinal ' ...
    'vessel segmentation method across 15 fundus images. ' ...
    'Results are reported as mean ± standard deviation (SD), ' ...
    'with minimum and maximum values.'];

fprintf('\n%s\n', tableCaption);

fprintf('\n========================================\n');
fprintf(' STEP 79.1 COMPLETED\n');
fprintf('========================================\n');


%% STEP 79.2: PUBLICATION FIGURE CAPTIONS

clc;

fprintf('\n========================================\n');
fprintf(' STEP 79.2: PUBLICATION FIGURE CAPTIONS\n');
fprintf('========================================\n');

% Project directory
projectRoot = '/MATLAB Drive/Retinal_Vessel_Analysis';

% Existing STEP78 figure directory
figureFolder = fullfile(projectRoot, ...
    'Results', 'STEP78_Research_Presentation', 'Figures');

% Manuscript captions
figureNumbers = {
    'Figure 1'
    'Figure 2'
    'Figure 3'
    };

figureCaptions = {
    ['Image-wise Dice similarity coefficient (DSC) values ' ...
    'obtained by the proposed multiscale FiberMetric-based ' ...
    'retinal vessel segmentation method across 15 retinal ' ...
    'fundus images. The dashed horizontal line indicates ' ...
    'the mean Dice score across the evaluated images.']

    ['Overall performance of the proposed retinal vessel ' ...
    'segmentation method in terms of Dice coefficient, ' ...
    'sensitivity, specificity, precision, and accuracy. ' ...
    'Bars represent mean metric values, while error bars ' ...
    'indicate standard deviations across the evaluated images.']

    ['Representative retinal vessel segmentation comparisons ' ...
    'showing images with the lowest, intermediate, and highest ' ...
    'Dice scores among the evaluated cases. These examples ' ...
    'illustrate the segmentation performance of the proposed ' ...
    'method across different retinal fundus images.']
    };

% Expected existing figures
figureFiles = {
    'STEP78_Dice_Score_Distribution.png'
    'STEP78_Overall_Performance_Metrics.png'
    'STEP78_Representative_Image_Comparison.png'
    };

% Verify existing figures
fprintf('\nVERIFYING EXISTING FIGURES:\n\n');

for i = 1:numel(figureFiles)

    filePath = fullfile(figureFolder, figureFiles{i});

    if isfile(filePath)
        fprintf('PASS: %s\n', figureFiles{i});
    else
        error('Figure missing: %s', figureFiles{i});
    end

end

% Display captions
fprintf('\nPUBLICATION FIGURE CAPTIONS:\n\n');

for i = 1:numel(figureNumbers)

    fprintf('%s. %s\n\n', ...
        figureNumbers{i}, figureCaptions{i});

end

% Save captions
captionFile = fullfile(figureFolder, ...
    'STEP79_Publication_Figure_Captions.txt');

fid = fopen(captionFile, 'w');

if fid == -1
    error('Unable to create caption file.');
end

for i = 1:numel(figureNumbers)

    fprintf(fid, '%s. %s\n\n', ...
        figureNumbers{i}, figureCaptions{i});

end

fclose(fid);

fprintf('\nCaption file saved:\n%s\n', captionFile);

fprintf('\n========================================\n');
fprintf(' STEP 79.2 COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');
