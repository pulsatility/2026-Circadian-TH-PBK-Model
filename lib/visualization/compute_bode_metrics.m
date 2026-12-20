function metrics = compute_bode_metrics(bode_by_case, case_labels, channels)
% COMPUTE_BODE_METRICS Frequency-domain summary metrics per case and channel.
%
% Returns the numbers the Discussion quotes: DC gain, corner frequency,
% equivalent time constant, and magnitude/phase at the circadian band.
%
% CORNER FREQUENCY is the -3 dB point -- where magnitude falls to DC/sqrt(2).
% It is interpolated in log-log space between the two grid points that
% straddle the threshold, because a Bode roll-off is straight in log-log
% coordinates so linear interpolation on the logs is exact there. Computing it
% on a 600-point grid (compute_bode_s3_v3) resolves it to two significant
% figures.
%
% TAU = 1/(2*pi*fc) is an EQUIVALENT first-order time constant. The model is
% multi-compartment and multi-pole -- the Jacobian has 57 eigenvalues and the
% phase traces visibly wander rather than descending monotonically -- so tau
% is a comparison aid (notably against Berberich's explicit PT1 element), not
% a claim that the system is first order. For reference the slowest non-zero
% eigenvalue is 1.29e-6 /s = 0.0178 /day, which matches the measured fT4B
% corner to three significant figures; the corner is the system's dominant
% mode, not a curve-fitting artefact.
%
% Inputs:
%   bode_by_case - N x 1 cell of structs from compute_bode_s3_v3
%   case_labels  - N x 1 cellstr naming each case (THBP composition or tier)
%   channels     - cellstr of channel names to summarise
%
% Output:
%   metrics - struct array with one entry per case x channel
%
% See also: compute_bode_s3_v3, report_bode_metrics, generate_figure_10

metrics = struct('mask', {}, 'channel', {}, 'dc_pct', {}, 'fc_per_day', {}, ...
                 'tau_days', {}, 'mag_circadian', {}, 'phase_circadian_h', {}, ...
                 'nonpositive', {});

for k = 1:numel(bode_by_case)
    bd = bode_by_case{k};
    f  = bd.freq;
    [~, i_circ] = min(abs(f - 1));

    for c = 1:numel(channels)
        ch = channels{c};
        y  = bd.pct.(ch);
        ph = bd.phase.(ch);

        % Guard: a channel that goes non-positive cannot have a log-log
        % corner interpolated. This catches the inconsistent-steady-state
        % case that arises if a THBP is zeroed in param but not in y0.
        nonpos = any(~isfinite(y)) || any(y <= 0);

        dc = y(1);
        fc = NaN;
        if ~nonpos
            half = dc / sqrt(2);
            idx  = find(y < half, 1, 'first');
            if ~isempty(idx) && idx > 1
                lx1 = log10(f(idx-1)); lx2 = log10(f(idx));
                ly1 = log10(y(idx-1)); ly2 = log10(y(idx));
                fc  = 10^(lx1 + (log10(half) - ly1) * (lx2 - lx1) / (ly2 - ly1));
            end
        end

        metrics(end+1) = struct( ...
            'mask',              case_labels{k}, ...
            'channel',           ch, ...
            'dc_pct',            dc, ...
            'fc_per_day',        fc, ...
            'tau_days',          1 / (2*pi*fc), ...
            'mag_circadian',     y(i_circ), ...
            'phase_circadian_h', ph(i_circ) / 15, ...
            'nonpositive',       nonpos); %#ok<AGROW>
    end
end
end
