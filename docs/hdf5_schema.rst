BAFF HDF5 file format
=====================

This page describes how a Baff model is stored in an HDF5 file (``baff.Model.ToBaff``), so that it can be
read or written from any language with an HDF5 library. The Matlab implementation (``baff.Model.FromBaff``) is
the reference; where this page and the code disagree, the code wins (and this page has a bug).

.. contents::
   :local:
   :depth: 2

Conventions
-----------

**Array orientation.** Matlab stores arrays column-major and ``h5info`` reports dimensions in Matlab order.
HDF5 itself (and C, Python/h5py, ...) is row-major, so every dataset below appears *transposed* in other
languages. This page quotes the **Matlab shape**, ``rows x N``:

========================  ============================================
Matlab shape (this page)  Shape seen from C / h5py
========================  ============================================
``3 x N``                 ``(N, 3)``
``9 x N``                 ``(N, 9)``
``1 x N``                 ``(N,)`` (or ``(N, 1)``)
========================  ============================================

**Matrices** (rotation matrices, inertia tensors, ...) are flattened *column-major* into 9 values. To rebuild
the 3x3 matrix from a row of 9 values use a column-major (Fortran-order) reshape, e.g. numpy
``reshape(3, 3, order="F")``.

**Indices** are 1-based (they come from Matlab). **Angles** are in degrees unless stated otherwise.
Units are not enforced by the format; the Matlab toolbox assumes SI (m, kg, Pa, N).

**Numbers** are 64-bit floats, including integer-valued quantities such as ``Index``. **Strings** are
variable-length HDF5 strings. Booleans are stored as 0 / 1 floats.

**Optional datasets.** Datasets marked *optional* below were added after v0.3.3. Readers should treat them
as absent in older files and fall back to the default given.

File layout
-----------

::

    /                          attributes: BaffVersion, MatlabVersion, Created, Author, Computer
    /Version                   string, the BAFF version that wrote the file
    /BAFF/
        Beam/                  one group per element type (see below)
        BluffBody/
        Constraint/
        Fuel/
        Hinge/
        Mass/
        Payload/
        Point/
        Wing/

Every element group exists in every file (empty groups have ``Qty = 0``), so a reader never needs to test for
a missing group. The element groups hold *all* elements of that type in the model, as columns of the
datasets; element ``i`` of a group is column ``i`` of each dataset.

The model's tree is not nested in the file. Instead every element has a ``Index`` that is unique across the
**whole model** (over all groups), and the tree is described by ``Parent`` / ``Children`` indices.

Common element datasets
-----------------------

Every element group ``/BAFF/<Type>/`` has attribute ``Qty`` (number of elements, N) and these datasets:

==============  ============  =======================================================================
Dataset         Shape         Description
==============  ============  =======================================================================
``Index``       ``1 x N``     Unique id of the element (1-based, unique across the whole model).
``Name``        ``1 x N``     Element name (string).
``Parent``      ``1 x N``     ``Index`` of the parent element, ``0`` if the element has no parent (an *orphan*).
``Children``    ``256 x N``   ``Index`` of each child. Unused rows are ``0`` or ``NaN`` (both mean "no child").
                              At most 256 children per element.
``Offset``      ``3 x N``     Position of the element's origin relative to its attachment point on the parent,
                              in the **parent's** axes.
``A``           ``9 x N``     3x3 rotation matrix of the element's axes relative to the parent's axes
                              (column-major).
``Eta``         ``1 x N``     Where on the parent's reference line the element is attached (normalised
                              position, see *Reference lines*).
``EtaLength``   ``1 x N``     Length the element's own ``Eta`` is normalised by (the "length" of a beam).
``isAbsolute``  ``1 x N``     *optional* (default 0). 1 if the element is located in the global frame rather than
                              relative to its parent.
``Meta``        ``1 x N``     JSON string of free-form user data (``{}`` if none). Round-tripping through JSON
                              is lossy for some types (e.g. scalars vs 1-element arrays).
==============  ============  =======================================================================

