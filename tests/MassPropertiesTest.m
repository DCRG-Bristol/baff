classdef MassPropertiesTest < matlab.unittest.TestCase
    %MASSPROPERTIESTEST mass, centre of mass and mass / force distribution, checked against hand calculations

    properties(Constant)
        Rz90 = [0 -1 0; 1 0 0; 0 0 1];
    end

    methods(Test)
        %% beams
        function UniformBeamMassTest(testCase)
            % 0.1 x 0.2 bar (area 0.02), 2m long, rho = 1000 -> 40kg, centre of mass half way along
            mat = baff.Material(70e9,0.3,1000);
            beam = baff.Beam.Bar(2,0.1,0.2,mat);
            testCase.assertEqual(beam.GetElementMass(),40,AbsTol=1e-10);
            [X,m] = beam.GetElementCoM();
            testCase.assertEqual(m,40,AbsTol=1e-10);
            testCase.assertEqual(X,[1;0;0],AbsTol=1e-10);
        end
        function TaperedBeamMassAndCoMTest(testCase)
            % cone-like taper in area from 0.04 to 0.01 (radius ratio 2:1), 3m long, rho = 1
            %  volume of a frustum = h/3*(A1 + A2 + sqrt(A1*A2)) = 3/3*(0.04+0.01+0.02) = 0.07
            %  centroid of a conical frustum from its large end = h*(R^2+2Rr+3r^2)/(4*(R^2+Rr+r^2)) = 11/28 h for R=2r
            mat = baff.Material(1,0,1);
            st = baff.station.Beam([0 1],A=[0.04 0.01],Mat=mat);
            beam = baff.Beam(Stations=st,EtaLength=3);
            testCase.assertEqual(beam.GetElementMass(),0.07,AbsTol=1e-12);
            [X,m] = beam.GetElementCoM();
            testCase.assertEqual(m,0.07,AbsTol=1e-12);
            testCase.assertEqual(X(1),3*11/28,AbsTol=1e-12);
            % flipped: the centre of mass is on the other side
            st2 = baff.station.Beam([0 1],A=[0.01 0.04],Mat=mat);
            beam2 = baff.Beam(Stations=st2,EtaLength=3);
            [X,~] = beam2.GetElementCoM();
            testCase.assertEqual(X(1),3*(1-11/28),AbsTol=1e-12);
        end
        function SweptBeamMassTest(testCase)
            % EtaDir is not a unit vector: the beam is sqrt(2) times longer than EtaLength
            mat = baff.Material(1,0,1);
            st = baff.station.Beam([0 1],EtaDir=[1;1;0],Mat=mat);
            beam = baff.Beam(Stations=st,EtaLength=1);
            testCase.assertEqual(beam.GetBeamLength(),sqrt(2),AbsTol=1e-12);
            testCase.assertEqual(beam.GetElementMass(),sqrt(2),AbsTol=1e-12);
            [X,~] = beam.GetElementCoM();
            testCase.assertEqual(X,[0.5;0.5;0],AbsTol=1e-12);
        end
        function BeamWithDifferentMaterialsTest(testCase)
            % each segment takes the density of the station at its start: 0.5*1000 + 0.5*2000
            st = baff.station.Beam([0 0.5 1]);
            st.Mat = [baff.Material(1,0,1000),baff.Material(1,0,2000),baff.Material(1,0,3000)];
            beam = baff.Beam(Stations=st);
            testCase.assertEqual(beam.GetElementMass(),1500,AbsTol=1e-10);
            % mass is shifted towards the denser end: (0.25*500 + 0.75*1000)/1500
            [X,~] = beam.GetElementCoM();
            testCase.assertEqual(X(1),(0.25*500+0.75*1000)/1500,AbsTol=1e-12);
        end
        function BeamEtaLengthScalesMassTest(testCase)
            mat = baff.Material(1,0,1);
            st = baff.station.Beam([0 1],A=2,Mat=mat);
            testCase.assertEqual(baff.Beam(Stations=st,EtaLength=1).GetElementMass(),2,AbsTol=1e-12);
            testCase.assertEqual(baff.Beam(Stations=st,EtaLength=5).GetElementMass(),10,AbsTol=1e-12);
        end
        %% element trees and models
        function ChildrenMassTest(testCase)
            parent = baff.Mass(1);
            fuel = baff.Fuel(6,Offset=[4;0;0]);
            fuel.FillingLevel = 0.5;
            parent.add(fuel);
            testCase.assertEqual(parent.GetMass(),4);
            testCase.assertEqual(parent.GetMass(IncludeChildren=false),1);
            testCase.assertEqual(fuel.GetMass(),3);
        end
        function ChildrenCoMTest(testCase)
            % 1kg at the origin and 3kg (6kg capacity, half full) 4m along x -> centre of mass at 3m
            parent = baff.Mass(1);
            fuel = baff.Fuel(6,Offset=[4;0;0]);
            fuel.FillingLevel = 0.5;
            parent.add(fuel);
            [X,m] = parent.GetCoM();
            testCase.assertEqual(m,4);
            testCase.assertEqual(X,[3;0;0],AbsTol=1e-12);
        end
        function GlobalCoMTest(testCase)
            % parent 1kg rotated 90deg about z and offset [1;0;0], child 3kg 1m along the parent's x axis
            parent = baff.Mass(1);
            parent.A = testCase.Rz90;
            parent.Offset = [1;0;0];
            parent.add(baff.Mass(3,Offset=[1;0;0]));
            [X,m] = parent.GetGlobalCoM();
            testCase.assertEqual(m,4);
            % local CoM is 0.75 along x -> global [1;0;0] + Rz90*[0.75;0;0]
            testCase.assertEqual(X,[1;0.75;0],AbsTol=1e-12);
        end
        function CoMThroughBeamTest(testCase)
            % a mass on the end of a 2m beam which points along the parent's y axis
            beam = baff.Beam(EtaLength=2);
            beam.A = testCase.Rz90;
            m = baff.Mass(5);
            m.Eta = 1;
            beam.add(m);
            [X,mass] = beam.GetCoM();
            testCase.assertEqual(mass,5);
            testCase.assertEqual(X,[2;0;0],AbsTol=1e-12); % in the beam's axes
            [Xg,~] = beam.GetGlobalCoM();
            testCase.assertEqual(Xg,[0;2;0],AbsTol=1e-12);
        end
        function ModelMassAndOEMTest(testCase)
            fuel = baff.Fuel(100);
            fuel.FillingLevel = 0.5;
            m = baff.Model();
            m.AddElement(baff.Mass(10));
            m.AddElement(fuel);
            m.AddElement(baff.Payload(20));
            testCase.assertEqual(m.GetMass(),10+50+20);
            % operational empty mass excludes fuel and payload
            testCase.assertEqual(m.GetOEM(),10);
        end
        function ModelMassIncludesChildrenTest(testCase)
            beam = baff.Beam.Bar(2,0.1,0.2,baff.Material(1,0,1000)); % 40kg
            beam.add(baff.Mass(10));
            hinge = baff.Hinge();
            beam.add(hinge);
            hinge.add(baff.Mass(5));
            m = baff.Model();
            m.AddElement(beam);
            testCase.assertEqual(m.GetMass(),55,AbsTol=1e-10);
            testCase.assertEqual(beam.GetMass(),55,AbsTol=1e-10);
        end
        %% distribution of masses and forces
        function BeamDistributeMassTest(testCase)
            beam = baff.Beam(EtaLength=3);
            beam.DistributeMass(10,5);
            testCase.assertNumElements(beam.Children,5);
            testCase.assertEqual([beam.Children.mass],2*ones(1,5),AbsTol=1e-12);
            testCase.assertEqual([beam.Children.Eta],linspace(0,1,5),AbsTol=1e-12);
            testCase.assertEqual(beam.GetMass(),10,AbsTol=1e-12);
            [X,~] = beam.GetCoM();
            testCase.assertEqual(X,[1.5;0;0],AbsTol=1e-12);
        end
        function BeamDistributeMassFuelTest(testCase)
            beam = baff.Beam();
            beam.DistributeMass(10,2,isFuel=true);
            testCase.assertClass(beam.Children(1),'baff.Fuel');
            % (a full tank has the mass) and OEM is unaffected
            testCase.assertEqual(beam.GetMass(),10,AbsTol=1e-12);
        end
        function BeamDistributeMassBetweenEtasTest(testCase)
            beam = baff.Beam(EtaLength=2);
            beam.DistributeMass(6,3,Etas=[0.5 1]);
            testCase.assertEqual([beam.Children.Eta],[0.5 0.75 1],AbsTol=1e-12);
            [X,~] = beam.GetCoM();
            testCase.assertEqual(X(1),1.5,AbsTol=1e-12);
        end
        function BeamDistributeForceTest(testCase)
            beam = baff.Beam();
            beam.DistributeForce(4,Force=[0 0 8]);
            testCase.assertNumElements(beam.Children,4);
            testCase.assertEqual([beam.Children.Eta],[0 1/3 2/3 1],AbsTol=1e-12);
            testCase.assertEqual(sum([beam.Children.Force],2),[0;0;8],AbsTol=1e-12);
            % without distributing, each point takes the full force
            beam2 = baff.Beam();
            beam2.DistributeForce(4,Force=[0 0 8],Distribute=false);
            testCase.assertEqual(sum([beam2.Children.Force],2),[0;0;32],AbsTol=1e-12);
        end
        function WingDistributeMassByAreaTest(testCase)
            % chord 2 -> 1; two sections have areas 0.875 and 0.625 (of 1.5) -> 7kg and 5kg at eta 0.25 and 0.75
            wing = baff.Wing(baff.station.Aero([0 1],[2 1],0.25));
            wing.DistributeMass(12,2);
            testCase.assertEqual([wing.Children.mass],[7 5],AbsTol=1e-12);
            testCase.assertEqual([wing.Children.Eta],[0.25 0.75],AbsTol=1e-12);
            testCase.assertEqual(wing.GetMass(),12,AbsTol=1e-12);
        end
        function WingDistributeMassRegularTest(testCase)
            wing = baff.Wing(baff.station.Aero([0 1],[2 1],0.25));
            wing.DistributeMass(12,4,Method="Regular");
            testCase.assertEqual([wing.Children.mass],3*ones(1,4),AbsTol=1e-12);
            testCase.assertEqual(wing.GetMass(),12,AbsTol=1e-12);
        end
        function WingDistributeMassBeamOffsetTest(testCase)
            % offset is a fraction of the local chord along the station direction (towards the leading edge)
            wing = baff.Wing(baff.station.Aero([0 1],[2 1],0.25));
            wing.DistributeMass(12,2,BeamOffset=0.1);
            % chords at eta 0.25 and 0.75 are 1.75 and 1.25
            testCase.assertEqual(wing.Children(1).Offset,[0;0.175;0],AbsTol=1e-12);
            testCase.assertEqual(wing.Children(2).Offset,[0;0.125;0],AbsTol=1e-12);
        end
        function WingDistributeForceTest(testCase)
            wing = baff.Wing(baff.station.Aero([0 1],[2 1],0.25));
            wing.DistributeForce(2);
            testCase.assertEqual([wing.Children.Eta],[0.25 0.75],AbsTol=1e-12);
            testCase.assertEqual(sum([wing.Children.Force],2),[0;0;2],AbsTol=1e-12);
        end
        function WingDistributeForceBetweenEtasTest(testCase)
            wing = baff.Wing(baff.station.Aero([0 1],[2 1],0.25));
            wing.DistributeForce(2,EtaLimits=[0 0.5]);
            testCase.assertEqual([wing.Children.Eta],[0.125 0.375],AbsTol=1e-12);
            wing2 = baff.Wing(baff.station.Aero([0 1],[2 1],0.25));
            wing2.DistributeForce(0,Etas=[0.1 0.9]);
            testCase.assertEqual([wing2.Children.Eta],[0.1 0.9],AbsTol=1e-12);
        end
        function BodyDistributeMassCylinderTest(testCase)
            % a cylinder is split into 4 equal sections, with a mass at the middle of each
            body = baff.BluffBody.Cylinder(4,1);
            body.DistributeMass(8,4);
            testCase.assertEqual([body.Children.mass],2*ones(1,4),AbsTol=1e-12);
            testCase.assertEqual([body.Children.Eta],[0.125 0.375 0.625 0.875],AbsTol=1e-12);
            [X,m] = body.GetCoM();
            testCase.assertEqual(m,8,AbsTol=1e-12);
            testCase.assertEqual(X,[2;0;0],AbsTol=1e-12);
        end
        function BodyDistributeMassConeTest(testCase)
            % cone of radius 1 -> 0 split in 3: section volumes are proportional to R1^2+R1R2+R2^2 of each section
            % radii 1,2/3,1/3,0 -> 19/9, 7/9, 1/9 (sum 3)
            body = baff.BluffBody.Cone(3,1,0);
            body.DistributeMass(9,3);
            testCase.assertEqual([body.Children.mass],9*[19/9 7/9 1/9]/3,AbsTol=1e-10);
        end
    end
end
