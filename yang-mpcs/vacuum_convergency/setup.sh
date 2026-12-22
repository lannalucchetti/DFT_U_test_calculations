#!/bin/bash

for xyz_file in coordinates/*.xyz; do
    base=$(basename "$xyz_file" .xyz)   # e.g., VPc_26x26x16
    dims="${base##*_}"                  # e.g., 26x26x16
    IFS='x' read -r a b c <<< "$dims"

    target_dir="$base"
    mkdir -p "$target_dir"

#remember to add:
# nstep = 1000 in CONTROL and
# &IONS
# ion_positions = 'default'
#/
#for relax runs

  cat > "$target_dir/${base}.in" << EOF
&CONTROL
  calculation = 'scf'
  restart_mode = 'from_scratch',
  prefix = 'V',
  etot_conv_thr = 1.000000000d-04
  forc_conv_thr = 1.0000000000d-03
  outdir = './out'
  pseudo_dir = '/home/BioPhoT-DB/Hubbard/pseudos/SSSP_1.3.0_PBE_efficiency'
  tprnfor = .true.
  tstress = .true.
  verbosity = 'high'
/
&SYSTEM
  ibrav = 0,
  nat = 57,
  ntyp = 4,
  ecutwfc = 60
  ecutrho = 480
  occupations = 'smearing',
  smearing = 'mv',
  degauss = 0.02,
  nspin = 2,
  starting_magnetization(1) = 0.5,
/
&ELECTRONS
  conv_thr = 1.00000000d-8
  electron_maxstep = 100
  mixing_beta = 0.4
  scf_must_converge = false
/
&IONS
ion_positions = 'default'
/
ATOMIC_SPECIES
V    50.9415      v_pbe_v1.4.uspp.F.UPF
C      12.0107    C.pbe-n-kjpaw_psl.1.0.0.UPF
N      14.0067    N.pbe-n-radius_5.UPF
H      1.00794    H.pbe-rrkjus_psl.1.0.0.UPF
ATOMIC_POSITIONS {angstrom}
EOF
    tail -n +3 "$xyz_file" >> "$target_dir/${base}.in"
    echo "" >> "$target_dir/${base}.in"
    cat >> "$target_dir/${base}.in" << EOF
K_POINTS {automatic}
 2 2 2 0 0 0
CELL_PARAMETERS {angstrom}
  ${a}.0   0.0    0.0
    0.0  ${b}.0   0.0
    0.0   0.0   ${c}.0
HUBBARD {ortho-atomic}
U V-3d 0.0001
EOF
cat > "$target_dir/${base}.hp.in" << EOF
&inputhp
 prefix = '$el',
 outdir = 'out',
 nq1 = 2, nq2 = 2, nq3 = 2,
 conv_thr_chi = 1.0d-8,
 iverbosity = 2
/
EOF


done