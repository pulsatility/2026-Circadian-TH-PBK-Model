function s = param_label(symbol, process)
% PARAM_LABEL Axis label for a circadian parameter, in the paper's one notation.
%
%   param_label('alpha', 'DNS')  ->  '\alpha_{DNS} (h)'
%   param_label('beta',  'DNS')  ->  '\beta_{T4 DNS}'
%   param_label('beta',  'IC')   ->  '\beta_{IC}'
%   param_label('alpha', '')     ->  '\alpha (h)'
%
% An empty process gives the bare symbol. Figures 3 and 4 use it for the
% single shared phase; they read '\alpha_{all} (h)' until 2026-12-16.
%
% THE CONVENTION (since 2026-12-04). The process is a subscript and the unit
% is the only bracket, so a label never reads '\alpha (DNS) (h)'. This is
% the notation the colorbars already used (log_{10}(\beta_{IC}/\beta_{EC})),
% so axis labels and colorbars now match.
%
% beta for DNS is the T4 DNS beta: in every scenario the sampled DNS beta
% is T4's, with T3 DNS fixed (generate_monte_carlo_parameters), and the
% manuscript writes "beta of T4 DNS". alpha for DNS is shared by T4 and T3
% DNS, so it stays plain DNS.
%
% See also: apply_figure_typography

switch lower(symbol)
    case 'alpha'
        if isempty(process)
            s = '\alpha (h)';
        else
            s = sprintf('\\alpha_{%s} (h)', process);
        end
    case 'beta'
        if strcmp(process, 'DNS'), process = 'T4 DNS'; end
        s = sprintf('\\beta_{%s}', process);
    otherwise
        error('param_label:symbol', 'Unknown symbol %s', symbol);
end
end
