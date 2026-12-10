function create(filepath,grp,props)
%CREATE Create extendable numeric datasets (one per row of props) under grp.
%
%Args:
%   filepath (string): Path to the HDF5 file
%   grp (string): Group the datasets are created in
%   props (cell): Nx2 cell, each row is {propertyName, nRows}. The dataset is named after the property. See baff.h5.writeprops.
    for i = 1:size(props,1)
        rows = props{i,2};
        h5create(filepath,sprintf('%s/%s',grp,props{i,1}),[rows inf],"Chunksize",[rows,10]);
    end
end
