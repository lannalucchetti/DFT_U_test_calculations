#!/bin/bash

# Match only directories following the VPc_<a>x<b>x<c> pattern
shopt -s nullglob
dirs=(VPc_*x*x*/)
shopt -u nullglob

if (( ${#dirs[@]} == 0 )); then
    echo "ERROR: No VPc_*x*x*/ directories found in $(pwd)" >&2
    exit 1
fi

for dir in "${dirs[@]}"; do
    d="${dir%/}"


    grep -E "     Final energy             =    |PWSCF        :|     Estimated total dynamical RAM" $d/$d.out >> results.txt



done
