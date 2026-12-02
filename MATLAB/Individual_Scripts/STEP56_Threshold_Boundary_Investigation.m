
clc;
clear;
close all;

%% STEP 56: THRESHOLD BOUNDARY INVESTIGATION

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

inputFile = fullfile(projectFolder, ...
    'Results', 'STEP55_FiberMetric_GT_Analysis', ...
    'STEP55_FiberMetric_Results.mat');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP56_Threshold_Boundary');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 56: THRESHOLD BOUNDARY INVESTIGATION =====\n');

%% 1. LOAD STEP 55 RESULTS

if ~isfile(inputFile)
    error('STEP 55 MAT file not found.');
end

S = load(inputFile);

fiberResponse = S.fiberResponse;
GT = logical(S.GT);
FOV = logical(S.FOV);

savedSegmentation = logical(S.segmentation);

threshold = S.threshold;

fprintf('\nLoaded STEP 55 results successfully.\n');
fprintf('Threshold: %.8f\n', threshold);

%% 2. RECOMPUTE SEGMENTATION

recomputedSegmentation = ...
    (fiberResponse >= threshold) & FOV;

GT_FOV = GT & FOV;

recomputedTP = recomputedSegmentation & GT_FOV;
recomputedFP = recomputedSegmentation & ~GT & FOV;
recomputedFN = ~recomputedSegmentation & GT_FOV;

%% 3. CHECK SEGMENTATION CONSISTENCY

differentPixels = nnz( ...
    savedSegmentation ~= recomputedSegmentation);

fprintf('\n===== SEGMENTATION CONSISTENCY =====\n');

fprintf('Different pixels: %d\n', differentPixels);

if differentPixels == 0
    fprintf('PASS: Saved and recomputed segmentation are identical.\n');
else
    fprintf('WARNING: Segmentation mismatch detected.\n');
end

%% 4. CHECK FN THRESHOLD BOUNDARY

fnValues = fiberResponse(recomputedFN);

fprintf('\n===== FN RESPONSE BOUNDARY =====\n');

fprintf('Total FN pixels: %d\n', numel(fnValues));

if isempty(fnValues)
    error('No FN pixels found.');
end

fprintf('Minimum FN response: %.10f\n', min(fnValues));
fprintf('Maximum FN response: %.10f\n', max(fnValues));

fprintf('FN pixels >= threshold: %d\n', ...
    nnz(fnValues >= threshold));

fprintf('FN pixels exactly equal to threshold: %d\n', ...
    nnz(fnValues == threshold));

%% 5. COUNT FN PIXELS NEAR THRESHOLD

tolerances = [1e-6; 1e-5; 1e-4; 1e-3; 1e-2];

nearBoundaryCount = zeros(numel(tolerances),1);

for k = 1:numel(tolerances)

    nearBoundaryCount(k) = nnz( ...
        fnValues >= (threshold - tolerances(k)) & ...
        fnValues < threshold);

end

boundaryTable = table( ...
    tolerances, ...
    nearBoundaryCount, ...
    'VariableNames', {'ToleranceBelowThreshold', 'FNPixelCount'});

fprintf('\n===== FN PIXELS JUST BELOW THRESHOLD =====\n');

disp(boundaryTable);

%% 6. RESPONSE RANGE DISTRIBUTION

binEdges = [0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8];

binCounts = histcounts(fnValues, binEdges);

binLabels = {
    '0.0 - 0.1'
    '0.1 - 0.2'
    '0.2 - 0.3'
    '0.3 - 0.4'
    '0.4 - 0.5'
    '0.5 - 0.6'
    '0.6 - 0.7'
    '0.7 - 0.8'
    };

rangeTable = table( ...
    binLabels, ...
    binCounts(:), ...
    'VariableNames', {'ResponseRange', 'FNPixelCount'});

fprintf('\n===== FN RESPONSE RANGE DISTRIBUTION =====\n');

disp(rangeTable);

%% 7. CHECK FOV AND GT MASKS

fprintf('\n===== MASK CONSISTENCY =====\n');

fprintf('Total GT pixels: %d\n', nnz(GT));

fprintf('GT pixels inside FOV: %d\n', nnz(GT_FOV));

fprintf('GT pixels outside FOV: %d\n', nnz(GT & ~FOV));

fprintf('Total FOV pixels: %d\n', nnz(FOV));

fprintf('Recomputed TP: %d\n', nnz(recomputedTP));

fprintf('Recomputed FP: %d\n', nnz(recomputedFP));

fprintf('Recomputed FN: %d\n', nnz(recomputedFN));

%% 8. FIGURE 1: FN RESPONSE HISTOGRAM

figure('Name', 'STEP 56 - FN Response Histogram', ...
    'NumberTitle', 'off', 'Color', 'white');

histogram(fnValues, 50);

hold on;

xline(threshold, '--r', 'Threshold 0.80', ...
    'LineWidth', 1.5);

hold off;

xlabel('FiberMetric Response');
ylabel('Number of FN Pixels');

title('False Negative Response Distribution');

grid on;

drawnow;

%% 9. FIGURE 2: PIXELS NEAR THRESHOLD

figure('Name', 'STEP 56 - Boundary Pixel Counts', ...
    'NumberTitle', 'off', 'Color', 'white');

bar(categorical(string(tolerances)), nearBoundaryCount);

xlabel('Tolerance Below Threshold');
ylabel('FN Pixel Count');

title('FN Pixels Near Threshold 0.80');

grid on;

drawnow;

%% 10. SAVE RESULTS

writetable(boundaryTable, fullfile(outputFolder, ...
    'STEP56_Boundary_Analysis.csv'));

writetable(rangeTable, fullfile(outputFolder, ...
    'STEP56_FN_Response_Ranges.csv'));

save(fullfile(outputFolder, ...
    'STEP56_Threshold_Results.mat'), ...
    'threshold', ...
    'differentPixels', ...
    'boundaryTable', ...
    'rangeTable', ...
    'nearBoundaryCount', ...
    'recomputedTP', ...
    'recomputedFP', ...
    'recomputedFN');

fprintf('\n===== STEP 56 FILES SAVED =====\n');

fprintf('1. STEP56_Boundary_Analysis.csv\n');
fprintf('2. STEP56_FN_Response_Ranges.csv\n');
fprintf('3. STEP56_Threshold_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 56 COMPLETED =====\n');
