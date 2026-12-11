function v = get_version()
%GET_VERSION Returns the version of the BAFF toolbox as a string (read from version.txt).
%   Returns "unknown" if version.txt cannot be found (e.g. a non-standard install layout).
    path = fileparts(mfilename('fullpath'));
    ver_path = fullfile(path,'..','..','version.txt');
    fid = fopen(ver_path,'r');
    if fid < 0
        v = "unknown";
        return
    end
    cleanup = onCleanup(@()fclose(fid));
    v = string(strtrim(fgetl(fid)));
end
