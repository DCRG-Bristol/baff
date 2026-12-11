classdef Fuel < baff.Mass
    %FUEL Summary of this class goes here
    %   Detailed explanation goes here
    
    properties
        FillingLevel (1,1) double {mustBeFinite} = 1;
    end
    properties(Dependent)
        Capacity
    end
    methods(Static)
        function props = Hdf5Props()
            %Hdf5Props numeric properties stored in the HDF5 file: {property, rows}
            props = [baff.Mass.Hdf5Props(); ...
                {"FillingLevel",1}];
        end
        function obj = FromBaff(filepath,loc)
            %FromBaff build Fuel elements from a Baff HDF5 file
            obj = baff.Element.ReadElements(@()baff.Fuel(0),filepath,loc);
        end
        function TemplateHdf5(filepath,loc)
            %TemplateHdf5 create the HDF5 datasets for this element type
            baff.Element.TemplateHdf5(filepath,loc,baff.Fuel.Hdf5Props());
        end
    end
    methods
        function val = getType(obj)
            val = "Fuel";
        end
    end
    methods
        function val = eq(obj1,obj2)
            %overloads the == operator to check the equality of two Fuel objects.
            if length(obj1)~= length(obj2) || ~isa(obj2,'baff.Fuel')
                val = false;
                return
            end
            val = eq@baff.Mass(obj1,obj2);
            for i = 1:length(obj1)
                val = val && obj1(i).FillingLevel == obj2(i).FillingLevel;
            end
        end
        function obj = Fuel(mass,opts)
            %FUEL Construct an instance of this class
            %   Detailed explanation goes here
            arguments
                mass
                opts.Ixx = 0;
                opts.Iyy = 0;
                opts.Izz = 0;
                opts.Ixy = 0;
                opts.Ixz = 0;
                opts.Iyz = 0;

                opts.eta = 0
                opts.Offset = [0;0;0];
                opts.Name = "Fuel" 
                opts.Force = nan(3,1);
                opts.Moment = nan(3,1);
            end
            obj = obj@baff.Mass(mass,'Ixx',opts.Ixx,'Iyy',opts.Iyy,'Izz',opts.Izz,'Ixy',...
                opts.Ixy,'Ixz',opts.Ixz,'Iyz',opts.Iyz,'eta',opts.eta,'Offset',...
                opts.Offset,'Name',opts.Name,'Force',opts.Force,'Moment',opts.Moment);
        end
        function val = get.Capacity(obj)
            val = [obj.mass];
        end
        function val = GetElementMass(obj)
            val = [obj.mass].*[obj.FillingLevel];
        end
        function val = GetElementOEM(obj)
            val = zeros(size(obj));
        end
        function [Xs,masses] = GetElementCoM(obj)
            masses = [obj.mass].*[obj.FillingLevel];
            Xs = zeros(3,length(obj));
            % for i = 1:length(obj)
            %     Xs(:,i) = obj(i).GetGlobalPos(0,obj(i).Offset);
            % end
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
            p = plot3(Origin(1,:),Origin(2,:),Origin(3,:),'^');
            p.MarkerFaceColor = 'r';
            p.Color = 'r';
            p.Tag = 'Fuel';
            %plot children
            optsCell = namedargs2cell(opts);
            plt_obj = draw@baff.Element(obj,optsCell{:});
            p = [p,plt_obj];
        end
    end
end

