
clc;
clear;
close all;

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';
resultsFolder = fullfile(projectFolder,'Results');

selectedImages = {'03_h','05_h','06_h'};

fprintf('\n===== STEP 46: ERROR MAP VISUALIZATION =====\n');

figure('Name','Retinal Vessel Error Maps', ...
    'NumberTitle','off');

for k = 1:length(selectedImages)

    baseName = selectedImages{k};

    fileName = fullfile(resultsFolder, ...
        [baseName,'_STEP45_ErrorMap.png']);

    errorMap = imread(fileName);

    subplot(1,3,k);
    imshow(errorMap);
    title(baseName);

    fprintf('Displayed: %s\n',baseName);

end

sgtitle('Error Analysis: Green TP | Red FP | Blue FN');

fprintf('\n===== STEP 46 COMPLETED =====\n');
