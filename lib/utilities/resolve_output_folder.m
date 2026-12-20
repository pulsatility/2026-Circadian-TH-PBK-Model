function abs_folder = resolve_output_folder(output_folder)
% RESOLVE_OUTPUT_FOLDER Turn an OutputFolder option into an absolute path.
%
% A relative folder (the common case -- every generator defaults to 'outputs')
% resolves against the REPO ROOT, not pwd. An absolute path is passed through
% untouched, so a caller that deliberately writes somewhere else still wins.
%
% Resolving against pwd was the old behavior and it split the repo in two:
% running from the root wrote outputs/, running from workflows/ wrote
% workflows/outputs/. Both trees claimed to hold "the" figures. See repo_root.
%
% Syntax:
%   abs_folder = resolve_output_folder(output_folder)
%
% Inputs:
%   output_folder - Relative or absolute folder (char or string). Empty is
%                   returned unchanged, so callers can keep opting out.
%
% Outputs:
%   abs_folder - Absolute path (or the empty input, unchanged)
%
% Example:
%   resolve_output_folder('outputs')       % <repo>/outputs, from anywhere
%   resolve_output_folder('/tmp/figs')     % /tmp/figs, untouched
%
% See also: repo_root

if isstring(output_folder)
    output_folder = char(output_folder);
end

if isempty(output_folder)
    abs_folder = output_folder;
    return
end

if is_absolute_path(output_folder)
    abs_folder = output_folder;
else
    abs_folder = fullfile(repo_root(), output_folder);
end
end


function tf = is_absolute_path(path_str)
% IS_ABSOLUTE_PATH Platform-aware absolute-path test.
if ispc
    % Drive letter (C:\...) or UNC share (\\server\share).
    tf = ~isempty(regexp(path_str, '^[A-Za-z]:[\\/]', 'once')) || ...
         ~isempty(regexp(path_str, '^\\\\', 'once'));
else
    tf = path_str(1) == filesep;
end
end
