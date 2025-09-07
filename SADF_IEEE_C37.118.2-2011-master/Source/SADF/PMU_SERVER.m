%% PMU Server - Simplified for Data Streaming Only
% Version: 2.5 (True Real-Time Simulator)
% Description: This version generates synthetic timestamps in real-time,
% starting from the moment the stream is requested. It ignores the
% timestamps in the source CSV, creating a perfectly paced and
% continuous data stream that mimics a live PMU.
% Author: Gemini
clc; clear; close all;
clear server;
delete(tcpserverfind);
% Globals
global dataTable pmu_id_code frame_rate num_phasors clientSocket data_index streaming_active stream_start_time;
%% --- User Settings ---
csv_filename = 'dynamic_33bus_dataset_run2.csv';
server_port  = 4712;
pmu_id_code  = 1000;
frame_rate   = 5;   % CRITICAL: Must match the client (SADF_settings.m)
num_phasors  = 33;   % 33-bus system
%% --- Load Historical Data for Phasor Values ---
disp('Loading dynamic dataset from CSV...');
try
    opts = detectImportOptions(csv_filename, 'PreserveVariableNames', true);
    opts = setvartype(opts, 'Timestamp', 'string');
    T = readtable(csv_filename, opts);
    disp('Loaded file successfully.');
catch ME
    error('Could not read file %s. Error: %s', csv_filename, ME.message);
end
% Sanitize variable names
vn = string(T.Properties.VariableNames);
vn = strtrim(vn);
vn = regexprep(vn, '\s+', '_');
vn = regexprep(vn, '[^A-Za-z0-9_]', '_');
T.Properties.VariableNames = cellstr(vn);
dataTable = T;
fprintf('Historical data loaded. Total rows: %d. Note: Timestamps from this file will be ignored.\n', height(dataTable));
%% --- Initialize Server State ---
data_index = 1;
streaming_active = false;
stream_start_time = []; % Will be set when streaming begins
%% --- Start Server ---
disp(['Starting PMU server on port ', num2str(server_port)]);
server = tcpserver("0.0.0.0", server_port, "ConnectionChangedFcn", @onClientChange);
disp('Server is running. Waiting for SADF client to connect...');
%% ---------------- Event: Client Connection Changed ----------------
function onClientChange(src, ~)
    global clientSocket streaming_active
    if src.Connected
        disp("Client connected.");
        clientSocket = src;
        handleClient();
    else
        disp("Client disconnected.");
        clientSocket = [];
        streaming_active = false;
    end
end
%% ---------------- Main Command Handler Loop ----------------
function handleClient()
    global clientSocket streaming_active stream_start_time
    while ~isempty(clientSocket) && clientSocket.Connected
        try
            if clientSocket.NumBytesAvailable < 16
                pause(0.1); continue;
            end
            header_part = read(clientSocket, 4, "uint8");
            frame_size  = swapbytes(typecast(uint8(header_part(3:4)), 'uint16'));
            if frame_size < 16 || frame_size > 1024
                if clientSocket.NumBytesAvailable > 0, read(clientSocket, clientSocket.NumBytesAvailable); end
                continue;
            end
            while clientSocket.Connected && clientSocket.NumBytesAvailable < (frame_size - 4)
                pause(0.01);
            end
            if ~clientSocket.Connected, break; end
            
            body_part = read(clientSocket, frame_size - 4, "uint8");
            raw_frame = [header_part, body_part];
            
            rx_crc = swapbytes(typecast(uint8(raw_frame(end-1:end)), 'uint16'));
            calc_crc = crc_client_compatible(raw_frame(1:end-2));
            if rx_crc ~= calc_crc, continue; end
            
            sync_word = swapbytes(typecast(uint8(raw_frame(1:2)), 'uint16'));
            if sync_word ~= uint16(hex2dec('AA41')), continue; end
            
            command = swapbytes(typecast(uint8(raw_frame(15:16)), 'uint16'));
            switch command
                case 2 % Turn On Data Stream
                    if ~streaming_active
                        disp('CMD: Turn On Data Stream');
                        streaming_active = true;
                        stream_start_time = datetime('now', 'TimeZone', 'UTC'); % Set the zero-hour for timestamps
                        stream_data();
                    end
                case 8 % Turn Off Data Stream
                    disp('CMD: Turn Off Data Stream');
                    streaming_active = false;
                case 1000 % Custom SADF Handshake
                    disp('CMD: SADF Handshake');
                    write(clientSocket, build_hdr_frame(), "uint8"); pause(0.03);
                    write(clientSocket, build_cfg1_frame(), "uint8"); pause(0.03);
                    write(clientSocket, build_cfg2_frame(), "uint8"); pause(0.03);
                    write(clientSocket, build_cfg3_frame(), "uint8");
                otherwise
                    if command == 3, disp('CMD: Send HDR'); write(clientSocket, build_hdr_frame(), "uint8"); end
                    if command == 4, disp('CMD: Send CFG-1'); write(clientSocket, build_cfg1_frame(), "uint8"); end
                    if command == 5, disp('CMD: Send CFG-2'); write(clientSocket, build_cfg2_frame(), "uint8"); end
                    if command == 6, disp('CMD: Send CFG-3'); write(clientSocket, build_cfg3_frame(), "uint8"); end
            end
        catch ME
            fprintf('Error in handleClient: %s\n', ME.message);
            streaming_active = false;
            break;
        end
    end
