function obj = FromBaff(filepath,loc)
%FROMBAFF build ControlSurface objects from a Baff HDF5 file.
%   The LinkedSurface of each object is a placeholder carrying only the name of the linked surface.
%   Use baff.ControlSurface.ResolveLinks on each wing's surfaces to replace them with the real surfaces.
%Args:
%   filepath: path to the HDF5 file
%   loc: location in the HDF5 file of the element the control surfaces belong to
Qty = h5readatt(filepath,[loc,'/ControlSurface/'],'Qty');
obj = baff.ControlSurface.empty;
if Qty == 0
    return;
end
names = h5read(filepath,sprintf('%s/ControlSurface/Names',loc));
etas = h5read(filepath,sprintf('%s/ControlSurface/Etas',loc));
cs = h5read(filepath,sprintf('%s/ControlSurface/pChords',loc));
% links were added later, so may be missing from older files
linkedNames = strings(1,Qty);
coefs = ones(1,Qty);
if baff.h5.exists(filepath,sprintf('%s/ControlSurface/LinkedNames',loc))
    linkedNames = h5read(filepath,sprintf('%s/ControlSurface/LinkedNames',loc));
    coefs = h5read(filepath,sprintf('%s/ControlSurface/LinkedCoefficents',loc));
end
for i = 1:Qty
    obj(i) = baff.ControlSurface(names(i),etas(:,i),cs(:,i));
    obj(i).LinkedCoefficent = coefs(i);
    if strlength(linkedNames(i)) > 0
        obj(i).LinkedSurface = baff.ControlSurface(linkedNames(i),[0;1],[0;0]);
    end
end
end
