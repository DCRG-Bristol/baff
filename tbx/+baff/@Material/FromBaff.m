function obj = FromBaff(filepath,loc)
%FROMBAFF build Material objects from a Baff HDF5 file.
%Args:
%   filepath: path to the HDF5 file
%   loc: location in the HDF5 file the materials are stored under
grp = sprintf('%s/Materials',loc);
Qty = h5readatt(filepath,[grp,'/'],'Qty');
obj = baff.Material.empty;
if Qty == 0
    return;
end
Names = h5read(filepath,[grp,'/Name']);
d = baff.h5.readprops(filepath,grp,baff.Material.Hdf5Props());
for i = 1:Qty
    obj(i) = baff.Material(d.E(i),d.nu(i),d.rho(i),Names(i),G=d.G(i));
    % yield and uts were added later, so may be missing from older files
    if ~isempty(d.yield)
        obj(i).yield = d.yield(i);
    end
    if ~isempty(d.uts)
        obj(i).uts = d.uts(i);
    end
end
end
