
clc;
clear;
close all;

%% STEP 66: SCALE PLATEAU AND STABILITY ANALYSIS

fprintf('============================================\n');
fprintf(' STEP 66: SCALE PLATEAU AND STABILITY\n');
fprintf('============================================\n');

%% 1. PATHS AND SETTINGS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

imageFolder = fullfile(projectFolder, 'Dataset', 'images');
gtFolder = fullfile(projectFolder, 'Dataset', 'manual1');
maskFolder = fullfile(projectFolder, 'Dataset', 'mask');

outputFolder = fullfile(projectFolder, ...
    'Results', 'STEP66_Scale_Plateau_Stability');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

scales = [38 40 42 44 46 48 50];

imageNumbers = 2:15;

seedList = [20261201 20261202 20261203];

sampleCount = 100000;

numImages = numel(imageNumbers);
numSeeds = numel(seedList);
numScales = numel(scales);

totalRows = numImages * numSeeds * numScales;

%% 2. PREALLOCATE RESULTS

ImageName = strings(totalRows, 1);
Seed = zeros(totalRows, 1);
Scale = zeros(totalRows, 1);
AUC = zeros(totalRows, 1);

PositiveSamples = zeros(totalRows, 1);
NegativeSamples = zeros(totalRows, 1);

row = 0;

%% 3. PROCESS ALL IMAGES AND SEEDS

for imageIndex = 1:numImages

    imageNumber = imageNumbers(imageIndex);

    baseName = sprintf('%02d_h', imageNumber);

    fprintf('\n--------------------------------------------\n');
    fprintf('Processing Image: %s\n', baseName);
    fprintf('--------------------------------------------\n');

    %% Load original image

    imagePath = fullfile(imageFolder, [baseName '.jpg']);

    I = imread(imagePath);

    I_double = im2double(I);

    %% Green channel

    greenChannel = I_double(:,:,2);

    %% CLAHE enhancement

    enhancedImage = adapthisteq(greenChannel, ...
        'NumTiles', [8 8], ...
        'ClipLimit', 0.01);

    %% Invert image

    invertedInput = imcomplement(enhancedImage);

    %% Load ground truth

    gtPath = fullfile(gtFolder, [baseName '.tif']);

    GT_raw = imread(gtPath);

    if ndims(GT_raw) == 3
        GT_raw = GT_raw(:,:,1);
    end

    GT = GT_raw > 0;

    %% Load FOV mask

    maskPath = fullfile(maskFolder, ...
        [baseName '_mask.tif']);

    FOV_raw = imread(maskPath);

    if ndims(FOV_raw) == 3
        FOV_raw = FOV_raw(:,:,1);
    end

    FOV = FOV_raw > 0;

    %% Check dimensions

    if ~isequal(size(GT), size(FOV), size(invertedInput))

        error('Image, GT and FOV dimensions do not match: %s', ...
            baseName);

    end

    %% Positive and negative pixel locations

    positiveLocations = find(GT & FOV);

    negativeLocations = find(~GT & FOV);

    if numel(positiveLocations) < sampleCount || ...
       numel(negativeLocations) < sampleCount

        error('Insufficient pixels for sampling in %s', baseName);

    end

    %% Process three random seeds

    for seedIndex = 1:numSeeds

        currentSeed = seedList(seedIndex);

        fprintf('\nImage: %s | Seed: %d\n', ...
            baseName, currentSeed);

        %% Deterministic random sampling

        rng(currentSeed + imageNumber, 'twister');

        positiveOrder = randperm(numel(positiveLocations), ...
            sampleCount);

        negativeOrder = randperm(numel(negativeLocations), ...
            sampleCount);

        sampledPositive = positiveLocations(positiveOrder);

        sampledNegative = negativeLocations(negativeOrder);

        %% Evaluate each scale

        for scaleIndex = 1:numScales

            currentScale = scales(scaleIndex);

            fprintf('Testing Scale: %d\n', currentScale);

            %% Single-scale FiberMetric response

            response = fibermetric(invertedInput, currentScale);

            response = double(response);

            %% Extract sampled responses

            positiveScores = response(sampledPositive);

            negativeScores = response(sampledNegative);

            %% Calculate AUC

            currentAUC = calculateAUC( ...
                positiveScores, negativeScores);

            %% Save result in memory

            row = row + 1;

            ImageName(row) = string(baseName);

            Seed(row) = currentSeed;

            Scale(row) = currentScale;

            AUC(row) = currentAUC;

            PositiveSamples(row) = sampleCount;

            NegativeSamples(row) = sampleCount;

            fprintf('AUC = %.5f\n', currentAUC);

            clear response positiveScores negativeScores;

        end
    end
