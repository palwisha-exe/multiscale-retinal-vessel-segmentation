
clc;
clear;
close all;

%% STEP 54: LARGEST FALSE NEGATIVE REGION ANALYSIS

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';

step52File = fullfile(projectFolder, 'Results', ...
    'STEP52_Worst_Case_Analysis', ...
    'STEP52_03h_Analysis.mat');

step53File = fullfile(projectFolder, 'Results', ...
    'STEP53_Error_Pattern_Investigation', ...
    'STEP53_Error_Pattern_Results.mat');

outputFolder = fullfile(projectFolder, 'Results', ...
    'STEP54_Largest_FN_Analysis');

if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

fprintf('\n===== STEP 54: LARGEST FN REGION ANALYSIS =====\n');

%% 1. LOAD PREVIOUS RESULTS

if ~isfile(step52File)
    error('STEP 52 results not found.');
end

if ~isfile(step53File)
    error('STEP 53 results not found.');
end

S52 = load(step52File);
S53 = load(step53File);

I = S52.I;
fiberResponse = S52.fiberResponse;
FN = logical(S53.FN);

[rows, cols] = size(FN);

fprintf('\nLoaded image: 03_h\n');

%% 2. IDENTIFY CONNECTED FN COMPONENTS

CC = bwconncomp(FN, 8);

componentStats = regionprops(CC, ...
    'Area', ...
    'Centroid', ...
    'BoundingBox', ...
    'Eccentricity', ...
    'MajorAxisLength', ...
    'MinorAxisLength', ...
    'PixelIdxList');

totalComponents = numel(componentStats);

fprintf('Total FN components: %d\n', totalComponents);

if totalComponents == 0
    error('No False Negative components found.');
end

%% 3. SORT COMPONENTS BY AREA

componentAreas = [componentStats.Area]';

[sortedAreas, sortOrder] = sort(componentAreas, 'descend');

topCount = min(10, totalComponents);

topIndices = sortOrder(1:topCount);

fprintf('\nAnalysing largest %d FN components.\n', topCount);

%% 4. CALCULATE COMPONENT MEASUREMENTS

componentID = (1:topCount)';

areaValues = zeros(topCount,1);
centroidX = zeros(topCount,1);
centroidY = zeros(topCount,1);

majorAxis = zeros(topCount,1);
minorAxis = zeros(topCount,1);
eccentricity = zeros(topCount,1);

meanResponse = zeros(topCount,1);
maxResponse = zeros(topCount,1);

for k = 1:topCount

    idx = topIndices(k);

    areaValues(k) = componentStats(idx).Area;

    centroidX(k) = componentStats(idx).Centroid(1);
    centroidY(k) = componentStats(idx).Centroid(2);

    majorAxis(k) = componentStats(idx).MajorAxisLength;
    minorAxis(k) = componentStats(idx).MinorAxisLength;

    eccentricity(k) = componentStats(idx).Eccentricity;

    responseValues = fiberResponse( ...
        componentStats(idx).PixelIdxList);

    meanResponse(k) = mean(responseValues);
    maxResponse(k) = max(responseValues);

end

%% 5. CREATE COMPONENT ANALYSIS TABLE

componentTable = table( ...
    componentID, ...
    areaValues, ...
    centroidX, ...
    centroidY, ...
    majorAxis, ...
    minorAxis, ...
    eccentricity, ...
    meanResponse, ...
    maxResponse, ...
    'VariableNames', { ...
    'Rank', 'Area', 'CentroidX', 'CentroidY', ...
    'MajorAxis', 'MinorAxis', 'Eccentricity', ...
    'MeanFiberResponse', 'MaxFiberResponse'});

disp(' ');
disp('===== TOP 10 LARGEST FN COMPONENTS =====');

disp(componentTable);

%% 6. CREATE OVERLAY OF TOP 10 COMPONENTS

if ndims(I) == 2
    I = repmat(I, [1 1 3]);
end

overlayImage = im2double(I);

