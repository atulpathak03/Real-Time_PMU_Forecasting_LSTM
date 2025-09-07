%% STABLE MATPOWER SCRIPT TO GENERATE DYNAMIC 33-BUS DATASETS
% Version: 6.0 (Simplified for Stability and Reliability)
% Description: This script generates clean, stable dynamic datasets by simulating
% a single, clear event without the complex background variations that can
% cause power flow convergence failures. This approach is more robust for
% creating test data for AI and real-time applications.
% Author: Gemini
clc;
clear;
close all;
% --- 1. Setup and Configuration ---
define_constants;
% Configuration
num_timesteps = 300;      % Total number of time steps (increased for longer stream)
event_time = 150;         % The time step at which the disturbance occurs
fps = 10;                 % Frames per second (matches client/server rate)
num_datasets = 2;         % Generate two files: run1 and run2
% --- 2. Load the MATPOWER Case ---
disp('Loading the IEEE 33-bus case (case33bw)...');
mpc_base = loadcase('case33bw');
nbus = size(mpc_base.bus, 1);
% --- 3. Generate Multiple Datasets ---
for d = 1:num_datasets
    fprintf('\n--- Generating Stable Dataset %d ---\n', d);
    
    % --- Event Configuration (still random for variety) ---
    event_bus = randi([20, nbus]); 
    load_increase_mw = 1.8 + 0.5*rand();  % Random load increase (MW)
    load_increase_mvar = 0.9 + 0.3*rand(); % Random reactive load (MVAr)
    fprintf('Event: %.2f MW load increase at Bus %d at timestep %d.\n', load_increase_mw, event_bus, event_time);
    
    % --- Simulation Initialization ---
    all_results = cell(num_timesteps, 1);
    last_freq = 50.0; % Nominal frequency (Hz)
    start_time = datetime('2025-09-02 10:30:00'); % Use a fixed start time
    
    % --- Time-Stepping Simulation ---
    for i = 1:num_timesteps
        mpc_temp = mpc_base;
        
        % --- EVENT: Introduce sharp disturbance after event_time ---
        if i >= event_time
            mpc_temp.bus(event_bus, PD) = mpc_temp.bus(event_bus, PD) + load_increase_mw;
            mpc_temp.bus(event_bus, QD) = mpc_temp.bus(event_bus, QD) + load_increase_mvar;
        end
        
        % --- Solve Power Flow (No try-catch needed due to simpler physics) ---
        results = runpf(mpc_temp, mpoption('verbose', 0, 'out.all', 0));
        
        if ~results.success
            % This is now very unlikely, but it's good practice to check.
            error('Power flow failed to converge even with simplified model. Check case file or event magnitude.');
        end
        
        % Calculate and add Total P and Q Load
        total_pd = sum(results.bus(:, PD)); % Total Active Power Load
        total_qd = sum(results.bus(:, QD)); % Total Reactive Power Load
        
        % Timestamp
        current_time = start_time + seconds((i-1) / fps);
        timestamp = {datestr(current_time, 'yyyy-mm-dd HH:MM:SS.FFF')};
        
        % Add minor measurement noise to prevent constant columns
        vm_noise = 1e-5 * (rand(nbus, 1) - 0.5);
        va_noise = 1e-4 * (rand(nbus, 1) - 0.5);
        
        vm = num2cell(results.bus(:, VM)' + vm_noise');
        va = num2cell(results.bus(:, VA)' + va_noise');
        
        % --- KEY IMPROVEMENT: Simplified Frequency Dynamics ---
        % The system frequency is stable until the event, then dips and recovers.
        freq_now = 50.0;
        if i >= event_time
             time_since_event = (i - event_time) / fps;
             % A simple, clean exponential dip and recovery
             freq_dip = -0.15 * exp(-2.5 * time_since_event) * (1 - exp(-1.5*time_since_event));
             freq_now = freq_now + freq_dip;
        end
        freq_now = freq_now + (rand-0.5)*0.002; % Add tiny ambient noise
            
        rocof_now = (freq_now - last_freq) * fps; % Hz/s
        last_freq = freq_now;
        
        % Store results for this timestep
        all_results{i} = [timestamp, vm, va, {freq_now}, {rocof_now}, {total_pd}, {total_qd}];
    end
    
    % --- 4. Create and Save the CSV File ---
    headers = {'Timestamp'};
    headers = [headers, arrayfun(@(x) sprintf('VM_Bus_%d', x), 1:nbus, 'UniformOutput', false)];
    headers = [headers, arrayfun(@(x) sprintf('VA_Bus_%d', x), 1:nbus, 'UniformOutput', false)];
    headers = [headers, {'Freq_Bus_1', 'ROCOF_Bus_1', 'Total_P', 'Total_Q'}];
    
    results_table = cell2table(vertcat(all_results{:}), 'VariableNames', headers);
    
    filename = sprintf('dynamic_33bus_dataset_run%d.csv', d);
    writetable(results_table, filename);
    disp(['Successfully saved stable dataset: ', filename]);
end
disp('--- All datasets generated successfully. ---');
