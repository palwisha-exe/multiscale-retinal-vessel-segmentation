
clc;
clear;
close all;

%% STEP 49: DIRECT SEGMENTATION COMPARISON

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

gtFolder = fullfile(projectFolder,'Dataset','manual1');
maskFolder = fullfile(projectFolder,'Dataset','mask');

resultsFolder = fullfile(projectFolder,'Results');

step44Folder = fullfile(resultsFolder, ...
    'H_Validation_Segmentations');

step45Folder = fullfile(resultsFolder, ...
    'STEP45_Qualitative_Analysis');

selectedImages = {'03_h','05_h','06_h'};

fprintf('\n===== STEP 49: DIRECT SEGMENTATION COMPARISON =====\n');

for k = 1:length(selectedImages)

    baseName = selectedImages{k};

    fprintf('\n----------------------------------\n');
    fprintf('Image: %s\n',baseName);

    %% Load STEP 44 segmentation

    file44 = fullfile(step44Folder, ...
        [baseName,'_Segmentation.png']);

    %% Load STEP 45 segmentation

    file45 = fullfile(step45Folder, ...
        [baseName,'_Segmentation.png']);

    if ~isfile(file44)
        error('STEP 44 segmentation not found: %s',file44);
    end

    if ~isfile(file45)
        error('STEP 45 segmentation not found: %s',file45);
    end

    Seg44_raw = imread(file44);
    Seg45_raw = imread(file45);

    if ndims(Seg44_raw) == 3
        Seg44_raw = Seg44_raw(:,:,1);
    end

    if ndims(Seg45_raw) == 3
        Seg45_raw = Seg45_raw(:,:,1);
    end

    Seg44 = Seg44_raw > 0;
    Seg45 = Seg45_raw > 0;

    %% Load Ground Truth and FOV

    GT_raw = imread(fullfile(gtFolder,[baseName,'.tif']));

    FOV_raw = imread(fullfile(maskFolder, ...
        [baseName,'_mask.tif']));

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    GT = GT_raw > 0;
    FOV = FOV_raw > 0;

    %% Check dimensions

    if ~isequal(size(Seg44),size(Seg45),size(GT),size(FOV))
        error('Image dimensions do not match for %s.',baseName);
    end

    %% Apply FOV consistently

    Seg44(~FOV) = 0;
    Seg45(~FOV) = 0;
    GT(~FOV) = 0;

    %% Calculate STEP 44 metrics

    TP44 = nnz(Seg44 & GT);
    FP44 = nnz(Seg44 & ~GT & FOV);
    FN44 = nnz(~Seg44 & GT & FOV);

    Dice44 = 2*TP44/max(2*TP44+FP44+FN44,eps);

    %% Calculate STEP 45 metrics

    TP45 = nnz(Seg45 & GT);
    FP45 = nnz(Seg45 & ~GT & FOV);
    FN45 = nnz(~Seg45 & GT & FOV);

    Dice45 = 2*TP45/max(2*TP45+FP45+FN45,eps);

    %% Compare segmentation masks inside FOV

    DifferentPixels = nnz(xor(Seg44,Seg45) & FOV);

    TotalFOVPixels = nnz(FOV);

    DifferencePercent = ...
        (DifferentPixels/max(TotalFOVPixels,1))*100;

    %% Display results

    fprintf('\nSTEP 44 Dice: %.5f\n',Dice44);
    fprintf('STEP 45 Dice: %.5f\n',Dice45);

    fprintf('\nSTEP 44 TP: %d | FP: %d | FN: %d\n', ...
        TP44,FP44,FN44);

    fprintf('STEP 45 TP: %d | FP: %d | FN: %d\n', ...
        TP45,FP45,FN45);

    fprintf('\nDifferent Pixels: %d\n',DifferentPixels);

    fprintf('Difference inside FOV: %.6f%%\n', ...
        DifferencePercent);

    if DifferentPixels == 0

        fprintf('\nRESULT: BOTH SEGMENTATIONS ARE IDENTICAL.\n');

    else

        fprintf('\nRESULT: SEGMENTATIONS ARE DIFFERENT.\n');

    end

end

fprintf('\n===== STEP 49 COMPLETED =====\n');
