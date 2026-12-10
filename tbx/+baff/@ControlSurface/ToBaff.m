function ToBaff(obj,filepath,loc)
%TOBAFF Write ControlSurface objects to a Baff HDF5 file.
%   A linked surface is stored as the name of the surface it is linked to
%   (an empty name means not linked), so surface names must be unique within a wing.
%Args:
%   filepath (string): Path to file
%   loc (string): Location in file
N = length(obj);
h5writeatt(filepath,[loc,'/ControlSurface/'],'Qty', N);
if N ~= 0
    linkedNames = strings(1,N);
    for i = 1:N
        if ~isempty(obj(i).LinkedSurface)
            linkedNames(i) = obj(i).LinkedSurface.Name;
        end
    end
    h5write(filepath,sprintf('%s/ControlSurface/Names',loc),[obj.Name],[1 1],[1 N]);
    h5write(filepath,sprintf('%s/ControlSurface/Etas',loc),[obj.Etas],[1 1],[2 N]);
    h5write(filepath,sprintf('%s/ControlSurface/pChords',loc),[obj.pChord],[1 1],[2 N]);
    h5write(filepath,sprintf('%s/ControlSurface/LinkedNames',loc),linkedNames,[1 1],[1 N]);
    h5write(filepath,sprintf('%s/ControlSurface/LinkedCoefficents',loc),[obj.LinkedCoefficent],[1 1],[1 N]);
end
end
