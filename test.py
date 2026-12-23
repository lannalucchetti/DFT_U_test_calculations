from ase import Atoms
from ase.calculators.espresso import Espresso, EspressoProfile
from ase.io import read, write
from ase.io.espresso import write_espresso_in, read_espresso_out
import subprocess

# Pseudopotentials from SSSP Efficiency v1.3.0
#pseudopotentials = {'Na': 'na_pbe_v1.5.uspp.F.UPF', 'Cl': 'cl_pbe_v1.4.uspp.F.UPF'}

pseudopotentials = {'C': 'C.pbe-n-kjpaw_psl.1.0.0.UPF', 'H': 'H.pbe-rrkjus_psl.1.0.0.UPF'}

# Optionally create profile to override paths in ASE configuration:
profile = EspressoProfile(
    command='mpirun -np 4 /home/lanna/qe-7.4.1/bin/pw.x', pseudo_dir='/home/lanna/SSSP_1.3.0_PBE_efficiency/'
)

#calc = Espresso(profile=profile, pseudopotentials=pseudopotentials)

atoms = read('benz.xyz')
cell = [[10.0, 0.0, 0.0],
        [0.0, 10.0, 0.0],
        [0.0, 0.0, 5.0]]

atoms.cell = cell
atoms.pbc = True

input_data = {
    'calculation': 'scf',
    'restart_mode': 'from_scratch',
    'outdir': './out',
    'tprnfor': True,
    'etot_conv_thr': 1e-4,
    'forc_conv_thr': 1e-3,
    'verbosity': 'high',
    'ecutwfc': 60,
    'ecutrho': 480,
    'occupations': 'smearing',
    'degauss': 0.02,
    'smearing': 'mv',
    'nspin': 2,
    'starting_magnetization(1)': 0.5,
    'conv_thr': 1e-10,
    'electron_maxstep': 100,
    'mixing_beta': 0.4,
    'ion_dynamics': 'bfgs',
    'ion_positions': 'default',
}  # This flat dictionary will be converted to a nested dictionary where, for example, "calculation" will be put into the "control" section
# 'verbosity': 'high' - not always needed, but needed for Hubbard hp.x calculations, and for some post-processing
# dynamics, positions and maxstep will only be used for relax calculations
# for relax, remember to add nstep=1000 so the calculation has enough to go until convergency

calc = Espresso(profile=profile, input_data=input_data, kpts=None, pseudopotentials=pseudopotentials)

#write('pw.in', atoms, input_data=input_data, pseudopotentials=pseudopotentials, kpts=None, format='espresso-in')
# from ASE docs: If kpts is set to None, only the Γ-point will be included
# and QE will use routines optimized for Γ-point-only calculations.

# Hubbard is not implemented in the write_espresso_in function, we can add it manually
#additional_cards = ['HUBBARD (ortho-atomic)', 'U Ni-3d 6.0']

#write(
#    'pw_hubbard.in',
#    atoms,
#    input_data=input_data,
    # additional_cards=additional_cards,
#    format='espresso-in',
#)

# subprocess.run(
#     "source /opt/intel/oneapi/setvars.sh",
#     shell=True,
#     executable="/bin/bash")
atoms.calc = calc
energy = atoms.get_potential_energy()
print(energy)
#/home/lanna/PycharmProjects/DFT_U_test_calculations/.venv/bin/python /home/lanna/PycharmProjects/DFT_U_test_calculations/test.py