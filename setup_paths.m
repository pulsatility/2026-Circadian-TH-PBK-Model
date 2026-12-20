% SETUP_PATHS Add the repository's code folders to the MATLAB path.
%
% Run once per MATLAB session, from any folder. reproduce_paper does this
% itself; call setup_paths to use the functions directly.

root = fileparts(mfilename('fullpath'));
for folder = ["config" "lib" "models" "workflows"]
    addpath(genpath(fullfile(root, folder)));
end
clear root folder
