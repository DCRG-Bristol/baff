function ToBaff(obj,filepath,loc)
%TOBAFF Write Material objects to a Baff HDF5 file.
%Args:
%   filepath (string): Path to file
%   loc (string): Location in file
N = length(obj);
grp = sprintf('%s/Materials',loc);
h5writeatt(filepath,[grp,'/'],'Qty', N);
if N == 0
    return
end
h5write(filepath,[grp,'/Name'],[obj.Name],[1 1],[1 N]);
baff.h5.writeprops(filepath,grp,obj,baff.Material.Hdf5Props());
end
