%% SADF CONFIGURATION FILE
% Description: Contains all settings for the SADF client application.
% Version: 2.4 (Synchronized with 5 fps server)

%% SIMULATION SETTINGS
SADF.verbose_info = true;
SADF.verbose_debug = true;
SADF.session_report = true;

% This is the maximum time the client will listen for data.
% The buffer should fill up in about 12 seconds (60 frames / 5 fps).
SADF.sim_time = 120; 

%% PMU/PDC CONNECTION SETTINGS
% These settings are for connecting to the MATLAB PMU server.

% Use commanded mode
SADF.com_mode = true;
% Use TCP protocol
SADF.protocol = 'tcp';

% --- Primary interface settings ---
SADF.ip_address_primary = '127.0.0.1';
SADF.port_primary = 4712;

% --- Secondary interface (not used for this setup) ---
SADF.ip_address_secondary = '192.168.1.2';
SADF.port_secondary = 6006;

% --- PMU/PDC device settings ---
SADF.device_id = 1000;
SADF.conf_fr_ver = 2;

% --- CRITICAL FRAME RATE SETTING ---
% This MUST match the 'frame_rate' in your run_pmu_server.m script.
SADF.FR = 5;
