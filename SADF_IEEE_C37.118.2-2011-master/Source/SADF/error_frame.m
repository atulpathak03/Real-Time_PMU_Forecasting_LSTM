%% Project: MATLAB supported Synchro-measurement Application Development Framework (SADF)
% Author: Matija Naglic
% Email: m.naglic@tudelft.nl
% Version: 2.0
% Date: 08/01/2018
% Reference paper: M. Naglic, M. Popov, M. Van Der Meijden, V. Terzija, "Synchro-measurement Application Development Framework: an IEEE Standard C37.118.2-2011 Supported MATLAB Library", IEEE Transactions on Instrumentation & Measurements 
% Reference paper DOI: https://doi.org/10.1109/TIM.2018.2807000
% // Copyright (C) 2018   Matija Naglic     <m.naglic@tudelft.nl>
% //
% // This program is free software; you can redistribute it and/or modify
% // it under the terms of the GNU General Public License as published by
% // the Free Software Foundation; either version 3 of the License, or
% // (at your option) any later version.
% //
% // This program is distributed in the hope that it will be useful,
% // but WITHOUT ANY WARRANTY; without even the implied warranty of
% // MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% // GNU General Public License for more details.
% //
% // You should have received a copy of the GNU General Public License
% // along with this program; if not, see <http://www.gnu.org/licenses/>.
function error_frame(error_code, data_raw)
    global SADF DATA CFG_1 CFG_2_3 HDR
    
    switch error_code
        case 1
            DATA.counter_error = DATA.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 DATA, corrupted CRC']);
            end
        case 1.1
            DATA.counter_error = DATA.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 DATA, wrong IDCODE']);
            end
        case 1.2
            DATA.counter_discarded = DATA.counter_discarded + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 DATA, discarded (CFG-2/3 not received yet)']);
            end
        case 1.3
            DATA.counter_error = DATA.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 DATA, wrong IDCODE and discarded (CFG-2/3 not received yet)']);
            end
        case 2
            HDR.counter_error = HDR.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 HDR, corrupted CRC']);
            end
        case 2.1
            HDR.counter_error = HDR.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 HDR, wrong IDCODE']);
            end
        case 3
            CFG_1.counter_error = CFG_1.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 CFG-1, corrupted CRC']);
            end
        case 3.1
            CFG_1.counter_error = CFG_1.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 CFG-1, wrong IDCODE']);
            end
        case 4
            CFG_2_3.counter_error = CFG_2_3.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 CFG-2, corrupted CRC']);
            end
        case 4.1
            CFG_2_3.counter_error = CFG_2_3.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 CFG-2, wrong IDCODE']);
            end
        case 5
            CFG_2_3.counter_error = CFG_2_3.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 CFG-3, corrupted CRC']);
            end
        case 5.1
            CFG_2_3.counter_error = CFG_2_3.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - IEEE C37.118.2 CFG-3, wrong IDCODE']);
            end
        case 6
            SADF.counter_error = SADF.counter_error + 1;
            if (SADF.verbose_info || SADF.verbose_debug)
                disp([datestr(now, 'yyyy-mm-dd HH:MM:SS.FFF') '    RCV - Unknown TCP/UDP packet/frame']);
            end
    end
    
    if (SADF.verbose_debug)
        disp(['  Raw data received (hex): ' reshape(dec2hex(data_raw)',1,[])]);
        disp('_______________________________________________________________________________________________________');
        disp(' ');
    end
end
