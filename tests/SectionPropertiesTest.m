classdef SectionPropertiesTest < matlab.unittest.TestCase
    %SECTIONPROPERTIESTEST cross-section helpers of baff.station.Beam, checked against textbook formulas
    %   The beam runs along x, so I(1,1) is the polar second moment of area (about the beam axis),
    %   and I(2,2), I(3,3) are the bending second moments about y and z. (baff.station.Beam.Bar sets this convention
    %   and the FE models built from baff files use I(2,2) and I(3,3) for bending and J for torsion.)

    methods(Test)
        function BarTest(testCase)
            h = 0.2; w = 0.1;
            st = baff.station.Beam.Bar([0 1],h,w);
            testCase.assertEqual(st.A,[h*w h*w],AbsTol=1e-15);
            testCase.assertEqual(st.I(2,2,1),w*h^3/12,AbsTol=1e-15);
            testCase.assertEqual(st.I(3,3,1),h*w^3/12,AbsTol=1e-15);
            testCase.assertEqual(st.I(1,1,1),w*h^3/12+h*w^3/12,AbsTol=1e-15);
        end
        function BarTorsionConstantTest(testCase)
            % square bar: J = 0.1406 a^4 (Roark); the formula used is an approximation, good to about 1%
            a = 0.1;
            st = baff.station.Beam.Bar([0 1],a,a);
            testCase.assertEqual(st.J(1),0.1406*a^4,RelTol=0.02);
            % thin rectangle (b << a): J -> a b^3 / 3
            a = 1; b = 0.01;
            st = baff.station.Beam.Bar([0 1],a,b);
            testCase.assertEqual(st.J(1),a*b^3/3,RelTol=0.01);
            % same bar either way up
            testCase.assertEqual(baff.station.Beam.Bar([0 1],0.2,0.1).J,baff.station.Beam.Bar([0 1],0.1,0.2).J,AbsTol=1e-15);
        end
        function RodTest(testCase)
            d = 0.1; r = d/2;
            st = baff.station.Beam.Rod([0 1],d);
            testCase.assertEqual(st.A,[pi*r^2 pi*r^2],AbsTol=1e-15);
            % bending about both transverse axes is pi r^4 / 4
            testCase.assertEqual(st.I(2,2,1),pi*r^4/4,AbsTol=1e-15);
            testCase.assertEqual(st.I(3,3,1),pi*r^4/4,AbsTol=1e-15);
            % polar moment (and the torsion constant) is pi r^4 / 2
            testCase.assertEqual(st.I(1,1,1),pi*r^4/2,AbsTol=1e-15);
            testCase.assertEqual(st.J(1),pi*r^4/2,AbsTol=1e-15);
        end
        function AnnulusTest(testCase)
            do = 0.2; di = 0.1; ro = do/2; ri = di/2;
            st = baff.station.Beam.Annulus([0 1],do,di);
            testCase.assertEqual(st.A(1),pi*(ro^2-ri^2),AbsTol=1e-15);
            testCase.assertEqual(st.I(2,2,1),pi/4*(ro^4-ri^4),AbsTol=1e-15);
            testCase.assertEqual(st.I(3,3,1),pi/4*(ro^4-ri^4),AbsTol=1e-15);
            testCase.assertEqual(st.I(1,1,1),pi/2*(ro^4-ri^4),AbsTol=1e-15);
            testCase.assertEqual(st.J(1),pi/2*(ro^4-ri^4),AbsTol=1e-15);
        end
        function AnnulusWithNoHoleIsRodTest(testCase)
            a = baff.station.Beam.Annulus([0 1],0.1,0);
            r = baff.station.Beam.Rod([0 1],0.1);
            testCase.assertEqual(a.A,r.A,AbsTol=1e-15);
            testCase.assertEqual(a.I,r.I,AbsTol=1e-15);
            testCase.assertEqual(a.J,r.J,AbsTol=1e-15);
        end
        function HollowRectTest(testCase)
            h = 0.2; w = 0.1; t = 0.01;
            st = baff.station.Beam.HollowRect([0 1],h,w,t);
            testCase.assertEqual(st.A(1),h*w-(h-2*t)*(w-2*t),AbsTol=1e-15);
            % bending about y goes with the height cubed, as for Bar
            testCase.assertEqual(st.I(2,2,1),(w*h^3-(w-2*t)*(h-2*t)^3)/12,AbsTol=1e-15);
            testCase.assertEqual(st.I(3,3,1),(h*w^3-(h-2*t)*(w-2*t)^3)/12,AbsTol=1e-15);
            testCase.assertEqual(st.I(1,1,1),st.I(2,2,1)+st.I(3,3,1),AbsTol=1e-15);
            % torsion constant of a thin walled closed section (Bredt): 4 Am^2 t / perimeter of the mid line
            Am = (h-t)*(w-t);
            Sm = 2*((h-t)+(w-t));
            testCase.assertEqual(st.J(1),4*Am^2*t/Sm,RelTol=1e-12);
        end
        function HollowRectIsOuterMinusInnerBarTest(testCase)
            h = 0.2; w = 0.1; t = 0.01;
            hr = baff.station.Beam.HollowRect([0 1],h,w,t);
            outer = baff.station.Beam.Bar([0 1],h,w);
            inner = baff.station.Beam.Bar([0 1],h-2*t,w-2*t);
            testCase.assertEqual(hr.A,outer.A-inner.A,AbsTol=1e-15);
            testCase.assertEqual(hr.I,outer.I-inner.I,AbsTol=1e-15);
        end
        function HollowRectTooThickTest(testCase)
            testCase.assertError(@()baff.station.Beam.HollowRect([0 1],0.2,0.1,0.05),?MException);
        end
        function SectionMassTest(testCase)
            % a 0.1m diameter steel rod, 2m long
            rho = 7800;
            st = baff.station.Beam.Rod([0 1],0.1,Mat=baff.Material(200e9,0.3,rho));
            beam = baff.Beam(Stations=st,EtaLength=2);
            testCase.assertEqual(beam.GetElementMass(),rho*pi*0.05^2*2,RelTol=1e-12);
        end
    end
end