for k = 1:topCount

    idx = topIndices(k);

    pixelIndices = componentStats(idx).PixelIdxList;

    redChannel = overlayImage(:,:,1);
    greenChannel = overlayImage(:,:,2);
    blueChannel = overlayImage(:,:,3);

    redChannel(pixelIndices) = 1;
    greenChannel(pixelIndices) = 0;
    blueChannel(pixelIndices) = 0;

    overlayImage(:,:,1) = redChannel;
    overlayImage(:,:,2) = greenChannel;
    overlayImage(:,:,3) = blueChannel;

end

%% 7. FIGURE 1: LOCATE LARGEST FN COMPONENTS

figure('Name', 'STEP 54 - Largest FN Locations', ...
    'NumberTitle', 'off', 'Color', 'white');

imshow(I);
hold on;

for k = 1:topCount

    idx = topIndices(k);

    bb = componentStats(idx).BoundingBox;

    rectangle('Position', bb, ...
        'EdgeColor', 'r', ...
        'LineWidth', 1.5);

    text(bb(1), max(1,bb(2)-10), ...
        sprintf('%d', k), ...
        'Color', 'yellow', ...
        'FontSize', 11, ...
        'FontWeight', 'bold');

end

hold off;

title('Largest 10 False Negative Regions in 03_h');

drawnow;

%% 8. FIGURE 2: DISPLAY INDIVIDUAL FN REGIONS

figure('Name', 'STEP 54 - FN Component Crops', ...
    'NumberTitle', 'off', 'Color', 'white');

for k = 1:topCount

    idx = topIndices(k);

    bb = componentStats(idx).BoundingBox;

    x1 = max(1, floor(bb(1)));
    y1 = max(1, floor(bb(2)));

    x2 = min(cols, ceil(bb(1) + bb(3)));
    y2 = min(rows, ceil(bb(2) + bb(4)));

    originalCrop = im2double(I(y1:y2, x1:x2, :));

    componentMask = false(rows, cols);
    componentMask(componentStats(idx).PixelIdxList) = true;

    localMask = componentMask(y1:y2, x1:x2);

    % Highlight missed pixels in red
    for channel = 1:3

        channelImage = originalCrop(:,:,channel);

        if channel == 1
            channelImage(localMask) = 1;
        else
            channelImage(localMask) = ...
                channelImage(localMask) * 0.2;
        end

        originalCrop(:,:,channel) = channelImage;

    end

    subplot(2,5,k);

    imshow(originalCrop);

    title(sprintf('Rank %d | %d px', ...
        k, areaValues(k)));

end

sgtitle('Largest 10 Missed Vessel Regions (Red)');

drawnow;

%% 9. FIGURE 3: AREA AND FIBERMETRIC RESPONSE

figure('Name', 'STEP 54 - FN Component Measurements', ...
    'NumberTitle', 'off', 'Color', 'white');

subplot(1,2,1);

bar(areaValues);

xlabel('Component Rank');
ylabel('Area (Pixels)');

title('Largest FN Component Areas');

grid on;

subplot(1,2,2);

bar(meanResponse);

xlabel('Component Rank');
ylabel('Mean FiberMetric Response');

title('Mean FiberMetric Response in FN Regions');

grid on;

drawnow;

%% 10. SAVE RESULTS

writetable(componentTable, fullfile(outputFolder, ...
    'STEP54_Largest_FN_Components.csv'));

save(fullfile(outputFolder, ...
    'STEP54_Largest_FN_Results.mat'), ...
    'componentTable', ...
    'topIndices', ...
    'overlayImage', ...
    'areaValues', ...
    'meanResponse', ...
    'maxResponse');

fprintf('\n===== STEP 54 OUTPUT FILES SAVED =====\n');

fprintf('1. STEP54_Largest_FN_Components.csv\n');
fprintf('2. STEP54_Largest_FN_Results.mat\n');

fprintf('\nOutput folder:\n%s\n', outputFolder);

fprintf('\n===== STEP 54 COMPLETED =====\n');
