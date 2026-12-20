function root_dir = repo_root()
% REPO_ROOT Absolute path to the repository root.
%
% Anchored to THIS FILE's location (lib/utilities/repo_root.m), never to pwd,
% so it returns the same answer no matter where the caller is standing.
%
% This exists because relative output paths used to be resolved against pwd:
%
%   output_folder = fullfile(pwd, 'outputs');   % the old line
%
% Run a workflow from the repo root and that gave outputs/. Run the SAME
% workflow from workflows/ and it silently gave
% workflows/outputs/ instead. The repo grew two parallel output trees that
% drifted apart, and figures "disappeared" depending on where you had cd'd.
%
% Syntax:
%   root_dir = repo_root()
%
% Outputs:
%   root_dir - Absolute path to the repo root (no trailing filesep)
%
% Example:
%   out = fullfile(repo_root(), 'outputs');   % always the same folder
%
% See also: setup_paths, resolve_output_folder

% lib/utilities/repo_root.m -> lib/utilities -> lib -> <root>
root_dir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
