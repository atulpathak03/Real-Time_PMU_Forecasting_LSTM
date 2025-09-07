%% Project: MATLAB supported Synchro-measurement Application Development Framework (SADF)
% Version: 4.0 (Offline Forecasting from CSV)
% Description: This script loads historical PMU data from a CSV file, uses a
%              pre-trained BiLSTM model to forecast future P/Q values for a
%              specified duration, and saves the complete forecast to a new CSV file.
% Author: Gemini
%% Make clean workspace
clc
clear all
close all force
format short

%% --- Configuration ---
% Define the input data file, model file, and output file names
input_csv_filename = 'data.csv';
model_filename = 'trained_lstm_model_PQ.mat';
output_csv_filename = 'predicted_PQ_forecast.csv';

% --- Forecasting Settings ---
forecast_minutes = 15; % How many minutes into the future to predict

% --- AI Model Parameters (MUST MATCH THE TRAINING CONFIGURATION) ---
num_timesteps_past = 60; % The sequence length the model was trained on
num_phasors = 33;      % Number of buses in the system

disp('#################################################################');
disp('      SADF: Offline P/Q Forecasting from CSV Data');
disp('#################################################################');
disp(' ');

%% --- Load Pre-Trained AI Model ---
disp(['--- Loading Pre-Trained BiLSTM Model: ', model_filename, ' ---']);
try
    s = load(model_filename, 'net', 'mu_features', 'sig_features', 'mu_target', 'sig_target');
    net_pq = s.net;
    mu_features_pq = s.mu_features;
    sig_features_pq = s.sig_features;
    mu_target_pq = s.mu_target;
    sig_target_pq = s.sig_target;
    disp('Model and normalization parameters loaded successfully.');
catch ME
    error('Could not load %s. Make sure the file is in the path. Error: %s', model_filename, ME.message);
end

%% --- Load and Prepare Input Data ---
disp(['--- Loading and Preparing Data from: ', input_csv_filename, ' ---']);
try
    dataTable = readtable(input_csv_filename);
    fprintf('Successfully loaded %d rows of data.\n', height(dataTable));
catch ME
    error('Could not read %s. Check the file name and path. Error: %s', input_csv_filename, ME.message);
end

% Validate that there is enough data for the model's input sequence
if height(dataTable) < num_timesteps_past
    error('Insufficient data. The CSV file must contain at least %d rows, but it only has %d.', num_timesteps_past, height(dataTable));
end

% Prepare the feature names in the exact order the model expects
vmCols = arrayfun(@(k) sprintf('VM_Bus_%d',k), 1:num_phasors, 'UniformOutput', false);
vaCols = arrayfun(@(k) sprintf('VA_Bus_%d',k), 1:num_phasors, 'UniformOutput', false);
all_feature_names = [vmCols, vaCols, {'Freq_Bus_1'}, {'ROCOF_Bus_1'}];

% Extract the LAST `num_timesteps_past` rows to form the input sequence
latest_data = dataTable(end-num_timesteps_past+1:end, :);
featureData = table2array(latest_data(:, all_feature_names));
last_raw_feature_row = featureData(end, :); % Store for the output file

% Normalize the feature data using the statistics from the loaded model
featuresNorm = (featureData - mu_features_pq) ./ sig_features_pq;
disp('Input data has been extracted and normalized.');

%% --- Perform Forecasting ---
disp(['--- Forecasting P/Q for the next ', num2str(forecast_minutes), ' minutes ---']);

% Infer the frame rate from the last two timestamps in the data
timestamps = datetime(dataTable.Timestamp, 'InputFormat', 'yyyy-MM-dd HH:mm:ss.SSS');
time_diff_seconds = seconds(diff(timestamps(end-1:end)));
if time_diff_seconds == 0
    error('Cannot determine frame rate. Timestamps are identical.');
end
frame_rate = 1 / time_diff_seconds;
num_forecast_steps = round(forecast_minutes * 60 * frame_rate);
time_interval = seconds(1/frame_rate);
fprintf('Inferred Frame Rate: %.2f Hz. Forecasting %d steps ahead.\n', frame_rate, num_forecast_steps);

% Reset network state for a clean forecast
net_pq = resetState(net_pq);

% Prime the network's state with the historical data
[net_pq, ~] = predictAndUpdateState(net_pq, featuresNorm');

% The input for each future step is the last known measurement
last_known_normalized_feature = featuresNorm(end, :)';
last_timestamp = timestamps(end);

% Initialize a table to store the results
forecastTable = table();
h = waitbar(0, 'Forecasting future P/Q values...');

% Loop to generate future predictions one step at a time
for i = 1:num_forecast_steps
    % Predict one step forward and update the network's internal state
    [net_pq, YpredNorm] = predictAndUpdateState(net_pq, last_known_normalized_feature);
    Ypred = (YpredNorm' .* sig_target_pq) + mu_target_pq;

    % Create the new row for the output table
    new_row = table();
    new_row.Timestamp = string(datestr(last_timestamp + (i * time_interval), 'yyyy-mm-dd HH:MM:SS.FFF'));
    
    % Add the constant input features (last known values)
    for k = 1:numel(all_feature_names)
        new_row.(all_feature_names{k}) = last_raw_feature_row(k);
    end
    
    % Add the predicted Total_P and Total_Q
    new_row.Total_P = Ypred(1);
    new_row.Total_Q = Ypred(2);
    
    forecastTable = [forecastTable; new_row]; %#ok<AGROW>
    
    % Update waitbar
    waitbar(i / num_forecast_steps, h, sprintf('Predicted step %d of %d', i, num_forecast_steps));
end
close(h);

%% --- Save Forecasted Data ---
disp('--- Saving forecast to CSV file ---');
try
    writetable(forecastTable, output_csv_filename);
    fprintf('✅ Forecast complete! Data successfully saved to:\n%s\n', fullfile(pwd, output_csv_filename));
catch ME
    fprintf('Error saving file: %s\n', ME.message);
end