end

%% 4. CREATE DETAILED RESULTS TABLE

allResults = table( ...
    ImageName, Seed, Scale, AUC, ...
    PositiveSamples, NegativeSamples);

writetable(allResults, fullfile(outputFolder, ...
    'STEP66_All_Seed_Results.csv'));

fprintf('\nDetailed results saved.\n');

%% 5. MEAN AUC BY SCALE

MeanAUC = zeros(numScales, 1);
MedianAUC = zeros(numScales, 1);
StdAUC = zeros(numScales, 1);
MinAUC = zeros(numScales, 1);
MaxAUC = zeros(numScales, 1);

for i = 1:numScales

    selected = allResults.AUC(allResults.Scale == scales(i));

    MeanAUC(i) = mean(selected);
    MedianAUC(i) = median(selected);
    StdAUC(i) = std(selected);
    MinAUC(i) = min(selected);
    MaxAUC(i) = max(selected);

end

scaleSummary = table( ...
    scales(:), MeanAUC, MedianAUC, StdAUC, ...
    MinAUC, MaxAUC, ...
    'VariableNames', ...
    {'Scale', 'MeanAUC', 'MedianAUC', ...
     'StdAUC', 'MinAUC', 'MaxAUC'});

writetable(scaleSummary, fullfile(outputFolder, ...
    'STEP66_Scale_Summary.csv'));

%% 6. AVERAGE AUC BY IMAGE AND SCALE

imageScaleMean = zeros(numImages, numScales);

for imageIndex = 1:numImages

    currentImage = sprintf('%02d_h', imageNumbers(imageIndex));

    for scaleIndex = 1:numScales

        selected = allResults.AUC( ...
            allResults.ImageName == string(currentImage) & ...
            allResults.Scale == scales(scaleIndex));

        imageScaleMean(imageIndex, scaleIndex) = mean(selected);

    end
end

imageScaleTable = array2table(imageScaleMean, ...
    'VariableNames', compose('Scale_%d', scales));

imageScaleTable = addvars(imageScaleTable, ...
    string(compose('%02d_h', imageNumbers(:))), ...
    'Before', 1, ...
    'NewVariableNames', 'ImageName');

writetable(imageScaleTable, fullfile(outputFolder, ...
    'STEP66_Per_Image_Average_AUC.csv'));

%% 7. BEST SCALE PER IMAGE

BestScale = zeros(numImages, 1);
BestAUC = zeros(numImages, 1);

for i = 1:numImages

    [BestAUC(i), bestIndex] = max(imageScaleMean(i,:));

    BestScale(i) = scales(bestIndex);

end

bestScaleTable = table( ...
    string(compose('%02d_h', imageNumbers(:))), ...
    BestScale, BestAUC, ...
    'VariableNames', {'ImageName', 'BestScale', 'BestAUC'});

writetable(bestScaleTable, fullfile(outputFolder, ...
    'STEP66_Best_Scale_Per_Image.csv'));

%% 8. PAIRED COMPARISON WITH SCALE 46

referenceScale = 46;

referenceIndex = find(scales == referenceScale);

ReferenceAUC = imageScaleMean(:, referenceIndex);

ComparisonScale = zeros(numScales - 1, 1);
MeanDifference = zeros(numScales - 1, 1);
MedianDifference = zeros(numScales - 1, 1);
StdDifference = zeros(numScales - 1, 1);
ImagesBetterThan46 = zeros(numScales - 1, 1);
ImagesEqualTo46 = zeros(numScales - 1, 1);

