#!/bin/bash
#SBATCH --job-name=mpc
#SBATCH --array=0-18
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=32
#SBATCH --cpus-per-task=1
#SBATCH --ntasks-per-core=1
#SBATCH --mem-per-cpu=2600M
#SBATCH --account=lu_hpc_latvijas-1-17
#SBATCH --partition=power,regular

set -euo pipefail
module purge
module load singularity

export SINGULARITYENV_OMP_NUM_THREADS=1
export SINGULARITYENV_OPENBLAS_NUM_THREADS=1
export SINGULARITYENV_OMPI_MCA_btl=self,vader
export SINGULARITYENV_OMPI_MCA_plm_rsh_agent=/bin/false

elements=(Ag Co Cr Cu Fe Ir Mn Mo Ni Os Pd Pt Re Rh Ru Tc V W Zn)
el="${elements[$SLURM_ARRAY_TASK_ID]}"

job_dir="$SLURM_SUBMIT_DIR"
run_dir="$job_dir/${el}Pc"
container="/home/BioPhoT-DB/CONTAINERS/QE/qe_7.4_2026.12_cpu_x8664_conda.sif"
pseudo_base="/home/BioPhoT-DB/Hubbard/pseudos/SSSP_1.3.0_PBE_efficiency"

if [[ ! -d "$run_dir" ]]; then
    printf 'Directory %s not found.\n' "$run_dir" >&2
    exit 1
fi

# 1. Run SCF calculation (pw.x)
singularity exec --cleanenv \
    --bind "$job_dir:$job_dir" \
    --bind "$pseudo_base" \
    --pwd "$run_dir" \
    "$container" \
    mpirun -np "$SLURM_NTASKS" pw.x -nk 4 -in "$el.scf.in" > "$run_dir/$el.scf.out" 2> "$run_dir/$el.scf.err"

if ! (grep -q 'convergence has been achieved' "$run_dir/$el.scf.out" && grep -q 'JOB DONE\.' "$run_dir/$el.scf.out"); then
    printf 'SCF failed or did not converge for %sPc\n' "$el" >&2
    exit 1
fi

# 2. Run Hubbard U linear-response calculation (hp.x)
singularity exec --cleanenv \
    --bind "$job_dir:$job_dir" \
    --bind "$pseudo_base" \
    --pwd "$run_dir" \
    "$container" \
    mpirun -np "$SLURM_NTASKS" hp.x -nk 4 -in "$el.hp.in" > "$run_dir/$el.hp.out" 2> "$run_dir/$el.hp.err"

if ! grep -q 'JOB DONE\.' "$run_dir/$el.hp.out"; then
    printf 'HP calculation failed for %sPc\n' "$el" >&2
    exit 1
fi

# Clean up heavy wavefunction scratch files after hp.x finishes
#rm -rf -- "$run_dir/out"