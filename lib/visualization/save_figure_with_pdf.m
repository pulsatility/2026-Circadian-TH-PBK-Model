function save_figure_with_pdf(fig_handle, filepath)
% SAVE_FIGURE_WITH_PDF Save figure as .fig file
%
% Saves a MATLAB figure as .fig file (editable MATLAB format).
% Automatically creates output directory if it doesn't exist.
%
% Inputs:
%   fig_handle - Figure handle to save
%   filepath   - Path to .fig file
%
% Output:
%   None (creates file on disk)
%
% Example:
%   fig = figure;
%   plot(1:10);
%   save_figure_with_pdf(fig, 'output/results/my_plot.fig');
%
% See also: create_compass_plot, saveas

% Extract folder path from filepath
[folder, ~, ~] = fileparts(filepath);

% Create directory if it doesn't exist
if ~isempty(folder) && ~exist(folder, 'dir')
    mkdir(folder);
end

% Save as .fig (editable MATLAB format)
saveas(fig_handle, filepath);

end
