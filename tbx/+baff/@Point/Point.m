classdef Point < baff.Element
    %POINT Summary of this class goes here
    %   Detailed explanation goes here
    properties
        Force (3,1) double= nan(3,1); % force applied to this gridpoint (in local coordinate system)
        Moment (3,1) double= nan(3,1); % moment applied to this gridpoint (in local coordinate system)

        VectorPltScaling = 1;
    end
    methods(Static)
        function props = Hdf5Props()
            %Hdf5Props numeric properties stored in the HDF5 file: {property, rows}
            props = [baff.Element.Hdf5Props(); ...
                {"Force",3; "Moment",3}];
        end
        function obj = FromBaff(filepath,loc)
            %FromBaff build Point elements from a Baff HDF5 file
            obj = baff.Element.ReadElements(@()baff.Point(),filepath,loc);
        end
        function TemplateHdf5(filepath,loc)
            %TemplateHdf5 create the HDF5 datasets for this element type
            baff.Element.TemplateHdf5(filepath,loc,baff.Point.Hdf5Props());
        end
    end
    methods
        function val = getType(obj)
            %getType returns the type of the object as a string.
            val ="Point";
        end
    end
    methods
        function val = eq(obj1,obj2)
            %overloads the == operator to check the equality of two Point objects.
            if length(obj1)~= length(obj2) || ~isa(obj2,'baff.Point')
                val = false;
                return
            end
            val = eq@baff.Element(obj1,obj2);
            for i = 1:length(obj1)
                % NaN (the default: "no load") is considered equal to NaN
                val = val && isequaln(obj1(i).Force,obj2(i).Force);
                val = val && isequaln(obj1(i).Moment,obj2(i).Moment);
            end
        end
        
        function obj = Point(CompOpts,opts)
            %POINT Construct an instance of the Point class
            arguments
                CompOpts.eta = 0
                CompOpts.Offset
                CompOpts.Name = "Point" 
                opts.Moment = nan(3,1);
                opts.Force = nan(3,1);
            end
            %MASS Construct an instance of this class
            %   Detailed explanation goes here
            CompStruct = namedargs2cell(CompOpts);
            obj = obj@baff.Element(CompStruct{:});
            obj.Moment = opts.Moment;
            obj.Force = opts.Force;
        end
        function p = draw(obj,opts)
            %Draw draw an element in 3D Space
            %Args:
            %   opts.Origin: Origin of the beam element in 3D space
            %   opts.A: Rotation matrix to beam coordinate system
            %   opts.Type: plot type
            arguments
                obj
                opts.Origin (3,1) double = [0,0,0];
                opts.A (3,3) double = eye(3);
                opts.Type string {mustBeMember(opts.Type,["stick","surf","mesh"])} = "stick";
            end
            Origin = opts.Origin + opts.A*(obj.Offset);
            Rot = opts.A*obj.A;
            %plot mass
            p = plot3(Origin(1,:),Origin(2,:),Origin(3,:),'^m');
            p.MarkerFaceColor = 'g';
            p.Color = 'g';
            p.Tag = 'Point';
            if norm(obj.Force)>0
                v = Rot*obj.Force(:).*obj.VectorPltScaling;
                o = [Origin(1,1);Origin(2,1);Origin(3,1)];
                vo = [o,o+v];
                p = plot3(vo(1,:),vo(2,:),vo(3,:),'-r','LineWidth',1.5);
                p.Tag = 'Force';
            end
            %plot children
            optsCell = namedargs2cell(opts);
            plt_obj = draw@baff.Element(obj,optsCell{:});
            p = [p,plt_obj];
        end
    end
end

