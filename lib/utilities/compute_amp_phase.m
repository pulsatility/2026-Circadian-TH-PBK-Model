function [amp, phase_deg] = compute_amp_phase_last24(signal, tvec)
    % Compute relative amplitude & phase based on last 24 hours
    %
    % Inputs:
    %   signal    - vector of values
    %   tvec      - corresponding time in seconds
    %
    % Outputs:
    %   amp       - (peak - mesor)/mesor, relative amplitude in last 24h
    %   phase_deg - Time of peak expressed as degrees (0-360), where 0 deg = midnight
    %               (t=0 of the simulation window). 24h = 360 deg, so 1h = 15 deg.
    %
    % Phase conversion recipe:
    %   When used with run_time_domain_simulation (which applies a 50 deg clock
    %   offset so that TSH peaks at 02:40 AM), TSH appears at 40 deg in phase_deg
    %   (= 2h40m x 15 deg/h).
    %   To convert to hours RELATIVE TO TSH PEAK (negative = lags TSH):
    %
    %     phase_hours = mod(-(phase_deg - 40) / 15 + 12, 24) - 12;
    %
    %   Examples:
    %     phase_deg =  40  ->  0.00h  (peak at TSH, 02:40)
    %     phase_deg =  85  -> -3.00h  (peak 3h after TSH, 05:40)
    %     phase_deg = 355  -> +2.33h  (peak 2.33h before TSH, 00:20)
    %
    %   WARNING: Do NOT use this formula with run_time_domain_simulation_no_offset,
    %   which has a different clock reference. See plot_bode_vs_ode_scatter.m for
    %   the no-offset conversion used in Figure S3.
    
    % --- Convert 24 hours to seconds
    sec24 = 24*3600;
    
    % --- Find indices corresponding to last 24 hours
    t_end = tvec(end);
    idx24 = tvec >= (t_end - sec24);
    
    signal24 = signal(idx24);
    t24 = tvec(idx24);
    
    % --- Mesor (mean level)
    mesor = mean(signal24);
    
    % --- Amplitude: deviation from mesor, normalized by mesor
    [amp_raw, idx_max] = max(signal24);
    amp = (amp_raw - mesor) / mesor;
    
    % --- Phase: time from midnight (start of last day)
    t0 = t_end - sec24;            % start of last 24h
    time_from_midnight = t24(idx_max) - t0;  % seconds
    
    % Convert to degrees: 24h = 360 deg
    phase_deg = mod((time_from_midnight / sec24) * 360, 360);
end