end
%% ---------------- Data Streaming Function ----------------
function stream_data()
    global dataTable num_phasors frame_rate clientSocket data_index streaming_active stream_start_time;
    if isempty(clientSocket) || ~clientSocket.Connected, return; end
    
    disp('Starting true real-time data stream simulation...');
    frame_count = 0;
    while streaming_active
        if isempty(clientSocket) || ~clientSocket.Connected
            disp('Client disconnected during stream.');
            streaming_active = false;
            return;
        end
        
        row  = dataTable(data_index,:);
        
        body = u16be(0); % STAT word (all good)
        for k = 1:num_phasors
            vm = single(row.(sprintf('VM_Bus_%d', k))); if isnan(vm), vm=0; end
            va = single(row.(sprintf('VA_Bus_%d', k))); if isnan(va), va=0; end
            body = [body, u32be(typecast(vm, 'uint32')), u32be(typecast(va*pi/180, 'uint32'))]; %#ok<AGROW>
        end
        freq  = single(row.Freq_Bus_1);  if isnan(freq),  freq=0;  end
        rocof = single(row.ROCOF_Bus_1); if isnan(rocof), rocof=0; end
        body = [body, u32be(typecast(freq, 'uint32')), u32be(typecast(rocof, 'uint32'))];
        
        % #################### MODIFICATION START ####################
        % Generate a new, synthetic timestamp for each frame in real-time
        time_offset = seconds(frame_count / frame_rate);
        current_timestamp = stream_start_time + time_offset;
        posix_time = posixtime(current_timestamp);
        % #################### MODIFICATION END ######################

        frame = build_frame_with_body(hex2dec('AA01'), body, posix_time);
        try
            write(clientSocket, frame, "uint8");
        catch
            disp('Write failed. Closing connection.');
            streaming_active = false; 
            return;
        end
        
        data_index = data_index + 1;
        frame_count = frame_count + 1;
        if data_index > height(dataTable)
            data_index = 1; % Loop back to the start of the source data
            disp('End of source data file reached. Looping phasor values...');
        end
        
        pause(1/frame_rate);
    end
    disp('Data stream stopped.');
end
%% ---------------- Frame Builder Functions (Unchanged) ----------------
function frame = build_frame_with_body(sync_word, body, posix_time)
    global pmu_id_code;
    if nargin < 3, header = build_common_header(sync_word, pmu_id_code);
    else, header = build_common_header(sync_word, pmu_id_code, posix_time); end
    frame_wo_crc = [header, body];
    frame_wo_crc(3:4) = u16be(uint16(numel(frame_wo_crc) + 2)); % Update length
    crc = u16be(crc_client_compatible(frame_wo_crc));
    frame = [frame_wo_crc, crc];
end
function header = build_common_header(sync_word, idcode, posix_time)
    if nargin < 3, posix_time = posixtime(datetime('now','TimeZone','UTC')); end
    soc = uint32(floor(posix_time));
    frac = uint32(round((posix_time - floor(posix_time))*1e6));
    fracsec = bitor(bitshift(min(frac, 999999), 8), uint32(0));
    header = [u16be(sync_word), u16be(0), u16be(idcode), u32be(soc), u32be(fracsec)];
end
function frame = build_hdr_frame()
    frame = build_frame_with_body(hex2dec('AA11'), uint8('MATLAB PMU Server v2.5'));
end
function frame = build_cfg1_frame()
    frame = build_cfg2_frame(); frame(1:2) = u16be(hex2dec('AA21'));
    frame(end-1:end) = u16be(crc_client_compatible(frame(1:end-2)));
end
function frame = build_cfg2_frame()
    global pmu_id_code frame_rate num_phasors;
    body = [u32be(1e6), u16be(1)]; FORMAT = uint16(15);
    body = [body, pad16('CSV 33Bus System'), u16be(pmu_id_code), u16be(FORMAT)];
    body = [body, u16be(num_phasors), u16be(0), u16be(0)];
    for k = 1:num_phasors, body = [body, pad16(sprintf('Bus %02d V', k))]; end %#ok<AGROW>
    for k = 1:num_phasors, body = [body, u32be(1)]; end
    body = [body, u16be(50), u16be(1), u16be(frame_rate)];
    frame = build_frame_with_body(hex2dec('AA31'), body);
end
function frame = build_cfg3_frame()
    frame = build_frame_with_body(hex2dec('AA51'), []);
end
%% ---------------- Utility Functions (Unchanged) ----------------
function out = pad16(txt)
    t = uint8(txt); out = [t(1:min(16, end)), repmat(uint8(32), 1, 16 - numel(t))];
end
function b = u16be(x), b = typecast(swapbytes(uint16(x)), 'uint8'); end
function b = u32be(x), b = typecast(swapbytes(uint32(x)), 'uint8'); end
% NOTE: You still need the 'crc_client_compatible.m' function in your MATLAB path.