**Placing an element.** If a child of element *P* has offset *o*, rotation *A* and eta *e*, a point ``x``
given in the child's axes is, in the parent's axes::

    x_parent = P.pos(e) + o + A @ x          (the child's origin is P.pos(e) + o)

and recursively up to the orphan at the top of the tree, whose ``Offset`` / ``A`` are relative to the global
axes. ``P.pos(e)`` is the position of the reference line of *P* at ``e`` (zero for elements without one, such
as masses and points).

Element types
-------------

Each type below has the common datasets above, plus:

Point
~~~~~

A point in space which can carry a load.

===========  ==========  ===================================================
Dataset      Shape       Description
===========  ==========  ===================================================
``Force``    ``3 x N``   Applied force, in the point's axes. ``NaN`` = no force.
``Moment``   ``3 x N``   Applied moment, in the point's axes. ``NaN`` = no moment.
===========  ==========  ===================================================

Mass
~~~~

A lumped mass. Has the ``Point`` datasets, plus:

===================  ==========  =============================================================
Dataset              Shape       Description
===================  ==========  =============================================================
``mass``             ``1 x N``   Mass.
``InertiaTensor``    ``9 x N``   3x3 inertia tensor of the mass (column-major).
===================  ==========  =============================================================

Fuel / Payload
~~~~~~~~~~~~~~

A ``Mass`` whose contribution can be scaled. ``mass`` is the *capacity*; the mass used is
``mass * FillingLevel``. Both are excluded from the Operational Empty Mass.

================  ==========  =================================
Dataset           Shape       Description
================  ==========  =================================
``FillingLevel``  ``1 x N``   Fraction of capacity, 0 to 1.
================  ==========  =================================

Hinge
~~~~~

A rotation about an axis, applied to all the hinge's children.

===============  ==========  ==================================================================
Dataset          Shape       Description
===============  ==========  ==================================================================
``HingeVector``  ``3 x N``   Hinge axis, in the hinge's axes.
``Rotation``     ``1 x N``   Rotation about the axis, **degrees**.
``K``            ``1 x N``   Rotational stiffness.
``C``            ``1 x N``   Rotational damping.
``isLocked``     ``1 x N``   1 if the hinge is locked (no free rotation).
===============  ==========  ==================================================================

Constraint
~~~~~~~~~~

===================  ==========  ==================================================================
Dataset              Shape       Description
===================  ==========  ==================================================================
``ComponentNums``    ``1 x N``   Constrained degrees of freedom as digits, e.g. 123456 (1-3 translation
                                 along x/y/z, 4-6 rotation about x/y/z).
===================  ==========  ==================================================================

Beam
~~~~

A 1D structural reference line with properties defined at *stations*. Has no extra element datasets;
instead it has a ``BeamStations`` group, a ``Materials`` group, and attributes on the element group
itself:

=====================  ==============================================================================
Attribute              Description
=====================  ==============================================================================
``BeamStationsIdx``    ``N`` values: number of stations of each beam.
``MatsIdx``            One value per station (all beams): 1-based index into ``Materials``.
=====================  ==============================================================================

The stations of all beams are stored back to back. Beam *k* owns columns
``sum(BeamStationsIdx(1:k-1))+1`` to ``sum(BeamStationsIdx(1:k))``.

``BeamStations/`` (attribute ``Qty``, the total number of stations, M):

================  ==========  ==================================================================================
Dataset           Shape       Description
================  ==========  ==================================================================================
``Eta``           ``1 x M``   Normalised position along the beam. Must be non-decreasing within a beam.
``EtaDir``        ``3 x M``   Direction of the reference line from this station to the next, in the beam's axes
                              (nominally ``[1;0;0]``). Need not be a unit vector.
``StationDir``    ``3 x M``   The beam's local y-axis at the station (used e.g. for loads).
``A``             ``1 x M``   Cross-sectional area.
``I``             ``9 x M``   3x3 second moment of area tensor (column-major).
``J``             ``1 x M``   Torsion constant.
``Tau``           ``9 x M``   3x3 elongation tensor (column-major), identity by default.
================  ==========  ==================================================================================

The material of a station is ``Materials`` column ``MatsIdx(station)``.

BluffBody
~~~~~~~~~

A beam with volume (e.g. a fuselage). Same as Beam but the station group is ``BodyStations``, the
attribute is ``BodyStationsIdx``, and the stations have one more dataset:

================  ==========  =============================================================
Dataset           Shape       Description
================  ==========  =============================================================
``Radius``        ``1 x M``   Radius of the body at the station.
================  ==========  =============================================================

Wing
~~~~

A beam with a lifting surface. Has the Beam groups / attributes (``BeamStations``, ``Materials``,
``BeamStationsIdx``, ``MatsIdx``) and additionally ``AeroStations``, ``Airfoils`` and ``ControlSurface``
groups, with attributes on the element group:

=========================  =========================================================================
Attribute                  Description
=========================  =========================================================================
``AeroStationsIdx``        ``N`` values: number of aero stations of each wing.
``AirfoilsIdx``            One value per aero station (all wings): 1-based index into ``Airfoils``.
``ControlSurfacesIdx``     ``N`` values: number of control surfaces of each wing (may be 0).
=========================  =========================================================================

Aero stations (and control surfaces) of all wings are stored back to back, split per wing with the
``...Idx`` counts in the same way as the beam stations.

``AeroStations/`` (attribute ``Qty``, the total number of aero stations, M). The aero stations are
independent of the beam stations: each has its own ``Eta``.

====================  ==========  ===========================================================================
Dataset               Shape       Description
====================  ==========  ===========================================================================
``Eta``               ``1 x M``   Normalised position along the wing's beam.
``EtaDir``            ``3 x M``   Direction of the reference line (as for beam stations).
``StationDir``        ``3 x M``   Chordwise direction at the station; points from the beam towards the leading edge.
``Chord``             ``1 x M``   Chord length.
``Twist``             ``1 x M``   Twist, **degrees**, about the axis perpendicular to ``EtaDir`` and ``StationDir``.
``BeamLoc``           ``1 x M``   Chordwise position of the beam, as a fraction of the chord from the leading edge.
``ThicknessRatio``    ``1 x M``   Airfoil thickness / chord (scales the airfoil).
``LiftCurveSlope``    ``1 x M``   Local lift curve slope (per radian).
``LinearDensity``     ``1 x M``   Mass per unit length along the wing's beam, of the wing structure.
``LinearInertia``     ``9 x M``   3x3 inertia tensor per unit length (column-major).
``MassLoc``           ``1 x M``   Chordwise position of the distributed mass, as a fraction of the chord.
====================  ==========  ===========================================================================

The point at chordwise fraction ``p`` (0 = leading edge, 1 = trailing edge) is, relative to the beam
reference line, ``StationDir * (BeamLoc - p) * Chord``, then twisted.

``ControlSurface/`` (attribute ``Qty``, total number of control surfaces, K):

=======================  ==========  ====================================================================
Dataset                  Shape       Description
=======================  ==========  ====================================================================
``Names``                ``1 x K``   Name. Should be unique within a wing.
``Etas``                 ``2 x K``   Start and end eta of the surface along the wing.
``pChords``              ``2 x K``   Fraction of the chord that is control surface, at the start and end.
``LinkedNames``          ``1 x K``   *optional* (default ``""``). Name of the surface (in the same wing) this
                                     surface's motion is linked to. Empty = not linked.
``LinkedCoefficents``    ``1 x K``   *optional* (default 1). Gain applied to the linked surface's motion.
=======================  ==========  ====================================================================

Materials and Airfoils
~~~~~~~~~~~~~~~~~~~~~~

These are stored once per element group that uses them (``/BAFF/Beam/Materials``, ``/BAFF/Wing/Materials``,
``/BAFF/Wing/Airfoils``, ...). Only *distinct* materials / airfoils are stored; stations refer to them
by index (``MatsIdx`` / ``AirfoilsIdx``). Both groups have attribute ``Qty``.

``Materials/`` (Q materials):

==========  ==========  ====================================================================
Dataset     Shape       Description
==========  ==========  ====================================================================
``Name``    ``1 x Q``   Name (string).
``E``       ``1 x Q``   Young's modulus. ``Inf`` means "rigid" (the name ``Stiff`` is conventionally used).
``G``       ``1 x Q``   Shear modulus.
``nu``      ``1 x Q``   Poisson's ratio.
``rho``     ``1 x Q``   Density.
``yield``   ``1 x Q``   *optional* (default ``NaN``). Yield stress.
``uts``     ``1 x Q``   *optional* (default ``NaN``). Ultimate tensile strength.
==========  ==========  ====================================================================

``Airfoils/`` (Q airfoils). Airfoils may have different numbers of points; they are padded with ``NaN`` up to
the length of the longest one (P points), so readers must drop the ``NaN`` rows of each column.

==========  ==============  ===========================================================================
Dataset     Shape           Description
==========  ==============  ===========================================================================
``Name``    ``1 x Q``       Name (string).
``Cl_max``  ``1 x Q``       Maximum lift coefficient.
``Etas``    ``P x Q``       Chordwise positions (0 to 1) of the points of each airfoil.
``Ys``      ``P x 2Q``      Upper and lower surface of airfoil ``i`` in columns ``2i-1`` and ``2i``,
                            normalised to a maximum thickness of 1. Multiply by ``ThicknessRatio * Chord``
                            of the station to get the real shape.
==========  ==============  ===========================================================================

Reading a file
--------------

1. Read ``/BAFF/<Type>`` for each type; for each, read the common datasets and the type's own datasets.
2. For stationed elements, split the stations using the ``...Idx`` attributes and look up materials /
   airfoils via ``MatsIdx`` / ``AirfoilsIdx``.
3. Build a map from ``Index`` to element across all types, then link ``Parent`` / ``Children``.
   Elements with ``Parent == 0`` are the roots of the model.

Writing a file
--------------

Create the datasets as *extendable* (maximum size unlimited in the element dimension) and write all the
elements of a type at once; the Matlab implementation does this by first creating an empty template
(``baff.Model.GenTempHdf5``) so that every group and dataset exists even for an empty model. Set
``Qty`` on every group (``0`` for unused ones) and the ``...Idx`` attributes for stationed elements.
Index elements ``1..M`` over the whole model.

Versioning
----------

The file records the version of the toolbox that wrote it in ``/Version`` and the ``BaffVersion`` attribute.
Changes to the layout so far have only *added* optional datasets (listed as *optional* above), so older
files can be read by newer readers. Writers of new datasets should do the same, and readers should
ignore datasets they do not know.
