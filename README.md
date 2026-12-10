# BAFF (Bristol Aircraft File Format)
A matlab toolbox to create platform / analysis tool agnostic files defining aircraft geometries.

Items such as the fuselage / wings / engines can be defined programmatically and can be saved in a format that is independent of a particular analysis tool.

Currently BAFF geometries can only be generated in Matlab, however all BAFF aircraft can be saved to an hdf5 file, which *could* be read by any analysis tool on any platform.

## Analysis Tools using BAFF files

[ADS](https://github.com/DCRG-Bristol/ads) - A tool to generate Nastran models and run aeroelastic simulations

## Getting Started
- Install with [pim](https://github.com/DCRG-Bristol/pim), which also installs the packages BAFF depends on (see `requirements.txt`):
    - `pim install -u https://github.com/DCRG-Bristol/baff.git`
    - or, to work on a local clone: `pim install -u <path/to/baff> --local -e`
- Or clone / download the repository, add the folder `tbx` to the path, and install the packages in `requirements.txt` yourself.
- have a look at the examples in the 'Examples' folder to get a flavour of what you can currently do.

### Prerequisites

Requires MATLAB R2022a (9.12) or later. The toolbox was developed on R2022a, but the test suite is only run (in CI) on the latest MATLAB release, so older releases are not tested. Each GitHub release says which MATLAB version it was tested with.

Requires the `dcrg` package from [matlab-utilities](https://github.com/DCRG-Bristol/matlab-utilities) (listed in `requirements.txt`). The library uses `dcrg.geom.Rodrigues`; the examples and tests also use `dcrg.rotxd` / `rotyd` / `rotzd` and `dcrg.tern`.

See [docs/hdf5_schema.rst](docs/hdf5_schema.rst) for a description of the HDF5 file format.

## Running the tests
- To run the core set of tests type `runtests([path/to/folder/tests])`

## Versioning

We use [SemVer](http://semver.org/) for versioning. For the versions available, see the [tags on this repository](https://github.com/farg-bristol/Matran/tags). 

## Authors
* **fh9g12**

See also the list of [contributors](https://github.com/DCRG-bristol/baff/contributors) who participated in this project.

## License

This project is licensed under the Apache License - see the [LICENSE.md](https://github.com/farg-bristol/Matran/blob/master/LICENSE) file for details

## Acknowledgments