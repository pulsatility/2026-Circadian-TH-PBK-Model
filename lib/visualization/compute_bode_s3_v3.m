function bd = compute_bode_s3_v3(results, sample_idx, freq_range, thbp_mask)
% COMPUTE_BODE_S3_V3 Bode magnitude (% steady state) and phase (deg) for one
% MC sample under one THBP composition, on a dense frequency grid.
%
% Thin wrapper over compute_bode_s3_v2 that raises the frequency resolution
% from 200 to 600 points. Figure 10 and Figures S4/S5 (descendants of the
% old 'Figure S3 v3') read corner frequencies off these
% curves by interpolation, and 200 points over 15 decades is too coarse to
% locate a -3 dB crossing to two significant figures.
%
% Inputs:
%   results     - Monte Carlo results struct (raw, i.e. no PHASE_MOD applied)
%   sample_idx  - MC sample index
%   freq_range  - [lo hi] log10 exponents of the frequency grid, 1/day
%   thbp_mask   - [TBG TTR ALB], 1 = keep, 0 = zero out (default [1 1 1])
%
% Returns:
%   bd.freq           - 1x600 frequency grid (1/day)
%   bd.pct.<field>    - magnitude as % of steady state, per output channel
%   bd.phase.<field>  - phase (deg), per output channel
%
% See also: compute_bode_s3_v2, generate_figure_10

if nargin < 4 || isempty(thbp_mask)
    thbp_mask = [1 1 1];
end

bd = compute_bode_s3_v2(results, sample_idx, freq_range, thbp_mask, 600);

end
