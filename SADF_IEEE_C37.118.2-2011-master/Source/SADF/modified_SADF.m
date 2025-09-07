%% Project: MATLAB supported Synchro-measurement Application Development Framework (SADF)
% Version: 3.2 (Corrected Real-Time Logic)
% Description: This version corrects the data collection loop to use the
%              SADF framework's internal frame counter (DATA.counter) instead
%              of checking for specific timestamp fields that are not populated
%              by the parser. This ensures all incoming frames are processed correctly.
% Author: Gemini
%% Make clean workspace
clc
clear all
close all force
instrreset
feature accel on
format short
%% Enable MATLAB process in real-time priority
pid=feature('getpid');
[~,~] = system(sprintf('wmic process where processid="%d" CALL setpriority 256',pid));
%% Welcome message
disp('#############################################################################################################');
disp(' Welcome to MATLAB supported Synchro-measurement (IEEE C37.118 std.) Application Development Framework (SADF)');
disp(' Version: 3.2 Corrected Real-Time Data Logger');
disp('#############################################################################################################');
disp(' ');
%% PMU/PDC connection initialisation
global SADF DATA CFG_1 CFG_2_3 HDR CMD demo
% Simulation and PMU/PDC connection setting (edit before use)
SADF_settings();
% Variables initialisation
VAR_initialisation();
%% %%%%% --- DATA COLLECTION SETUP --- %%%%%
disp('--- Preparing for Real-Time Data Collection ---');
% Define the structure for the output data
num_phasors = 33; % Number of buses in the system (must match PMU stream)
vmCols = arrayfun(@(k) sprintf('VM_Bus_%d',k), 1:num_phasors, 'UniformOutput', false);
vaCols = arrayfun(@(k) sprintf('VA_Bus_%d',k), 1:num_phasors, 'UniformOutput', false);
headers = [{'Timestamp'}, vmCols, vaCols, {'Freq_Bus_1'}, {'ROCOF_Bus_1'}];
% Pre-allocate a large cell array to avoid inefficiently growing it in the loop.
expected_frames = SADF.sim_time * SADF.FR * 1.5; % Allocate 50% extra space
collectedData = cell(expected_frames, numel(headers));
data_idx = 0;
% #################### MODIFICATION START ####################
% This counter will track the last frame processed by this script.
last_processed_counter = 0;
% #################### MODIFICATION END ######################
disp('Setup complete. Initializing connection to PMU server...');
%%%%% --- END OF SETUP SECTION --- %%%%%
% ICT Connection initialisation
ICT_initialisation();
% Add a brief pause to allow the data stream to stabilize before polling.
disp('Allowing data stream to initialize...');
pause(2); % Increased pause for stability
%% %%%%% --- REAL-TIME DATA COLLECTION LOOP --- %%%%%
fprintf('Collecting data for %d seconds...\n', SADF.sim_time);
collection_start_time = tic;
while (toc(collection_start_time) < SADF.sim_time)
    IEEE_C37_118_2_parser();
    
    % Allow MATLAB to process pending I/O events from the network stream
    drawnow;
    
    % #################### MODIFICATION START ####################
    % Check if the framework's internal counter has advanced, indicating a new frame.
    % This is the correct way to check for new data with this framework.
    if DATA.counter > last_processed_counter
        last_processed_counter = DATA.counter; % Update our counter
        data_idx = data_idx + 1; % Increment our local storage index
        
        % 1. Construct the raw feature vector from the received PMU data
        % The parser populates the DATA struct fields directly.
        rawFeatRow = zeros(1, numel(headers) - 1);
        for k=1:num_phasors
            rawFeatRow(k) = DATA.Magnitude(DATA.index, k, 1);
            rawFeatRow(k + num_phasors) = DATA.Angle(DATA.index, k, 1);
        end
        rawFeatRow(end-1) = DATA.Freq(DATA.index, 1, 1);
        rawFeatRow(end) = DATA.ROCOF(DATA.index, 1, 1);
        
        % 2. Get and format the timestamp for this data frame
        timestamp_str = datestr(DATA.TimeStamp(DATA.index, 1), 'yyyy-mm-dd HH:MM:SS.FFF');
        
        % 3. Combine timestamp and data, and add to our pre-allocated collection
        if data_idx <= expected_frames
             collectedData(data_idx, :) = [{timestamp_str}, num2cell(rawFeatRow)];
        else
            disp('Warning: Exceeded pre-allocated memory. Some data may be lost.');
        end
        
        % Display progress to the user
        if mod(data_idx, 10) == 0
            fprintf('... collected %d frames.\n', data_idx);
        end
    end
    % #################### MODIFICATION END ######################
    
    % Pause briefly to yield time to background processes
    pause(0.05);
end
% Trim any unused pre-allocated rows from the final dataset
if data_idx > 0
    collectedData = collectedData(1:data_idx, :);
end
fprintf('Real-time data collection finished. Collected %d frames.\n', size(collectedData, 1));
%% %%%%% --- SAVE COLLECTED DATA TO CSV --- %%%%%
if ~isempty(collectedData)
    disp('Please select a location to save the collected data.');
    
    % Open a dialog to ask the user where to save the file
    [file, path] = uiputfile('data.csv', 'Save Collected Data As');
    
    % Check if the user selected a folder or cancelled
    if isequal(file,0) || isequal(path,0)
        disp('Save operation cancelled by user.');
    else
        try
            % Construct the full file path and create the table
            full_file_path = fullfile(path, file);
            dataTable = cell2table(collectedData, 'VariableNames', headers);
            
            % Write the table to the selected location
            writetable(dataTable, full_file_path);
            fprintf('Data successfully saved to:\n%s\n', full_file_path);
        catch ME
            fprintf('Error: Could not save the file. %s\n', ME.message);
        end
    end
else
    warning('No data was collected during the session. Nothing to save.');
end
%%%%% --- END OF SAVE SECTION --- %%%%%
%% ICT Connection close
ICT_close();
% Print session report
if SADF.session_report; report(); end

