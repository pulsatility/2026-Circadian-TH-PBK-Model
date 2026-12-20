function [vals, blue, src] = fT4_range_parameter(results, bounds, fig4_path, parameter, process)
% FT4_RANGE_PARAMETER One raw beta or alpha over the admissible points, and
% whether each point's fT4B phase falls inside the Figure 4 fT4B range
%
% vals is a column over the points kept by compute_fT3_source_contributions
% (fT3B phase window and PAR bounds). alpha is in hours. Conversion phases
% use the T3 perspective (alpha_T3_intrathyroidal, alpha_T3_RB); DNS uses
% alpha_T4_de_novo_synthesis. beta comes from select_beta_groups (T4 DNS
% fold; EC = RB fold). blue is true inside the Figure 4 range.
%
% Syntax:
%   [vals, blue, src] = fT4_range_parameter(results, bounds, fig4_path, 'alpha', 'IC')
%
% See also: compute_fT3_source_contributions, select_beta_groups,
%           load_figure4_t4_range

src = compute_fT3_source_contributions(results, bounds);
[t4min, t4max] = load_figure4_t4_range(fig4_path, bounds);
blue = src.fT4B_h(:) >= t4min/15 & src.fT4B_h(:) <= t4max/15;
k = find(strcmp(process, {'DNS', 'IC', 'EC'}));
if strcmp(parameter, 'alpha')
    f = {'alpha_T4_de_novo_synthesis', 'alpha_T3_intrathyroidal', 'alpha_T3_RB'};
    vals = reshape(results.inputs.phases.(f{k})(src.valid), [], 1) / 15;
else
    sel = select_beta_groups(results, bounds, fig4_path);
    assert(isequal(find(sel.valid_idx(:)), find(src.valid(:))), ...
        'fT4_range_parameter:mask', 'beta and source masks disagree');
    f = {'beta_de_novo', 'beta_intrathyroidal', 'beta_extrathyroidal'};
    vals = sel.(f{k})(:);
end
end
