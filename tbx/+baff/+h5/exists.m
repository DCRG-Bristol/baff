function tf = exists(filepath,dataset)
%EXISTS True if the dataset (or group) exists in the HDF5 file.
%   Used to tolerate files written by older versions of BAFF that lack newer datasets.
%
%Args:
%   filepath (string): Path to the HDF5 file
%   dataset (string): Full path of the dataset within the file
    try
        h5info(filepath,char(dataset));
        tf = true;
    catch
        tf = false;
    end
end
