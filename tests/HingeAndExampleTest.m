classdef HingeAndExampleTest < matlab.unittest.TestCase
    %HINGEANDEXAMPLETEST hinge drawing, and the orientation of the example models
    %   The examples are evaluated up to the point where the model is built (no plotting or file IO),
    %   and need the dcrg rotation helpers (installed from requirements.txt).

    properties
        ExamplesFolder
    end

    methods(TestClassSetup)
        function findExamples(testCase)
            testCase.ExamplesFolder = fullfile(fileparts(fileparts(mfilename('fullpath'))),'Examples');
            testCase.assumeTrue(~isempty(which('dcrg.rotzd')),'dcrg (matlab-utilities) is not on the path');
        end
    end

    methods(Test)
        %% hinge drawing
        function HingePivotIsIndependentOfRotationTest(testCase)
            % the wing beyond a hinge pivots about the hinge, so its first beam node stays at the hinge for any rotation
            for rot = [0 45 -45 90]
                [hingePos,tipStart] = testCase.drawHingedWing(rot);
                testCase.assertEqual(tipStart,hingePos,AbsTol=1e-12);
            end
        end
        function HingeRotationMovesWingtipTest(testCase)
            % a +90deg rotation about the y axis takes the tip's x axis (span) to -z
            [hingePos,tipStart,tipEnd] = testCase.drawHingedWing(90);
            testCase.assertEqual(hingePos,[2;0;0.1],AbsTol=1e-12);
            testCase.assertEqual(tipEnd,hingePos+[0;0;-1],AbsTol=1e-12);
            [~,~,tipEnd0] = testCase.drawHingedWing(0);
            testCase.assertEqual(tipEnd0,[3;0;0.1],AbsTol=1e-12);
            testCase.assertEqual(tipStart,hingePos,AbsTol=1e-12);
        end

        %% examples
        function ToyAircraftOrientationTest(testCase)
            ws = testCase.runExample("ToyAircraft.m","%% create model");
            nose = ws.fuselage.GetGlobalPos(0);
            tail = ws.fuselage.GetGlobalPos(ws.fuselage.Stations.Eta(end));
            testCase.assertGreaterThan(nose(1),tail(1)); % flow along +x, the tail is behind the nose
            % every lifting surface has its leading edge (+y in its own axes) towards the nose
            for name = ["Wing","Htp","Vtp"]
                LE = ws.(name).GetGlobalA()*[0;1;0];
                testCase.assertEqual(LE,[1;0;0],AbsTol=1e-12);
            end
            % wing and tailplane are symmetric about the fuselage centreline, and the vertical tail is above it (z is down)
            testCase.assertEqual(ws.Wing.GetGlobalPos(0)'*[0;1;0],-ws.Wing.GetGlobalPos(1)'*[0;1;0],AbsTol=1e-12);
            testCase.assertEqual(ws.Htp.GetGlobalPos(0)'*[0;1;0],-ws.Htp.GetGlobalPos(1)'*[0;1;0],AbsTol=1e-12);
            testCase.assertEqual(ws.Wingtip_rhs.GetGlobalPos(1)'*[0;1;0],-ws.Wingtip_lhs.GetGlobalPos(1)'*[0;1;0],AbsTol=1e-12);
            testCase.assertEqual(ws.Wingtip_rhs.GetGlobalPos(1)'*[1;0;0],ws.Wingtip_lhs.GetGlobalPos(1)'*[1;0;0],AbsTol=1e-12);
            testCase.assertLessThan(ws.Vtp.GetGlobalPos(1)'*[0;0;1],ws.Vtp.GetGlobalPos(0)'*[0;0;1]);
        end
        function RectangularWingWithWingtipTest(testCase)
            ws = testCase.runExample("rectangularWingWithWingtip.m","%draw");
            % the beam runs along +x, the hinge is on the end of the beam and halfway along the chord
            testCase.assertEqual(ws.mainBeam.GetGlobalA(),eye(3),AbsTol=1e-12);
            testCase.assertEqual(ws.hinge.GetGlobalPos(0),[ws.L*ws.eta_hinge;-0.03;0],AbsTol=1e-12);
            % the wingtip starts at the hinge and continues along +x
            testCase.assertEqual(ws.wingtip.GetGlobalPos(0),ws.hinge.GetGlobalPos(0),AbsTol=1e-12);
            testCase.assertEqual(ws.wingtip.GetGlobalPos(1),ws.hinge.GetGlobalPos(0)+[0.2;0;0],AbsTol=1e-12);
            % masses are aft of the beam (-y) and the wingtip mass is outboard of the hinge
            testCase.assertLessThan(ws.mainBeam.Children(1).Offset(2),0);
            testCase.assertGreaterThan(ws.wingtip.Children(end).Offset(1),0);
        end
        function GolandWingOrientationTest(testCase)
            addpath(testCase.ExamplesFolder);
            testCase.addTeardown(@() rmpath(testCase.ExamplesFolder));
            model = gen_goland_wing();
            wing = model.Orphans(1).Children(1);
            A = wing.GetGlobalA();
            testCase.assertEqual(A*[1;0;0],[0;-1;0],AbsTol=1e-12); % span
            testCase.assertEqual(A*[0;1;0],[1;0;0],AbsTol=1e-12);  % leading edge points into the flow
        end
    end

    methods(Access=private)
        function [hingePos,tipStart,tipEnd] = drawHingedWing(testCase,rotation)
            % a 2m beam along x with a hinge at its tip (offset 0.1m in z, off the hinge axis) and a 1m wing beyond the hinge
            root = baff.Wing.UniformWing(2,0.1,0.1,baff.Material.Stiff,1,0.5);
            hinge = baff.Hinge(Offset=[0;0;0.1],eta=1,HingeVector=[0;1;0],Rotation=rotation);
            root.add(hinge);
            tip = baff.Wing.UniformWing(1,0.1,0.1,baff.Material.Stiff,1,0.5);
            hinge.add(tip);
            f = figure(Visible="off");
            testCase.addTeardown(@() close(f));
            hold on
            p = root.draw();
            hp = p(arrayfun(@(x) string(x.Tag)=="Hinge",p));
            hingePos = [mean(hp.XData);mean(hp.YData);mean(hp.ZData)];
            bp = p(arrayfun(@(x) string(x.Tag)=="Beam",p));
            tipBeam = bp(end);
            tipStart = [tipBeam.XData(1);tipBeam.YData(1);tipBeam.ZData(1)];
            tipEnd = [tipBeam.XData(end);tipBeam.YData(end);tipBeam.ZData(end)];
        end
        function ws = runExample(testCase,file,stopAt)
            % evaluate an example script up to the marker, returning its variables
            s = fileread(fullfile(testCase.ExamplesFolder,file));
            s = regexprep(s,'^\s*clear all','','lineanchors');
            k = strfind(s,stopAt);
            s = s(1:k(1)-1);
            ws = testCase.evalScript(s);
        end
        function ws = evalScript(~,code__) %#ok<INUSD>
            eval(code__);
            names__ = who;
            ws = struct();
            for idx__ = 1:numel(names__)
                if ~ismember(names__{idx__},{'ws','code__','names__','idx__'})
                    ws.(names__{idx__}) = eval(names__{idx__});
                end
            end
        end
    end
end
