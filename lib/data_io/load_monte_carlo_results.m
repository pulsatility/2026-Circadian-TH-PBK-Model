function results = load_monte_carlo_results(filename, varargin)
% LOAD_MONTE_CARLO_RESULTS Load Monte Carlo Bode analysis results
%
% Loads Monte Carlo results from .mat files and handles both:
% - Structured format: Contains 'results' structure
% - Legacy format: Contains individual variable arrays
%
% Syntax:
%   results = load_monte_carlo_results('data.mat')
%   results = load_monte_carlo_results('data.mat', 'Format', 'legacy')
%   results = load_monte_carlo_results('data.mat', 'ApplyPhaseMod', true)
%
% Inputs:
%   filename - Name or path to .mat file (with or without .mat extension)
%
% Optional Name-Value Pairs:
%   'Format' - 'auto' (default), 'structured', 'legacy'
%   'ApplyPhaseMod' - Apply PHASE_MOD to wrap phases (default: false)
%
% Outputs:
%   results - Structured results (same format as run_bode_monte_carlo output)
%       .inputs.amplitudes      - Beta fold-change values
%       .inputs.phases          - Alpha phase values (degrees)
%       .inputs.metadata        - Generation metadata (if available)
%       .outputs.percentage_change - Percentage changes for all compartments
%       .outputs.phase_change   - Phase changes for all compartments
%       .derived.fT3_to_fT4_ratio      - Calculated fT3:fT4 ratio (blood)
%       .derived.T3_to_T4_RB_ratio     - Calculated T3:T4 ratio (RB tissue)
%       .derived.T3_to_T4_liver_ratio  - Calculated T3:T4 ratio (liver tissue)
%       .metadata               - Analysis metadata
%
% Example:
%   % Load new format
%   results = load_monte_carlo_results('figure_three_scenario_simulation.mat');
%
%   % Load legacy format from Old folders
%   results = load_monte_carlo_results('Shunt_T3_T4_de_novo_same_phase_1m.mat');
%
% See also: run_bode_monte_carlo, convert_legacy_results

%% Parse inputs
p = inputParser;
addRequired(p, 'filename', @(x) ischar(x) || isstring(x));
addParameter(p, 'Format', 'auto', @(x) ismember(x, {'auto', 'structured', 'legacy'}));
addParameter(p, 'ApplyPhaseMod', false, @islogical);
parse(p, filename, varargin{:});

filename = char(filename);

% Add .mat extension if not present
if ~endsWith(filename, '.mat')
    filename = [filename '.mat'];
end

% Check if file exists
if ~isfile(filename)
    error('File not found: %s', filename);
end

%% Load data
fprintf('Loading: %s\n', filename);
data = load(filename);

%% Detect format and convert if needed
format_type = p.Results.Format;

if strcmp(format_type, 'auto')
    % Auto-detect format
    if isfield(data, 'results')
        format_type = 'structured';
    elseif isfield(data, 'percentage_change_fT4B') || isfield(data, 'phase_change_fT4B')
        format_type = 'legacy';
    else
        error('Unknown data format in file: %s\nExpected either ''results'' structure or legacy variable arrays', filename);
    end
end

%% Extract results based on format
switch format_type
    case 'structured'
        % Structured format
        results = data.results;
        fprintf('Format: Structured\n');

    case 'legacy'
        % Legacy format (individual variables)
        fprintf('Format: Legacy - Converting to structured format...\n');
        results = convert_legacy_results(data);
        fprintf('Conversion complete\n');

    otherwise
        error('Invalid format type: %s', format_type);
end

%% Apply phase modulation if requested
if p.Results.ApplyPhaseMod
    fprintf('Applying phase modulation (wrapping to [-180, 180])...\n');
    phase_fields = fieldnames(results.outputs.phase_change);

    for i = 1:length(phase_fields)
        field = phase_fields{i};
        results.outputs.phase_change.(field) = ...
            arrayfun(@PHASE_MOD, results.outputs.phase_change.(field));
    end

    fprintf('Phase modulation applied to %d outputs\n', length(phase_fields));
end

%% Display summary
n_samples = length(results.outputs.phase_change.fT4B);
fprintf('Loaded %d Monte Carlo samples\n', n_samples);

if isfield(results.inputs, 'metadata') && isfield(results.inputs.metadata, 'scenario')
    fprintf('Scenario: %s\n', results.inputs.metadata.scenario);
end

fprintf('Loading complete\n\n');

end
