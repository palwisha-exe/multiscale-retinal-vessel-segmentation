
clc;
clear;
close all;

%% STEP 48: SAVED VALIDATION CHECK

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';
resultsFolder = fullfile(projectFolder, 'Results');

matFile = fullfile(resultsFolder, ...
    'H_MultiImage_Validation.mat');

fprintf('\n===== STEP 48: SAVED VALIDATION CHECK =====\n');

%% 1. Load original STEP 44 results

if isfile(matFile)

    S = load(matFile);

    fprintf('\n--- ORIGINAL STEP 44 PARAMETERS ---\n');

    fprintf('FiberMetric Scales:\n');
    disp(S.scales);

    fprintf('Fixed Threshold:\n');
    disp(S.threshold);

    fprintf('\n--- ORIGINAL STEP 44 SELECTED RESULTS ---\n');

    % Access saved validation table
    ValidationResults = S.validationTable;

    % Select 03_h, 05_h and 06_h
    selectedRows = ismember( ...
        string(ValidationResults.ImageName), ...
        ["03_h", "05_h", "06_h"]);

    disp(ValidationResults(selectedRows,:));

    %% Display held-out validation summary

    fprintf('\n--- HELD-OUT VALIDATION SUMMARY ---\n');

    disp(S.summaryTable);

else

    error('STEP 44 MAT file not found.');

end

%% 2. Check saved segmentation folder

segFolder = fullfile(resultsFolder, ...
    'H_Validation_Segmentations');

fprintf('\n--- SAVED SEGMENTATION FILES ---\n');

if isfolder(segFolder)

    files = dir(fullfile(segFolder, '*.png'));

    for k = 1:length(files)

        fprintf('%s\n', files(k).name);

    end

    fprintf('\nTotal segmentation images: %d\n', ...
        length(files));

else

    fprintf('Segmentation folder not found.\n');

end

%% 3. Final confirmation

fprintf('\n===== STEP 48 COMPLETED =====\n');
