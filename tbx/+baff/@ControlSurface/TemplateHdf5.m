function TemplateHdf5(filepath,loc)
%TEMPLATEHDF5 Create a template for the ControlSurface objects in an HDF5 file.
%Args:
%   filepath (string): Path to the HDF5 file
%   loc (string): Location in the file of the element the control surfaces belong to
    %create placeholders
    h5create(filepath,sprintf('%s/ControlSurface/Names',loc),[1 inf],"Chunksize",[1,10],"Datatype","string");
    h5create(filepath,sprintf('%s/ControlSurface/Etas',loc),[2 inf],"Chunksize",[2,10]);
    h5create(filepath,sprintf('%s/ControlSurface/pChords',loc),[2 inf],"Chunksize",[2,10]);
    h5create(filepath,sprintf('%s/ControlSurface/LinkedNames',loc),[1 inf],"Chunksize",[1,10],"Datatype","string");
    h5create(filepath,sprintf('%s/ControlSurface/LinkedCoefficents',loc),[1 inf],"Chunksize",[1,10]);
end
