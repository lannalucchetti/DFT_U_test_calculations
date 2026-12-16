# DFT_U_test_calculations

Initial calculations are being performed on Yang's structures. 
Source: https://doi.org/10.1016/j.cej.2023.145101

Hubbard parameters are being calculated considering all structures/metal atoms as ferromagnetic metals.
The setup is slightly different from metals to insulators.
*magnetic metals*: smearing mv
*magnetic insulators*: smearing gaussian
Note: ferro or antiferro will change starting_magnetization magnitude, positive or negative, but the magnetization parameters are similar.

Scheme: run a pw.x scf with a very small Hubbard (0.0001) for metals, and higher initial value for
insulators; then run a hp.x calculation 

Note: the process will be slightly different for DACs, in which case we can split the Hubbard
calculation by species or by other parameters, determine them separately first in two calculations, and then put together.