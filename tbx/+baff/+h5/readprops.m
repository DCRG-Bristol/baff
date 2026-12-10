function data = readprops(filepath,grp,props)
%READPROPS Read the datasets written by baff.h5.writeprops.
%   Datasets missing from the file (e.g. written by an older version of BAFF) are returned
%   as [] so callers can fall back on the property default.
%
%Args:
%   filepath (string): Path to the HDF5 file
%   grp (string): Group the datasets are stored in
%   props (cell): Nx2 cell, each row is {propertyName, nRows}. The dataset is named after the property
%
%Returns:
%   data (struct): fields named after the datasets, each (nRows x N) double
    data = struct;
    for i = 1:size(props,1)
        ds = sprintf('%s/%s',grp,props{i,1});
        if baff.h5.exists(filepath,ds)
            data.(props{i,1}) = h5read(filepath,ds);
        else
            data.(props{i,1}) = [];
        end
    end
end
