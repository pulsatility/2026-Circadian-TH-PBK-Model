% SELECT_FIGURE9_SAMPLES
% Select 3 representative Monte Carlo samples for Figure 9 based on
% intrathyroidal vs extrathyroidal conversion pathway dominance.
%
% Selects one sample per tier (high intrathyroidal, balanced, high extrathyroidal)
% where the selection criterion is ODE-simulated fT3B amplitude closest to 5.6%.
%
% Tier definitions (intra_ratio = beta_intra / beta_RB):
%   High intrathyroidal: intra_ratio > 2
%   Balanced:            0.5 <= intra_ratio <= 2
%   High extrathyroidal: intra_ratio < 0.5
%
% Requires the Figure S3 ODE cache for the figure_6 run (all 17,092 valid
% samples; see load_ode_cache).
%
% After printing the selection table, generates figures 9a-e (plus 9f-j) for
% each of the 3 selected samples into separate output subfolders.

%% Setup paths
root_dir = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));  % workflows/utilities/<group>/ -> repo root

addpath(genpath(fullfile(root_dir, 'config')));
addpath(genpath(fullfile(root_dir, 'lib')));
addpath(genpath(fullfile(root_dir, 'models')));
rehash path

%% Load Monte Carlo results
dataset_file = fullfile(root_dir, 'data', 'paper', 'figure_6_simulation.mat');
if ~exist(dataset_file, 'file')
    error('Dataset not found: %s\nRun the Figure 6 Monte Carlo simulation first.', dataset_file);
end
fprintf('Loading results from %s ...\n', dataset_file);
results = load_monte_carlo_results(dataset_file);
results_raw = results;  % keep unPHASE_MOD'd copy for figure generation

%% Apply PHASE_MOD to phases — must match generate_figure_s3 so that
%% the valid filter yields the same n_valid as the S3 ODE cache (17,092).
phase_fields = fieldnames(results.outputs.phase_change);
for pf = 1:numel(phase_fields)
    field = phase_fields{pf};
    results.outputs.phase_change.(field) = ...
        arrayfun(@PHASE_MOD, results.outputs.phase_change.(field));
end

%% Select 3 representative samples using shared selection logic
[mc_intra, mc_balanced, mc_extra] = select_tier_samples(results);

%% Load ODE cache for reporting (still needed for summary table below)
bounds      = config_filtering_bounds();
fT3B_phase  = results.outputs.phase_change.fT3B;
PAR_bode    = results.derived.fT3_to_fT4_ratio;

valid_mask  = (fT3B_phase >= bounds.fT3B_phase_min & fT3B_phase <= bounds.fT3B_phase_max) & ...
              (PAR_bode   >= bounds.ratio_min       & PAR_bode   <= bounds.ratio_max);
valid_idx   = find(valid_mask);
n_valid     = numel(valid_idx);

c = load_ode_cache(valid_idx, numel(valid_mask));
if isempty(c)
    error('No ODE cache matches the figure_6 run. Draw Figure S3 first (reproduce_paper(Figures="S3")); it writes one.');
end

ode_fT3B_pct = c.ode_fT3B * 100;
ode_fT4B_pct = c.ode_fT4B * 100;

beta_intra  = results.inputs.amplitudes.beta_T4_to_T3_intrathyroidal_fold(valid_idx)';
beta_RB     = results.inputs.amplitudes.beta_T4_to_T3_RB_fold(valid_idx)';
intra_ratio = beta_intra ./ beta_RB;

vi_intra    = find(valid_idx == mc_intra, 1);
vi_balanced = find(valid_idx == mc_balanced, 1);
vi_extra    = find(valid_idx == mc_extra, 1);

%% Gather Bode values for the selected indices
bode_fT3B_pct = results.outputs.percentage_change.fT3B * 100;
bode_fT4B_pct = results.outputs.percentage_change.fT4B * 100;