comparisonRow = 0;

for i = 1:numScales

    if scales(i) == referenceScale
        continue;
    end

    comparisonRow = comparisonRow + 1;

    differences = imageScaleMean(:,i) - ReferenceAUC;

    ComparisonScale(comparisonRow) = scales(i);

    MeanDifference(comparisonRow) = mean(differences);

    MedianDifference(comparisonRow) = median(differences);

    StdDifference(comparisonRow) = std(differences);

    ImagesBetterThan46(comparisonRow) = sum(differences > 0);

    ImagesEqualTo46(comparisonRow) = sum(abs(differences) < 1e-12);

end

pairedComparison = table( ...
    ComparisonScale, MeanDifference, MedianDifference, ...
    StdDifference, ImagesBetterThan46, ImagesEqualTo46);

writetable(pairedComparison, fullfile(outputFolder, ...
    'STEP66_Paired_Comparison_With_Scale46.csv'));

%% 9. RANDOM-SEED STABILITY

SeedMean = zeros(numSeeds, numScales);

for seedIndex = 1:numSeeds

    for scaleIndex = 1:numScales

        selected = allResults.AUC( ...
            allResults.Seed == seedList(seedIndex) & ...
            allResults.Scale == scales(scaleIndex));

        SeedMean(seedIndex, scaleIndex) = mean(selected);

    end
end

seedStabilityTable = array2table(SeedMean, ...
    'VariableNames', compose('Scale_%d', scales));

seedStabilityTable = addvars(seedStabilityTable, ...
    seedList(:), ...
    'Before', 1, ...
    'NewVariableNames', 'Seed');

writetable(seedStabilityTable, fullfile(outputFolder, ...
    'STEP66_Seed_Stability.csv'));

%% 10. SAVE MATLAB RESULTS

save(fullfile(outputFolder, ...
    'STEP66_Scale_Stability_Results.mat'), ...
    'allResults', ...
    'scaleSummary', ...
    'imageScaleTable', ...
    'bestScaleTable', ...
    'pairedComparison', ...
    'seedStabilityTable', ...
    'scales', ...
    'seedList', ...
    'imageNumbers', ...
    'sampleCount');

%% 11. DISPLAY RESULTS

fprintf('\n============================================\n');
fprintf(' STEP 66: FINAL SCALE SUMMARY\n');
fprintf('============================================\n');

disp(scaleSummary);

fprintf('\nBEST SCALE PER IMAGE:\n');
disp(bestScaleTable);

fprintf('\nPAIRED COMPARISON WITH SCALE 46:\n');
disp(pairedComparison);

fprintf('\nRANDOM SEED STABILITY:\n');
disp(seedStabilityTable);

fprintf('\n============================================\n');
fprintf(' STEP 66 COMPLETED SUCCESSFULLY\n');
fprintf('============================================\n');

fprintf('\nResults saved in:\n%s\n', outputFolder);

%% LOCAL FUNCTION: AUC WITH TIE HANDLING

function auc = calculateAUC(positiveScores, negativeScores)

    positiveScores = positiveScores(:);
    negativeScores = negativeScores(:);

    nPositive = numel(positiveScores);
    nNegative = numel(negativeScores);

    scores = [positiveScores; negativeScores];

    labels = [ones(nPositive,1); zeros(nNegative,1)];

    [sortedScores, order] = sort(scores, 'ascend');

    sortedLabels = labels(order);

    ranks = zeros(size(sortedScores));

    i = 1;

    while i <= numel(sortedScores)

        j = i;

        while j < numel(sortedScores) && ...
                sortedScores(j+1) == sortedScores(i)

            j = j + 1;

        end

        averageRank = (i + j) / 2;

        ranks(i:j) = averageRank;

        i = j + 1;

    end

    positiveRankSum = sum(ranks(sortedLabels == 1));

    auc = (positiveRankSum - ...
        nPositive * (nPositive + 1) / 2) / ...
        (nPositive * nNegative);

end
