#!/bin/bash

json_file="/home/lanna/SSSP_1.3.0_PBE_efficiency/SSSP_1.3.0_PBE_efficiency.json"

declare -A atomic_weight=(
    [Ag]="107.8682"
    [Co]="58.933194"
    [Cr]="51.9961"
    [Cu]="63.546"
    [Fe]="55.845"
    [Ir]="192.217"
    [Mn]="54.938043"
    [Mo]="95.95"
    [Ni]="58.6934"
    [Os]="190.23"
    [Pd]="106.42"
    [Pt]="195.084"
    [Re]="186.207"
    [Rh]="102.90549"
    [Ru]="101.07"
    [Tc]="98.0"
    [V]="50.9415"
    [W]="183.84"
    [Zn]="65.38"
)

# Required so $orbital resolves to 3d, 4d, or 5d
declare -A d_shell=(
    [Co]="3d" [Cr]="3d" [Cu]="3d" [Fe]="3d" [Mn]="3d" [Ni]="3d" [V]="3d" [Zn]="3d"
    [Ag]="4d" [Mo]="4d" [Pd]="4d" [Rh]="4d" [Ru]="4d" [Tc]="4d"
    [Ir]="5d" [Os]="5d" [Pt]="5d" [Re]="5d" [W]="5d"
)

elements=(Ag Co Cr Cu Fe Ir Mn Mo Ni Os Pd Pt Re Rh Ru Tc V W Zn)

for el in "${elements[@]}"; do
  mass="${atomic_weight[$el]}"
  orbital="${d_shell[$el]}"
  xyz_file="/home/lanna/PycharmProjects/DFT_U_test_calculations/yang-mpcs/xyz_files_of_optimized_structures/centered_xyz_box/${el}Pc.xyz"
  target_dir="${el}Pc"

  # Extract filename, cutoff_wfc, and cutoff_rho from the JSON
  m_pseudo=$(jq -r --arg el "$el" '.[$el].filename' "$json_file")
  json_wfc=$(jq -r --arg el "$el" '.[$el].cutoff_wfc' "$json_file")
  json_rho=$(jq -r --arg el "$el" '.[$el].cutoff_rho' "$json_file")

  # Set defaults and override only if the JSON value is strictly higher
  m_ecutwfc=$(jq -nr --argjson val "$json_wfc" 'if $val > 60 then $val else 60 end')
  m_ecutrho=$(jq -nr --argjson val "$json_rho" 'if $val > 480 then $val else 480 end')
  printf "$json_rho"

  cat > "$el.scf.in" << EOF
&CONTROL
  calculation = 'scf'
  restart_mode = 'from_scratch',
  prefix = '$el',
  etot_conv_thr = 1.000000000d-04
  forc_conv_thr = 1.0000000000d-03
  outdir = 'out'
  pseudo_dir = '/home/BioPhoT-DB/Hubbard/pseudos/SSSP_1.3.0_PBE_efficiency'
  tprnfor = .true.
  tstress = .true.
  verbosity = 'high'
  nstep = 1
/
&SYSTEM
  ibrav = 0,
  nat = 57,
  ntyp = 4,
  ecutwfc = $m_ecutwfc
  ecutrho = $m_ecutrho
  occupations = 'smearing',
  smearing = 'mv',
  degauss = 0.02,
  nspin = 2,
  starting_magnetization(1) = 0.5,
  assume_isolated = 'mt'
/
&ELECTRONS
  conv_thr = 1.00000000d-10
  electron_maxstep = 200
  mixing_beta = 0.4
/
ATOMIC_SPECIES
$el    $mass      $m_pseudo
C      12.0107    C.pbe-n-kjpaw_psl.1.0.0.UPF
N      14.0067    N.pbe-n-radius_5.UPF
H      1.00794    H.pbe-rrkjus_psl.1.0.0.UPF
ATOMIC_POSITIONS {angstrom}
EOF
  tail -n +3 "$xyz_file" >> "$el.scf.in"   # Append coordinates without << EOF
  #echo "" >> "$el.scf.in"   # Ensure a clean newline before appending the remaining cards
  cat >> "$el.scf.in" << EOF
K_POINTS {automatic}
  1 1 1 0 0 0
CELL_PARAMETERS {angstrom}
 22.0  0.0  0.0
  0.0 22.0  0.0
  0.0  0.0 12.0
HUBBARD {ortho-atomic}
U $el-$orbital 0.0001
EOF
cat > $el.hp.in << EOF
&inputhp
 prefix = '$el',
 outdir = 'out',
 nq1 = 1, nq2 = 1, nq3 = 1,
 conv_thr_chi = 1.0d-8,
 iverbosity = 2
/
EOF

  mkdir -p "$target_dir"
  mv "$el.scf.in" "$el.hp.in" "$target_dir/"

done