%% Print summary table
fprintf('=== Figure 9 Sample Selection (ODE-based, T3 target = %.1f%%) ===\n\n', target_fT3B);
hdr = '%-22s  %9s  %11s  %12s  %12s  %13s  %13s';
row = '%-22s  %9d  %11.3f  %12.3f  %12.3f  %13.3f  %13.3f';
sep = repmat('-', 1, 97);
fprintf([hdr '\n'], 'Pool', 'MC Index', 'intra_ratio', 'ODE fT3B(%)', 'ODE fT4B(%)', 'Bode fT3B(%)', 'Bode fT4B(%)');
fprintf('%s\n', sep);
fprintf([row '\n'], 'High intrathyroid', mc_intra,    intra_ratio(vi_intra),    ode_fT3B_pct(vi_intra),    ode_fT4B_pct(vi_intra),    bode_fT3B_pct(mc_intra),    bode_fT4B_pct(mc_intra));
fprintf([row '\n'], 'Balanced',          mc_balanced, intra_ratio(vi_balanced), ode_fT3B_pct(vi_balanced), ode_fT4B_pct(vi_balanced), bode_fT3B_pct(mc_balanced), bode_fT4B_pct(mc_balanced));
fprintf([row '\n'], 'High extrath.',     mc_extra,    intra_ratio(vi_extra),    ode_fT3B_pct(vi_extra),    ode_fT4B_pct(vi_extra),    bode_fT3B_pct(mc_extra),    bode_fT4B_pct(mc_extra));
fprintf('%s\n\n', sep);

fprintf('sample_idx values: [%d, %d, %d]\n\n', mc_intra, mc_balanced, mc_extra);

%% Generate figures 9a-e for each selected sample
output_base = fullfile(root_dir, 'outputs', 'exploratory', 'figure_9_sample_selection');

sample_info = { ...
    mc_intra,    'sample_intra',    'intra',    'High Intrathyroidal'; ...
    mc_balanced, 'sample_balanced', 'balanced', 'Balanced'; ...
    mc_extra,    'sample_extra',    'extra',    'High Extrathyroidal' };

%% Pre-pass: run all 3 ODE sims to compute global max_frac across all scenarios
ode_cache = cell(size(sample_info, 1), 1);
global_max_frac = 0;
for k = 1:size(sample_info, 1)
    mc_k = sample_info{k,1};
    [t_k, y_k, ~, ~, ~, ~, proc_k] = run_time_domain_simulation(results_raw, mc_k);
    ode_cache{k} = struct('t_out', t_k, 'y_out', y_k, 'proc', proc_k);
    t_h_k  = t_k / 3600;
    last24k = t_h_k >= (t_h_k(end) - 24);
    for si = [1, 5, 34, 35, 44, 45]
        ss = y_k(last24k, si);
        frac = ((max(ss) - min(ss)) / 2) / mean(ss);
        global_max_frac = max(global_max_frac, frac);
    end
end
global_max_frac = global_max_frac * 1.2;
fprintf('Global Y-axis span (all 8a–8c): ±%.2f%% of mesor (max_frac=%.4f)\n', global_max_frac * 100, global_max_frac);

