function writeprops(filepath,grp,obj,props)
%WRITEPROPS Write numeric properties of obj to datasets under grp.
%   Each property is stored as a (nRows x N) dataset, where N is the number of objects
%   (for an array of elements) or the number of stations (for a station object).
%   Matrix valued properties are flattened column-wise (e.g. a 3x3 -> 9 rows).
%
%Args:
%   filepath (string): Path to the HDF5 file
%   grp (string): Group the datasets are written in
%   obj: object (array) to take the property values from
%   props (cell): Nx2 cell, each row is {propertyName, nRows}. The dataset is named after the property
    for i = 1:size(props,1)
        vals = reshape(double([obj.(props{i,1})]),props{i,2},[]);
        h5write(filepath,sprintf('%s/%s',grp,props{i,1}),vals,[1 1],size(vals));
    end
end
