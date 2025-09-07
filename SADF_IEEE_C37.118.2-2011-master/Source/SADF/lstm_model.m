%% Intensive BiLSTM Model Training for Advanced Load Forecasting
% Author: Gemini
% Description: This script builds a deep, bidirectional LSTM (BiLSTM) network
%              for high-accuracy forecasting of Active (P) and Reactive (Q) load.
clc;
clear;
close all;
%% --- 1. Load and Prepare Data ---
disp('Loading dynamic dataset...');
csv_filename = 'dynamic_33bus_dataset_run1.csv'; 
try
    opts = detectImportOptions(csv_filename, 'PreserveVariableNames', true);
    opts = setvartype(opts, 'Timestamp', 'string');
    T = readtable(csv_filename, opts);
    disp('File loaded successfully.');
catch ME
    error('Could not read file %s. Make sure you have run the data generator script first. Error: %s', csv_filename, ME.message);
end
% Sanitize and sort data
vn = string(T.Properties.VariableNames);
vn = strtrim(vn);
vn = regexprep(vn, '\s+', '_');
vn = regexprep(vn, '[^A-Za-z0-9_]', '_');
T.Properties.VariableNames = cellstr(vn);
disp('Sorting data by timestamp...');
time_vector = datetime(T.Timestamp, 'InputFormat', 'yyyy-MM-dd HH:mm:ss.SSS');
[~, sort_order] = sort(time_vector);
T = T(sort_order, :);
disp('Data successfully sorted.');
% --- Robust Data Cleaning ---
disp('Cleaning data: Removing rows with missing or non-finite values...');
initial_rows = height(T);
numeric_cols = vartype('numeric');
T(~all(isfinite(T{:, numeric_cols}), 2), :) = [];
final_rows = height(T);
fprintf('Data cleaned. Removed %d rows. Remaining rows: %d\n', initial_rows - final_rows, final_rows);
%% --- 2. Feature Engineering ---
disp('Preparing features for LSTM training...');
num_phasors = 33;
vmCols = arrayfun(@(k) sprintf('VM_Bus_%d',k), 1:num_phasors, 'UniformOutput', false);
vaCols = arrayfun(@(k) sprintf('VA_Bus_%d',k), 1:num_phasors, 'UniformOutput', false);
% Combine all features into one matrix
all_feature_names = [vmCols, vaCols, {'Freq_Bus_1'}, {'ROCOF_Bus_1'}];
features = T{:, all_feature_names};

% #################### MODIFICATION START ####################
% --- Target Selection ---
% The target is now a 2-column matrix for P and Q
target = T{:, {'Total_P', 'Total_Q'}}; 
disp('Prediction target is set to Total_P and Total_Q.');
% #################### MODIFICATION END ######################

% --- Dynamically remove constant feature columns ---
disp('Validating feature columns for constant values...');
sig_features_vec = std(features);
constant_columns_idx = sig_features_vec == 0;
if any(constant_columns_idx)
    constant_column_names = all_feature_names(constant_columns_idx);
    fprintf('Warning: Removing %d constant feature columns:\n', sum(constant_columns_idx));
    disp(strjoin(constant_column_names, ', '));
    
    features(:, constant_columns_idx) = [];
else
    disp('No constant feature columns found. All features are dynamic.');
end
% --- Normalization and Validation ---
mu_features = mean(features);
sig_features = std(features);
featuresNormalized = (features - mu_features) ./ sig_features;

mu_target = mean(target);
sig_target = std(target);
if any(sig_target == 0)
    error('Cannot normalize target data: Standard deviation of P or Q is zero.');
end
if any(std(features) == 0)
    error('Normalization error: A feature column has zero standard deviation even after attempting to remove it.');
end
targetNormalized = (target - mu_target) ./ sig_target;

% ##########################################################################
% #                            SEQUENCE CREATION                           #
% # Create sequences for training. Y is now a matrix with 2 columns.       #
% ##########################################################################
num_timesteps_past = 60;
num_sequences = size(featuresNormalized, 1) - num_timesteps_past;
X = cell(num_sequences, 1);

% #################### MODIFICATION START ####################
% Initialize Y as a numeric matrix with 2 columns
Y = zeros(num_sequences, 2); 
for i = 1:num_sequences
    X{i} = featuresNormalized(i:i+num_timesteps_past-1, :)';
    % Assign the 2-column target (P and Q)
    Y(i, :) = targetNormalized(i+num_timesteps_past, :); 
end
% #################### MODIFICATION END ######################

disp('Pre-training checks passed.');
%% --- 3. Define Intensive BiLSTM Network ---
disp('Defining Intensive Stacked BiLSTM network architecture...');
num_features = size(features, 2); 
fprintf('Model input layer will be configured for %d features.\n', num_features);
layers = [ ...
    sequenceInputLayer(num_features, "Name", "Input")
    
    bilstmLayer(150, 'OutputMode', 'sequence', "Name", "BiLSTM-1")
    dropoutLayer(0.3, "Name", "Dropout-1") 
    
    bilstmLayer(100, 'OutputMode', 'last', "Name", "BiLSTM-2")
    dropoutLayer(0.3, "Name", "Dropout-2") 
    
    fullyConnectedLayer(50, "Name", "FC-1")
    reluLayer("Name", "ReLU") 
    
    % #################### MODIFICATION START ####################
    % Change the number of outputs from 1 to 2
    fullyConnectedLayer(2, "Name", "FC-Final")
    % #################### MODIFICATION END ######################

    regressionLayer("Name", "Output")];
    
options = trainingOptions('adam', ...
    'MaxEpochs', 75, ...
    'GradientThreshold', 1, ...
    'InitialLearnRate', 0.002, ...
    'LearnRateSchedule', 'piecewise', ...
    'LearnRateDropPeriod', 25, ...
    'LearnRateDropFactor', 0.5, ...
    'Verbose', 1, ...
    'Plots', 'training-progress');
disp('Training the intensive BiLSTM network for P and Q forecasting...');
net = trainNetwork(X, Y, layers, options);
disp('Training complete.');
%% --- 4. Save Trained Model ---
disp('Saving trained model to trained_lstm_model_PQ.mat...');
save('trained_lstm_model_PQ.mat', 'net', 'mu_features', 'sig_features', 'mu_target', 'sig_target');
disp('Model saved successfully.');
