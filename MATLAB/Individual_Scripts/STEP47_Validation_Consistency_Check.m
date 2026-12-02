
clc;
clear;
close all;

projectFolder = '/MATLAB Drive/Retinal_Vessel_Analysis';
resultsFolder = fullfile(projectFolder,'Results');

fprintf('\n===== STEP 47: VALIDATION CONSISTENCY CHECK =====\n');

%% 1. Check STEP 44 CSV

csvFile = fullfile(resultsFolder,'H_MultiImage_Validation.csv');

if exist(csvFile,'file')

    ValidationTable = readtable(csvFile);

    fprintf('\n--- STEP 44 VALIDATION CSV ---\n');
    disp('Column names:');
    disp(ValidationTable.Properties.VariableNames);

    disp('First five rows:');
    disp(ValidationTable(1:min(5,height(ValidationTable)),:));

else
    fprintf('\nSTEP 44 CSV NOT FOUND!\n');
end

%% 2. Check STEP 44 MAT file

matFile = fullfile(resultsFolder,'H_MultiImage_Validation.mat');

if exist(matFile,'file')

    fprintf('\n--- STEP 44 MAT FILE VARIABLES ---\n');
    whos('-file',matFile);

else
    fprintf('\nSTEP 44 MAT FILE NOT FOUND!\n');
end

%% 3. STEP 45 current results

fprintf('\n--- STEP 45 RESULTS ---\n');

Image = {'03_h';'05_h';'06_h'};
Dice = [0.5959;0.6377;0.7169];

STEP45_Table = table(Image,Dice);

disp(STEP45_Table);

fprintf('\n===== STEP 47 DIAGNOSTIC COMPLETED =====\n');