for k = 1:size(sample_info, 1)
    mc_idx    = sample_info{k,1};
    subfolder = sample_info{k,2};
    suffix    = sample_info{k,3};
    label     = sample_info{k,4};

    out_folder = fullfile(output_base, subfolder, 'figure_9');
    if ~exist(out_folder, 'dir')
        mkdir(out_folder);
    end

    fprintf('\n--- Generating Figures 8a-e for %s (MC index %d) ---\n', label, mc_idx);

    %% Use cached ODE simulation output
    t_out   = ode_cache{k}.t_out;
    y_out   = ode_cache{k}.y_out;
    proc    = ode_cache{k}.proc;
    t_hours = t_out / 3600;

    %% Print ODE amplitude & phase table
    curve_labels = {'fT4 Blood', 'fT3 Blood', 'T4 RB Tissue', 'T3 RB Tissue', ...
                    'T4 Liver Tissue', 'T3 Liver Tissue'};
    curve_cols   = [1, 5, 34, 35, 44, 45];
    bode_fields  = {'fT4B', 'fT3B', 'T4RBT', 'T3RBT', 'T4LT', 'T3LT'};
    fprintf('\n=== ODE Amplitude & Phase — %s (MC %d) ===\n', label, mc_idx);
    fprintf('%-18s  %10s  %12s  %16s  %14s  %14s\n', ...
        'Output', 'Clock(h)', 'ODE Amp(%)', 'Phase re TSH(h)', 'Bode Amp(%)', 'Bode Phase(h)');
    fprintf('%s\n', repmat('-', 1, 90));
    for ci = 1:numel(curve_cols)
        [amp, phase_deg] = compute_amp_phase(y_out(:, curve_cols(ci)), t_out);
        clock_hours      = phase_deg / 15;
        phase_hours      = mod(-(phase_deg - 40) / 15 + 12, 24) - 12;
        bode_amp         = results.outputs.percentage_change.(bode_fields{ci})(mc_idx) * 100;
        bode_phase_hours = results.outputs.phase_change.(bode_fields{ci})(mc_idx) / 15;
        fprintf('%-18s  %10.2f  %12.4f  %16.2f  %14.4f  %14.2f\n', ...
            curve_labels{ci}, clock_hours, amp * 100, phase_hours, bode_amp, bode_phase_hours);
    end
    fprintf('%s\n', repmat('-', 1, 90));

    %% 8a — Body blood sine wave
    tsh_norm = sin(2*pi*(t_hours/24 - 40/360 + 0.25));
    fig = plot_sine_wave_dual_axis_ode(t_hours, y_out(:,1), y_out(:,5), ...
        'T4Label', 'fT4 Blood', 'T3Label', 'fT3 Blood', 'MaxFrac', global_max_frac, ...
        'TshSignal', tsh_norm);
    savefig(fig, fullfile(out_folder, ['Figure_9a_body_blood_sine_wave_' suffix '.fig']));
    close(fig);
    fprintf('Saved 8a\n');

    %% 8b — RB tissue sine wave
    fig = plot_sine_wave_dual_axis_ode(t_hours, y_out(:,34), y_out(:,35), ...
        'T4Label', 'T4 RB Tissue', 'T3Label', 'T3 RB Tissue', 'MaxFrac', global_max_frac);
    savefig(fig, fullfile(out_folder, ['Figure_9b_RB_tissue_sine_wave_' suffix '.fig']));
    close(fig);
    fprintf('Saved 8b\n');

    %% 8c — Liver tissue sine wave
    fig = plot_sine_wave_dual_axis_ode(t_hours, y_out(:,44), y_out(:,45), ...
        'T4Label', 'T4 Liver Tissue', 'T3Label', 'T3 Liver Tissue', 'MaxFrac', global_max_frac);
    savefig(fig, fullfile(out_folder, ['Figure_9c_liver_tissue_sine_wave_' suffix '.fig']));
    close(fig);
    fprintf('Saved 8c\n');

    %% 8d — Bode frequency response (3 separate figures, one per compartment)
    fig = plot_bode_frequency_response(results_raw, mc_idx, ...
        {struct('t4', 'fT4B', 't3', 'fT3B', 'label', 'Body Blood')});
    savefig(fig, fullfile(out_folder, ['Figure_9d_bode_body_blood_' suffix '.fig']));
    close(fig);

    fig = plot_bode_frequency_response(results_raw, mc_idx, ...
        {struct('t4', 'T4RBT', 't3', 'T3RBT', 'label', 'RB Tissue')});
    savefig(fig, fullfile(out_folder, ['Figure_9d_bode_RB_tissue_' suffix '.fig']));
    close(fig);

    fig = plot_bode_frequency_response(results_raw, mc_idx, ...
        {struct('t4', 'T4LT', 't3', 'T3LT', 'label', 'Liver Tissue')});
    savefig(fig, fullfile(out_folder, ['Figure_9d_bode_liver_tissue_' suffix '.fig']));
    close(fig);
    fprintf('Saved 8d (3 files)\n');

    %% 8e — Parameter oscillations
    fig = plot_parameter_oscillations(t_hours, proc);
    savefig(fig, fullfile(out_folder, ['Figure_9e_parameter_oscillations_' suffix '.fig']));
    close(fig);
    fprintf('Saved 8e\n');
end

