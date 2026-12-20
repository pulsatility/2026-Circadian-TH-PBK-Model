function report_bode_metrics(metrics)
% REPORT_BODE_METRICS Print a frequency-domain metrics table to the console.
%
% Companion to compute_bode_metrics; keeps the console format identical
% across Figures 9, S4 and S5.
%
% See also: compute_bode_metrics, generate_figure_10

fprintf('%-20s %-7s %9s %11s %10s %11s %11s %6s\n', ...
    'case', 'channel', 'DC(%)', 'fc(1/day)', 'tau(day)', 'mag@1/day', 'ph@1/day(h)', 'neg');
for m = 1:numel(metrics)
    fprintf('%-20s %-7s %9.4g %11.4g %10.4g %11.4g %11.3f %6d\n', ...
        metrics(m).mask, metrics(m).channel, metrics(m).dc_pct, ...
        metrics(m).fc_per_day, metrics(m).tau_days, ...
        metrics(m).mag_circadian, metrics(m).phase_circadian_h, ...
        metrics(m).nonpositive);
end
fprintf('\n');
end
