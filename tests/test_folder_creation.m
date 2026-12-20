% TEST_FOLDER_CREATION
% Quick diagnostic to test folder creation and path resolution
%
% Run this to verify the folder creation fixes work correctly

clear; clc;

fprintf('=== Testing Folder Creation ===\n\n');

%% Test 1: Check current directory
fprintf('Test 1: Current working directory\n');
current_dir = pwd;
fprintf('  pwd = %s\n', current_dir);
fprintf('\n');

%% Test 2: Test relative path conversion
fprintf('Test 2: Relative path conversion\n');
relative_path = 'outputs';
if ~isempty(relative_path) && relative_path(1) ~= filesep && ...
   (isunix || relative_path(2) ~= ':')  % Not absolute
    absolute_path = fullfile(pwd, relative_path);
    fprintf('  Relative: %s\n', relative_path);
    fprintf('  Absolute: %s\n', absolute_path);
else
    fprintf('  Already absolute: %s\n', relative_path);
    absolute_path = relative_path;
end
fprintf('\n');

%% Test 3: Create test folder
fprintf('Test 3: Creating test folder\n');
test_folder = fullfile(pwd, 'test_output_temp');

if exist(test_folder, 'dir')
    fprintf('  Folder already exists: %s\n', test_folder);
else
    fprintf('  Creating: %s\n', test_folder);
    [success, msg] = mkdir(test_folder);

    if success
        fprintf('  ✓ mkdir returned success\n');
    else
        fprintf('  ✗ mkdir failed: %s\n', msg);
    end

    % Verify
    if exist(test_folder, 'dir')
        fprintf('  ✓ Folder verified to exist\n');
    else
        fprintf('  ✗ Folder does not exist after mkdir!\n');
    end
end
fprintf('\n');

%% Test 4: Test file creation in folder
fprintf('Test 4: Testing file creation\n');
test_file = fullfile(test_folder, 'test.txt');
try
    fid = fopen(test_file, 'w');
    if fid == -1
        fprintf('  ✗ Failed to create file: %s\n', test_file);
    else
        fprintf(fid, 'Test file');
        fclose(fid);
        fprintf('  ✓ File created: %s\n', test_file);

        % Clean up
        delete(test_file);
        fprintf('  ✓ File deleted\n');
    end
catch ME
    fprintf('  ✗ Error: %s\n', ME.message);
end
fprintf('\n');

%% Test 5: Clean up test folder
fprintf('Test 5: Cleaning up\n');
try
    rmdir(test_folder);
    fprintf('  ✓ Test folder removed\n');
catch ME
    fprintf('  ⚠ Could not remove test folder: %s\n', ME.message);
    fprintf('    Please manually delete: %s\n', test_folder);
end
fprintf('\n');

%% Test 6: Verify outputs folder creation for real
fprintf('Test 6: Creating actual outputs folder\n');
outputs_folder = fullfile(pwd, 'outputs');

if exist(outputs_folder, 'dir')
    fprintf('  ✓ outputs/ folder already exists\n');
else
    fprintf('  Creating outputs/ folder...\n');
    [success, msg] = mkdir(outputs_folder);

    if success && exist(outputs_folder, 'dir')
        fprintf('  ✓ outputs/ folder created successfully\n');
    else
        fprintf('  ✗ Failed to create outputs/ folder\n');
        if ~isempty(msg)
            fprintf('    Error: %s\n', msg);
        end
    end
end
fprintf('  Full path: %s\n', outputs_folder);
fprintf('\n');

%% Summary
fprintf('===========================================\n');
fprintf('Folder creation test complete\n');
fprintf('===========================================\n\n');

