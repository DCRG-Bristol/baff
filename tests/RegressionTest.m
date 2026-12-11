classdef RegressionTest < matlab.unittest.TestCase
    %REGRESSIONTEST tests for bugs that have been fixed (file round trips, defaults, mass properties...)

    properties
        Files = {};
    end
    methods(TestMethodTeardown)
        function deleteFiles(testCase)
            for i = 1:length(testCase.Files)
                if isfile(testCase.Files{i})
                    delete(testCase.Files{i});
                end
            end
            testCase.Files = {};
        end
    end
    methods
        function model2 = roundTrip(testCase,model1)
            %write the model to a temporary HDF5 file and read it back
            filename = [tempname,'.h5'];
            testCase.Files{end+1} = filename;
            baff.Model.GenTempHdf5(filename);
            model1.UpdateIdx();
            model1.ToBaff(filename);
            model2 = baff.Model.FromBaff(filename);
        end
    end

    methods(Test)
        %% version
        function GetVersionTest(testCase)
            v = baff.get_version();
            testCase.assertTrue(strlength(string(v))>0);
            testCase.assertNotEqual(string(v),"unknown");
        end
        %% defaults
        function BeamDefaultStationsNotSharedTest(testCase)
            a = baff.Beam();
            b = baff.Beam();
            a.Stations.A = [7 7];
            testCase.assertEqual(b.Stations.A,[1 1]);
            c = baff.BluffBody();
            d = baff.BluffBody();
            c.Stations.Radius = [9 9];
            testCase.assertEqual(d.Stations.Radius,[1 1]);
        end
        function AeroStationDefaultThicknessRatioTest(testCase)
            st = baff.station.Aero(0);
            testCase.assertEqual(st.ThicknessRatio,1);
            % property default and constructor default must agree
            mc = ?baff.station.Aero;
            p = mc.PropertyList(strcmp({mc.PropertyList.Name},'ThicknessRatio'));
            testCase.assertEqual(p.DefaultValue,1);
        end
        function BeamBarTest(testCase)
            bar = baff.Beam.Bar(2,0.1,0.2);
            testCase.assertEqual(bar.EtaLength,2);
            testCase.assertEqual(bar.Stations.A,[0.02 0.02],AbsTol=1e-12);
            testCase.assertEqual(bar.Stations.Eta,[0 1]);
        end
        %% mass properties
        function ModelCoMTest(testCase)
            % a unit mass with a unit mass child 1m along its x axis, rotated 90deg about z and lifted by 10m
            parent = baff.Mass(1);
            parent.A = [0 -1 0;1 0 0;0 0 1];
            parent.Offset = [0;0;10];
            child = baff.Mass(1,Offset=[1;0;0]);
            parent.add(child);
            m = baff.Model();
            m.AddElement(parent);
            [X,mass] = m.GetCoM();
            testCase.assertEqual(mass,2);
            testCase.assertEqual(X,[0;0.5;10],AbsTol=1e-12);
        end
        function ModelAddElementTest(testCase)
            parent = baff.Mass(1);
            child = baff.Mass(1);
            parent.add(child);
            m = baff.Model();
            testCase.assertError(@()m.AddElement(child),?MException);
            % a failed add must not leave the element in the model
            testCase.assertEmpty(m.Mass);
        end
        %% wing helpers
        function WingAreaSpanArraysTest(testCase)
            w1 = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff,0.1,0.25);
            w2 = baff.Wing.UniformWing(2,0.1,0.1,baff.Material.Stiff,0.2,0.25);
            testCase.assertEqual(PlanformAreas([w1,w2]),[w1.PlanformArea,w2.PlanformArea],AbsTol=1e-12);
            testCase.assertEqual(Spans([w1,w2]),[w1.Span,w2.Span],AbsTol=1e-12);
        end
        function StationExtrapolationTest(testCase)
            st = baff.station.Beam([0 1 2],EtaDir=[1 1 1;0 0 0;0 0 0]);
            testCase.assertEqual(st.GetPos(3),[3;0;0],AbsTol=1e-12);
            testCase.assertEqual(st.GetPos([0.5 3]),[0.5 3;0 0;0 0],AbsTol=1e-12);
        end
        %% mean geometric chord
        function MGCAnalyticTest(testCase)
            % rectangular wing: the MGC is the chord, half way along
            st = baff.station.Aero([0 1],2);
            [mgc,eta] = st.GetMGC();
            testCase.assertEqual([mgc,eta],[2,0.5],AbsTol=1e-12);
            % linear taper from 2 to 1: area up to eta is 2*eta-eta^2/2, which is half of 1.5 at eta = 2-sqrt(2.5)
            st = baff.station.Aero([0 1],[2 1]);
            [mgc,eta] = st.GetMGC();
            testCase.assertEqual(eta,2-sqrt(2.5),AbsTol=1e-12);
            testCase.assertEqual(mgc,sqrt(2.5),AbsTol=1e-12);
            % a different split of the area
            [mgc,eta] = st.GetMGC(0.25);
            testCase.assertEqual(2*eta-eta^2/2,0.25*1.5,AbsTol=1e-12);
            testCase.assertEqual(mgc,2-eta,AbsTol=1e-12);
        end
        function MGCLimitsTest(testCase)
            st = baff.station.Aero([0.2 0.5 1],[1 2 0.5]);
            [mgc,eta] = st.GetMGC(0);
            testCase.assertEqual([mgc,eta],[1,0.2],AbsTol=1e-12);
            [mgc,eta] = st.GetMGC(1);
            testCase.assertEqual([mgc,eta],[0.5,1],AbsTol=1e-12);
            % stations at the same eta (a step in chord) must not upset the result
            st = baff.station.Aero([0 0.5 0.5 1],[1 1 2 2]);
            [mgc,eta] = st.GetMGC();
            % area: 0.5 (first half) + 1.0 (second half), half = 0.75 -> 0.25 into the second half at chord 2
            testCase.assertEqual(eta,0.5+0.25/2,AbsTol=1e-12);
            testCase.assertEqual(mgc,2,AbsTol=1e-12);
        end
        function MGCMatchesNumericalIntegrationTest(testCase)
            rng(1);
            for k = 1:20
                N = randi([3 8]);
                etas = [0,sort(rand(1,N-2)),1] + 0.3;   % does not start at zero
                chords = 0.2 + rand(1,N);
                st = baff.station.Aero(etas,chords);
                target = rand;
                [mgc,eta] = st.GetMGC(target);
                % independent check: cumulative area on a fine grid
                x = linspace(etas(1),etas(end),2e5+1);
                c = interp1(etas,chords,x);
                cum = cumtrapz(x,c);
                eta_ref = interp1(cum,x,target*cum(end));
                testCase.assertEqual(eta,eta_ref,AbsTol=1e-5);
                testCase.assertEqual(mgc,interp1(etas,chords,eta),AbsTol=1e-10);
            end
        end
        function WingMGCMultipleWingsTest(testCase)
            % three rectangular wings with areas 1, 1 and 4: half of the area (3) is 1/4 of the way along the third
            mat = baff.Material.Stiff;
            w1 = baff.Wing.UniformWing(1,0.1,0.1,mat,1,0.25);
            w2 = baff.Wing.UniformWing(1,0.1,0.1,mat,1,0.25);
            w3 = baff.Wing.UniformWing(4,0.1,0.1,mat,1,0.25);
            [mac,X] = GetMGC([w1,w2,w3]);
            testCase.assertEqual(mac,1,AbsTol=1e-12);
            testCase.assertEqual(X(1),1,AbsTol=1e-12); % 0.25 * span of 4
        end
        %% HDF5 round trips
        function EmptyModelRoundTripTest(testCase)
            m2 = testCase.roundTrip(baff.Model());
            testCase.assertTrue(m2 == baff.Model());
            testCase.assertEmpty(m2.Wing);
            testCase.assertEmpty(m2.Hinge);
        end
        function ParentsLinkedTest(testCase)
            con = baff.Constraint();
            beam = baff.Beam();
            hinge = baff.Hinge();
            mass = baff.Mass(3);
            con.add(beam);
            beam.add(hinge);
            hinge.add(mass);
            m = baff.Model();
            m.AddElement(con);
            m2 = testCase.roundTrip(m);
            testCase.assertEqual(m2.Beam.Parent.Index,m2.Constraint.Index);
            testCase.assertEqual(m2.Hinge.Parent.Index,m2.Beam.Index);
            testCase.assertEqual(m2.Mass.Parent.Index,m2.Hinge.Index);
            testCase.assertTrue(m2.Mass.Parent == m2.Hinge);
            testCase.assertNumElements(m2.Orphans,1);
            testCase.assertTrue(m2 == m);
        end
        function IsAbsoluteRoundTripTest(testCase)
            p1 = baff.Point(Force=[1;2;3],Moment=[0;0;1]);
            p1.isAbsolute = true;
            p2 = baff.Point(Force=[1;2;3],Moment=[0;0;1]);
            m = baff.Model();
            m.AddElement(p1);
            m.AddElement(p2);
            m2 = testCase.roundTrip(m);
            testCase.assertEqual([m2.Point.isAbsolute],[true false]);
            testCase.assertTrue(m2.Point == m.Point);
        end
        function FuelPayloadRoundTripTest(testCase)
            fuel = baff.Fuel(100,Ixx=1,Offset=[1;0;0]);
            fuel.FillingLevel = 0.3;
            pay = baff.Payload(50,Offset=[0;1;0]);
            pay.FillingLevel = 0.6;
            m = baff.Model();
            m.AddElement(fuel);
            m.AddElement(pay);
            m2 = testCase.roundTrip(m);
            testCase.assertEqual(m2.Fuel.FillingLevel,0.3);
            testCase.assertEqual(m2.Payload.FillingLevel,0.6);
            testCase.assertEqual(m2.Fuel.InertiaTensor(1,1),1);
            testCase.assertTrue(m2.Fuel == m.Fuel);
            testCase.assertTrue(m2.Payload == m.Payload);
            testCase.assertEqual(m2.GetMass(),m.GetMass());
            % a changed filling level must be detected by ==
            fuel2 = baff.Fuel(100,Ixx=1,Offset=[1;0;0]);
            fuel2.FillingLevel = 0.4;
            testCase.assertFalse(fuel2 == fuel);
        end
        function MaterialPropertiesRoundTripTest(testCase)
            mat = baff.Material(70e9,0.3,2700,"MyAlu",yield=3e8,uts=4e8);
            beam = baff.Beam(Stations=baff.station.Beam([0 1],Mat=mat));
            m = baff.Model();
            m.AddElement(beam);
            m2 = testCase.roundTrip(m);
            mat2 = m2.Beam.Stations.Mat(1);
            testCase.assertEqual(mat2.Name,"MyAlu");
            testCase.assertEqual(mat2.yield,3e8);
            testCase.assertEqual(mat2.uts,4e8);
            testCase.assertTrue(mat2 == mat);
            % materials which only differ in yield / name must not be equal
            testCase.assertFalse(mat == baff.Material(70e9,0.3,2700,"MyAlu",yield=2e8,uts=4e8));
            testCase.assertFalse(mat == baff.Material(70e9,0.3,2700,"Other",yield=3e8,uts=4e8));
        end
        function DistinctMaterialsNotMergedTest(testCase)
            % these have the same legacy Hash (same letters, same properties) but are different materials
            m1 = baff.Material(1e9,0.3,1000,"ab");
            m2 = baff.Material(1e9,0.3,1000,"ba");
            m3 = baff.Material(1e9,0.3,1000,"ab",yield=1e6);
            testCase.assertEqual(m1.Hash,m2.Hash);
            testCase.assertEqual(numel(unique(m1.Key)),1);
            testCase.assertEqual(numel(unique([m1.Key,m2.Key,m3.Key])),3);
            % and the stiff material (E=inf) must not be merged with another infinitely stiff material
            stiff2 = baff.Material(inf,0,1,"StiffHeavy");
            st = baff.station.Beam([0 0.5 1],Mat=baff.Material.Stiff);
            st.Mat(2) = stiff2;
            st.Mat(3) = m3;
            beam = baff.Beam(Stations=st);
            m = baff.Model();
            m.AddElement(beam);
            m2model = testCase.roundTrip(m);
            testCase.assertEqual([m2model.Beam.Stations.Mat.Name],[st.Mat.Name]);
            testCase.assertTrue(m2model.Beam.Stations == st);
        end
        function WingStationMaterialRoundTripTest(testCase)
            mat1 = baff.Material(1e9,0.3,1000,"Mat1");
            mat2 = baff.Material(2e9,0.3,2000,"Mat2");
            st = baff.station.Beam([0 0.5 1],Mat=mat1);
            st.Mat(3) = mat2;
            wing = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff);
            wing.Stations = st;
            m = baff.Model();
            m.AddElement(wing);
            m2 = testCase.roundTrip(m);
            testCase.assertEqual([m2.Wing.Stations.Mat.Name],["Mat1","Mat1","Mat2"]);
            testCase.assertTrue(m2.Wing == m.Wing);
            % == must notice a different material
            wing2 = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff);
            st2 = baff.station.Beam([0 0.5 1],Mat=mat1);
            wing2.Stations = st2;
            testCase.assertFalse(wing2 == wing);
        end
        function AirfoilsOfDifferentLengthRoundTripTest(testCase)
            wing = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff,0.1,0.25,NAeroStations=3);
            wing.AeroStations.Airfoil(2) = baff.Airfoil.SC2_0614;
            m = baff.Model();
            m.AddElement(wing);
            m2 = testCase.roundTrip(m);
            af = m2.Wing.AeroStations.Airfoil;
            testCase.assertEqual(af(1).NEta,baff.Airfoil.NACA_sym.NEta);
            testCase.assertEqual(af(2).NEta,baff.Airfoil.SC2_0614.NEta);
            testCase.assertFalse(any(isnan(af(2).Etas)));
            testCase.assertFalse(any(isnan(af(2).Ys),'all'));
            testCase.assertTrue(m2.Wing == m.Wing);
        end
        function ControlSurfaceLinksRoundTripTest(testCase)
            wing = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff);
            cs1 = baff.ControlSurface("Ail_R",[0.6;0.9],[0.2;0.2]);
            cs2 = baff.ControlSurface("Ail_L",[0.1;0.4],[0.2;0.2]);
            cs2.LinkedSurface = cs1;
            cs2.LinkedCoefficent = -1;
            wing.ControlSurfaces = [cs1,cs2];
            m = baff.Model();
            m.AddElement(wing);
            m2 = testCase.roundTrip(m);
            cs = m2.Wing.ControlSurfaces;
            testCase.assertEmpty(cs(1).LinkedSurface);
            testCase.assertEqual(cs(2).LinkedSurface.Name,"Ail_R");
            testCase.assertEqual(cs(2).LinkedSurface.Etas,[0.6;0.9]);
            testCase.assertEqual(cs(2).LinkedCoefficent,-1);
            testCase.assertTrue(m2.Wing == m.Wing);
            % == must notice a changed link
            wing2 = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff);
            wing2.ControlSurfaces = [cs1,baff.ControlSurface("Ail_L",[0.1;0.4],[0.2;0.2])];
            testCase.assertFalse(wing2 == wing);
        end
        function BodyRoundTripTest(testCase)
            mat = baff.Material(1e9,0.3,1000,"BodyMat");
            body = baff.BluffBody.Cone(2,0.5,0.1,Material=mat);
            m = baff.Model();
            m.AddElement(body);
            m2 = testCase.roundTrip(m);
            testCase.assertTrue(m2.BluffBody == m.BluffBody);
            testCase.assertEqual(m2.BluffBody.Stations.Mat(1).Name,"BodyMat");
            testCase.assertEqual(m2.BluffBody.Stations.Radius,body.Stations.Radius);
        end
        function DeprecatedTauNameTest(testCase)
            st = baff.station.Beam([0 1],Tau=2*eye(3));
            testCase.assertEqual(st.Tau,2*repmat(eye(3),1,1,2));
            clear('baff.warnDeprecated');
            testCase.verifyWarning(@() st.tau,'baff:deprecated');
            testCase.verifyWarningFree(@() st.tau);
            st.tau = 3*ones(3,3,2);
            testCase.verifyEqual(st.Tau,3*ones(3,3,2));
        end
    end
end