fprintf('\n=== Done ===\n');
fprintf('Figures saved to:\n');
for k = 1:size(sample_info, 1)
    fprintf('  %s\n', fullfile(output_base, sample_info{k,2}, 'figure_9'));
end

%% Generate Figures 7, 8, S2 scatter panels and overlay the 3 tier samples
fprintf('\n=== Generating annotated Figures 7, 8, S2 with tier samples overlaid ===\n');
bounds = config_filtering_bounds();

[fig6b, fig6c, fig6e, fig6f] = plot_tissue_phase_magnitude_relationships(results, 'Bounds', bounds);
[fig7b, fig7c, fig7e, fig7f] = plot_liver_tissue_phase_magnitude_relationships(results, 'Bounds', bounds);
[figs1a, figs1b, figs1c, figs1d] = plot_liver_rb_tissue_relationships(results, 'Bounds', bounds);

% Extract full data vectors (results already has PHASE_MOD applied)
fT4B_ph     = results.outputs.phase_change.fT4B;
fT3B_ph     = results.outputs.phase_change.fT3B;
T4RBT_ph    = results.outputs.phase_change.T4RBT;
T3RBT_ph    = results.outputs.phase_change.T3RBT;
T4LT_ph     = results.outputs.phase_change.T4LT;
T3LT_ph     = results.outputs.phase_change.T3LT;
% percentage_change is a fraction; the panels plot percent, so scale to match
fT4B_pct_v  = results.outputs.percentage_change.fT4B * 100;
fT3B_pct_v  = results.outputs.percentage_change.fT3B * 100;
T4RBT_pct_v = results.outputs.percentage_change.T4RBT * 100;
T3RBT_pct_v = results.outputs.percentage_change.T3RBT * 100;
T4LT_pct_v  = results.outputs.percentage_change.T4LT * 100;
T3LT_pct_v  = results.outputs.percentage_change.T3LT * 100;

% Build panels spec — one entry per scatter figure
figs_list   = {fig6b,          fig6c,         fig6e,         fig6f,        ...
               fig7b,          fig7c,         fig7e,         fig7f,        ...
               figs1a,         figs1b,        figs1c,        figs1d};
x_data_list = {fT4B_ph/15,    fT4B_pct_v,    fT3B_ph/15,   fT3B_pct_v,   ...
               fT4B_ph/15,    fT4B_pct_v,    fT3B_ph/15,   fT3B_pct_v,   ...
               T4RBT_ph/15,   T4RBT_pct_v,   T3RBT_ph/15,  T3RBT_pct_v};
y_data_list = {T4RBT_ph/15,   T4RBT_pct_v,   T3RBT_ph/15,  T3RBT_pct_v,  ...
               T4LT_ph/15,    T4LT_pct_v,    T3LT_ph/15,   T3LT_pct_v,   ...
               T4LT_ph/15,    T4LT_pct_v,    T3LT_ph/15,   T3LT_pct_v};

panels = struct('fig', figs_list, 'x_data', x_data_list, 'y_data', y_data_list);

% Tier colors: magenta (intra), grey (balanced), cerulean (extra)
sample_info_overlay = { ...
    mc_intra,    'intra',    [0.10 0.65 0.85]; ...
    mc_balanced, 'balanced', [0.60 0.60 0.60]; ...
    mc_extra,    'extra',    [0.80 0.15 0.45] };

overlay_figure9_samples(panels, sample_info_overlay);

% Save annotated figures
out_overlay = fullfile(output_base, 'overlay');
if ~exist(out_overlay, 'dir'), mkdir(out_overlay); end
panel_names = {'Figure_7b', 'Figure_7c', 'Figure_7e', 'Figure_7f', ...
               'Figure_8b', 'Figure_8c', 'Figure_8e', 'Figure_8f', ...
               'Figure_S2a', 'Figure_S2b', 'Figure_S2c', 'Figure_S2d'};
for i = 1:numel(panels)
    savefig(panels(i).fig, fullfile(out_overlay, [panel_names{i} '_annotated.fig']));
    close(panels(i).fig);
end
fprintf('Annotated figures saved to: %s\n', out_overlay);

