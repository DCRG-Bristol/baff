function TemplateHdf5(filepath,loc)
%TEMPLATEHDF5 Create a template for the Material objects in an HDF5 file.
%Args:
%   filepath (string): Path to the HDF5 file
%   loc (string): Location in the file the materials will be stored under
    grp = sprintf('%s/Materials',loc);
    h5create(filepath,[grp,'/Name'],[1 inf],"Chunksize",[1,10],"Datatype","string");
    baff.h5.create(filepath,grp,baff.Material.Hdf5Props());
end
