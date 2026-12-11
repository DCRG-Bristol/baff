classdef GeometryTest < matlab.unittest.TestCase
    %GEOMETRYTEST positions and orientations of elements, wings and stations, checked against hand calculations

    properties(Constant)
        % rotations of +90 degrees about the z and x axes
        Rz90 = [0 -1 0; 1 0 0; 0 0 1];
        Rx90 = [1 0 0; 0 0 -1; 0 1 0];
    end

    methods(Test)
        %% element tree: global positions and rotations
        function GlobalPositionThroughRotatedParentTest(testCase)
            % root: a beam of length 2, rotated 90deg about z (its x axis points along global y) and offset 1m in x
            root = baff.Beam(EtaLength=2);
            root.A = testCase.Rz90;
            root.Offset = [1;0;0];
            % child: halfway along the beam (1m along its x axis) and 1m along the beam's y axis
            child = baff.Point();
            child.Eta = 0.5;
            child.Offset = [0;1;0];
            child.A = testCase.Rx90;
            root.add(child);
            % in the root's axes the child is at [1;1;0], so globally [1;0;0] + Rz90*[1;1;0] = [0;1;0]
            testCase.assertEqual(child.GetGlobalPos(0),[0;1;0],AbsTol=1e-12);
            testCase.assertEqual(child.GetGlobalA(),testCase.Rz90*testCase.Rx90,AbsTol=1e-12);
            % a vector along the child's z axis points along the global x axis
            testCase.assertEqual(child.GetGlobalA()*[0;0;1],[1;0;0],AbsTol=1e-12);
        end
        function GlobalPositionThreeLevelsTest(testCase)
            % as above, with a grandchild 1m along the (rotated) child's y axis
            root = baff.Beam(EtaLength=2);
            root.A = testCase.Rz90;
            root.Offset = [1;0;0];
            child = baff.Point();
            child.Eta = 0.5;
            child.Offset = [0;1;0];
            child.A = testCase.Rx90;
            root.add(child);
            grandchild = baff.Point();
            grandchild.Offset = [0;1;0];
            child.add(grandchild);
            % child's y axis is the root's z axis: in the root's axes the grandchild is at [1;1;0]+[0;0;1],
            % so globally [1;0;0] + Rz90*[1;1;1] = [0;1;1]. (Using the transposed rotation gives [0;1;-1]).
            testCase.assertEqual(grandchild.GetGlobalPos(0),[0;1;1],AbsTol=1e-12);
            testCase.assertEqual(grandchild.GetGlobalA(),testCase.Rz90*testCase.Rx90,AbsTol=1e-12);
        end
        function GlobalPositionOfPointOnChildReferenceLineTest(testCase)
            % a point part way along a rotated wing: GetGlobalPos(eta,offset) uses the offset in the wing's axes
            wing = baff.Wing.UniformWing(2,0.1,0.1,baff.Material.Stiff,1,0.25);
            wing.A = testCase.Rz90;
            wing.Offset = [1;2;3];
            % half way along the beam is [1;0;0] in the wing's axes -> Rz90*[1;0;0] = [0;1;0]
            testCase.assertEqual(wing.GetGlobalPos(0.5),[1;3;3],AbsTol=1e-12);
            testCase.assertEqual(wing.GetGlobalPos(0.5,[0;1;0]),[0;3;3],AbsTol=1e-12);
        end
        function GlobalWingPosTest(testCase)
            % beam along the wing's x axis, chord 1, beam at 25% chord, StationDir points to the leading edge (+y)
            wing = baff.Wing.UniformWing(2,0.1,0.1,baff.Material.Stiff,1,0.25);
            % unrotated: leading edge 0.25 ahead of the beam (+y), trailing edge 0.75 behind (-y)
            p = wing.GetGlobalWingPos(0.5,[0 1]);
            testCase.assertEqual(p,[1 1;0.25 -0.75;0 0],AbsTol=1e-12);
            % rotate 90deg about z and move: global = [1;2;3] + Rz90*local
            wing.A = testCase.Rz90;
            wing.Offset = [1;2;3];
            p = wing.GetGlobalWingPos(0.5,[0 1]);
            testCase.assertEqual(p(:,1),[1;2;3]+testCase.Rz90*[1;0.25;0],AbsTol=1e-12);
            testCase.assertEqual(p(:,2),[1;2;3]+testCase.Rz90*[1;-0.75;0],AbsTol=1e-12);
            testCase.assertEqual(p(:,1),[0.75;3;3],AbsTol=1e-12);
            testCase.assertEqual(p(:,2),[1.75;3;3],AbsTol=1e-12);
        end
        function GlobalWingPosMultipleEtasTest(testCase)
            wing = baff.Wing.UniformWing(2,0.1,0.1,baff.Material.Stiff,1,0.25);
            wing.A = testCase.Rz90;
            p = wing.GetGlobalWingPos([0 1],0.5);
            % mid chord is 0.25 behind the beam; at eta 0 and 1 the beam is at x=0 and x=2
            expected = testCase.Rz90*[0 2;-0.25 -0.25;0 0];
            testCase.assertEqual(p,expected,AbsTol=1e-12);
        end
        %% reference line
        function StationPositionsTest(testCase)
            % reference line goes 1 along x and then 1 along y
            st = baff.station.Beam([0 1 2],EtaDir=[1 0 0;0 1 0;0 0 0]);
            testCase.assertEqual(st.GetPos(1),[1;0;0],AbsTol=1e-12);
            testCase.assertEqual(st.GetPos(2),[1;1;0],AbsTol=1e-12);
            testCase.assertEqual(st.GetPos([0.5 1.5]),[0.5 1;0 0.5;0 0],AbsTol=1e-12);
            % beyond the ends the line carries on in the direction of the last / first station
            testCase.assertEqual(st.GetPos(-1),[-1;0;0],AbsTol=1e-12);
        end
        function StationLocusTest(testCase)
            st = baff.station.Beam([0 1],EtaDir=[3;4;0]);
            testCase.assertEqual(st.GetLocus(),5,AbsTol=1e-12);
            beam = baff.Beam(Stations=st,EtaLength=2);
            testCase.assertEqual(beam.GetBeamLength(),10,AbsTol=1e-12);
        end
        function StationsNotStartingAtZeroTest(testCase)
            % positions are measured from eta = 0, whether or not there is a station there
            st = baff.station.Beam([1 2 3]);
            testCase.assertEqual(st.GetPos(1),[1;0;0],AbsTol=1e-12);
            testCase.assertEqual(st.GetPos(2.5),[2.5;0;0],AbsTol=1e-12);
        end
        %% wings built from leading / trailing edge sweep
        function SweptWingGeometryTest(testCase)
            % span 2, chord 1, both edges swept back 30 degrees (parallel), beam at quarter chord
            wing = baff.Wing.FromLETESweep(2,1,[0 1],30,30,0.25,baff.Material.Stiff);
            testCase.assertEqual(wing.EtaLength,2);
            testCase.assertEqual(wing.AeroStations.Chord,[1 1],AbsTol=1e-12);
            testCase.assertEqual(wing.PlanformArea,2,AbsTol=1e-12);
            % the beam is longer than the span: span / cos(sweep)
            testCase.assertEqual(wing.GetBeamLength(),2/cosd(30),AbsTol=1e-12);
            testCase.assertEqual(wing.GetSweepAngles(0.25),30,AbsTol=1e-9);
            testCase.assertEqual(wing.GetSweepAngles(0),30,AbsTol=1e-9);
            % tip beam point is 2 across and 2*tan(30) back; leading edge is 0.25 chord ahead of it
            p = wing.GetGlobalWingPos(1,[0 1]);
            tipBeam = [2;-2*tand(30);0];
            testCase.assertEqual(p(:,1),tipBeam+[0;0.25;0],AbsTol=1e-12);
            testCase.assertEqual(p(:,2),tipBeam+[0;-0.75;0],AbsTol=1e-12);
        end
        function UnsweptWingHasNoSweepTest(testCase)
            wing = baff.Wing.UniformWing(2,0.1,0.1,baff.Material.Stiff,1,0.25);
            testCase.assertEqual(wing.GetSweepAngles(0.25),0,AbsTol=1e-9);
        end
        function DihedralWingTest(testCase)
            wing = baff.Wing.FromLETESweep(2,1,[0 1],0,0,0.25,baff.Material.Stiff,Dihedral=10);
            testCase.assertEqual(wing.GetBeamLength(),2/cosd(10),AbsTol=1e-12);
            tip = wing.GetGlobalWingPos(1,0.25); % beam location
            testCase.assertEqual(tip,[2;0;2*tand(10)],AbsTol=1e-12);
        end
        function TaperedWingAreaTest(testCase)
            % chord 2 -> 1 over a span of 3: area = mean chord * span = 4.5
            st = baff.station.Aero([0 1],[2 1],0.25);
            wing = baff.Wing(st,EtaLength=3);
            testCase.assertEqual(wing.PlanformArea,4.5,AbsTol=1e-12);
            testCase.assertEqual(wing.Span,3,AbsTol=1e-12);
        end
        %% bluff bodies
        function BodyVolumeTest(testCase)
            cyl = baff.BluffBody.Cylinder(4,1);
            testCase.assertEqual(cyl.Volume(),4*pi,RelTol=1e-12);
            cone = baff.BluffBody.Cone(3,1,0);
            testCase.assertEqual(cone.Volume(),pi,RelTol=1e-12); % pi r^2 L / 3
            frustum = baff.BluffBody.Cone(3,2,1);
            testCase.assertEqual(frustum.Volume(),pi*3/3*(4+2+1),RelTol=1e-12);
            % half a sphere of radius 1: 2/3 pi
            sphere = baff.BluffBody.SemiSphere(1,1,NStations=400);
            testCase.assertEqual(sphere.Volume(),2/3*pi,RelTol=1e-3);
        end
        function BodyVolumeLimitsTest(testCase)
            cyl = baff.BluffBody.Cylinder(4,1);
            testCase.assertEqual(cyl.Volume([0 0.25]),pi,RelTol=1e-12);
        end
        function BodyWettedAreaTest(testCase)
            % cylinder: side 2 pi r L plus the two end caps
            cyl = baff.BluffBody.Cylinder(4,1);
            testCase.assertEqual(cyl.WettedArea(),2*pi*1*4+2*pi*1^2,RelTol=1e-12);
        end
        function BodyConeWettedAreaTest(testCase)
            % cone: pi r slant + base disc
            cone = baff.BluffBody.Cone(3,1,0);
            testCase.assertEqual(cone.WettedArea(),pi*1*sqrt(1+3^2)+pi*1^2,RelTol=1e-12);
        end
        function BodyPlusTest(testCase)
            cyl1 = baff.BluffBody.Cylinder(2,1);
            cyl2 = baff.BluffBody.Cylinder(6,1);
            both = cyl1 + cyl2;
            testCase.assertEqual(both.EtaLength,8,AbsTol=1e-12);
            testCase.assertEqual(both.Volume(),8*pi,RelTol=1e-12);
            testCase.assertEqual(both.Stations.Eta(1),0,AbsTol=1e-12);
            testCase.assertEqual(both.Stations.Eta(end),1,AbsTol=1e-12);
        end
        function BodyPlusLeavesOperandsUnchangedTest(testCase)
            cyl1 = baff.BluffBody.Cylinder(2,1);
            cyl2 = baff.BluffBody.Cylinder(6,1);
            eta1 = cyl1.Stations.Eta;
            eta2 = cyl2.Stations.Eta;
            both = cyl1 + cyl2; %#ok<NASGU>
            testCase.assertEqual(cyl1.Stations.Eta,eta1);
            testCase.assertEqual(cyl2.Stations.Eta,eta2);
            testCase.assertEqual(cyl1.EtaLength,2);
        end
        function StationArithmeticReturnsNewStationsTest(testCase)
            st = baff.station.Beam([0 1 2]);
            shifted = st + 1;
            scaled = st*2;
            testCase.assertEqual(st.Eta,[0 1 2]);
            testCase.assertEqual(shifted.Eta,[1 2 3]);
            testCase.assertEqual(scaled.Eta,[0 2 4]);
            lowered = st-1;
            halved = scaled./2;
            testCase.assertEqual(lowered.Eta,[-1 0 1]);
            testCase.assertEqual(halved.Eta,[0 1 2]);
        end
        function JoinedBodyVolumeBetweenLimitsTest(testCase)
            % 2m and 6m cylinders joined: there are two stations at the join (eta = 0.25)
            both = baff.BluffBody.Cylinder(2,1) + baff.BluffBody.Cylinder(6,2);
            % radius 1 for the first 2m, radius 2 for the next 6m
            testCase.assertEqual(both.Volume(),pi*1*2+pi*4*6,RelTol=1e-12);
            testCase.assertEqual(both.Volume([0 0.25]),pi*2,RelTol=1e-12);
            testCase.assertEqual(both.Volume([0.25 1]),pi*4*6,RelTol=1e-12);
            testCase.assertEqual(both.Volume([0.125 0.5]),pi*1*1+pi*4*2,RelTol=1e-12);
        end
        function JoinedBodyDistributeMassTest(testCase)
            both = baff.BluffBody.Cylinder(2,1) + baff.BluffBody.Cylinder(6,1);
            both.DistributeMass(8,4);
            testCase.assertEqual([both.Children.mass],2*ones(1,4),AbsTol=1e-10);
        end
    end
end
