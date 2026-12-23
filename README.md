# DFT_U_test_calculations

Initial calculations are being performed on Yang's structures. 
Source: https://doi.org/10.1016/j.cej.2023.145101

The script `/home/lanna/PycharmProjects/DFT_U_test_calculations/yang-mpcs/xyz_files_of_optimized_structures/center.py`
takes Yang's structure and center in a box, with the dimensions that will be used for periodic calculations with QE.

`setup.sh` converts xyz coordinates into QE inputs in batch, already selecting pseudos and etc.

Calculations to consider the system isolated and gamma k-point sampling, therefore:
`
nq1, nq2, nq3	INTEGER
Default:	1,1,1
Parameters of the Monkhorst-Pack grid (no offset).
Same meaning as for nk1, nk2, nk3 in the input of pw.x.`

*Troubleshooting tip #1*: hp.x code crashes if the atom(s) where U is applied is not the first one in ATOMIC POSITIONS pwscf input file card.

# Ab-initio Hubbard calculations
General scheme: calculate U parameters in the usual method, then calculate it with exact d orbitals selected, following this: https://doi.org/10.1021/acs.jctc.5c01406 and examples 14-17(to confirm) from QE HP Documentation/examples.

Hubbard parameters are being calculated considering all structures/metal atoms as ferromagnetic metals 
(see: example04 and 09 from QE documentation).
The setup is slightly different from metals to insulators.
*magnetic metals*: smearing mv
*magnetic insulators*: smearing gaussian
Note: ferro or antiferro will change starting_magnetization magnitude, positive or negative, but the magnetization parameters are similar.

Scheme: run a pw.x scf with a very small Hubbard (0.0001) for metals, and higher initial value for
insulators; then run a hp.x calculation 

Note: the process will be slightly different for DACs, in which case we can split the Hubbard
calculation by species or by other parameters, determine them separately first in two calculations, and then put together.


# ASE-QE testing
WIP - setting up integration with ASE interface and with QE-DB_workflows to read/write files in the same format as they are in the group's database, as set up by Thor.
Right now the only way to run is to open a terminal in Pycharm, source setvars and then run the python script in this same shell session.