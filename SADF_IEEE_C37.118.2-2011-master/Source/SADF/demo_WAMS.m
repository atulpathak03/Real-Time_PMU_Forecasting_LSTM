function demo_WAMS()
    global DATA CFG_2_3 demo

    if ~isfield(demo,'window')   % demo VAR initialisation
        figure('units', 'normalized', 'outerposition', [0 0 1 1], ...
               'name','Synchro-measurement Application Development Framework');
        demo.window = 50; % display_samples
        demo.phasor = 1;
        demo.processed = 0;
    end

    if DATA.index_max > demo.processed  % Check for new data
        demo.processed = DATA.index_max;
        clf;
        hold on;
        title_plot = [];

        for i = 1:CFG_2_3.Num_PMU(CFG_2_3.counter, 1)
            if DATA.index_max <= demo.window
                demo.dataset = [DATA.TimeStamp(1:DATA.index_max,1), ...
                                DATA.Magnitude(1:DATA.index_max,demo.phasor,i)];
            else
                idx_start = DATA.index_max - demo.window + 1;
                demo.dataset = [DATA.TimeStamp(idx_start:DATA.index_max,1), ...
                                DATA.Magnitude(idx_start:DATA.index_max,demo.phasor,i)];
            end

            % Plot only non-NaN values
            valid_rows = ~isnan(demo.dataset(:,1)) & ~isnan(demo.dataset(:,2));
            stairs(demo.dataset(valid_rows,1), demo.dataset(valid_rows,2));
            title_plot = [title_plot, ...
                          strtrim(char(CFG_2_3.Station_Name(:, i))'), ...
                          ' - ', ...
                          strtrim(char(CFG_2_3.PMUsPhasorName(:, demo.phasor, i))'), ', '];
        end

        % Axis formatting
        ax = gca;

        % Extract timestamp
        ts = demo.dataset(~isnan(demo.dataset(:,1)),1);

        % Ensure strictly increasing and valid XTick values
        if isdatetime(ts)
            ts = sort(unique(ts(:)));
            if numel(ts) >= 2 && ts(1) < ts(end)
                ax.XLim = [ts(1), ts(end)];
                ax.XTick = linspace(ts(1), ts(end), min(10, numel(ts)));
                ax.XAxis.TickLabelFormat = 'dd-MM-yyyy HH:mm:ss.SSS';
            end
        else
            ts_num = sort(unique(datenum(ts)));
            if numel(ts_num) >= 2 && ts_num(1) < ts_num(end)
                ax.XLim = [ts_num(1), ts_num(end)];
                ax.XTick = linspace(ts_num(1), ts_num(end), min(10, numel(ts_num)));
                datetick('x', 'dd-mm-yyyy HH:MM:SS.FFF', 'keeplimits', 'keepticks');
            end
        end

        % Label axes
        if CFG_2_3.PMUsPhasorUnit(1, demo.phasor, i) == 1
            pmu_unit = 'current magnitude (I)';
        else
            pmu_unit = 'voltage magnitude (V)';
        end

        xlabel('timestamp (UTC)');
        ylabel(pmu_unit);
        title(['Online Monitoring: ', title_plot])
        grid on

        % Final formatting
        set(gca, 'XMinorTick', 'on', 'YMinorTick', 'on', 'XTickLabelRotation', 45);
        set(findall(gca, 'Type', 'Line'), 'LineWidth', 1);
        drawnow;
    end
end
