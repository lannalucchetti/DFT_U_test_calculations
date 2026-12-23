#!/bin/bash
#SBATCH --job-name=mpc
#SBATCH --time=12:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=16
#SBATCH --cpus-per-task=1
#SBATCH --ntasks-per-core=1
#SBATCH --mem-per-cpu=2600M
#SBATCH --account=lu_hpc_latvijas-1-17
#SBATCH --partition=power,regular

cd "$SLURM_SUBMIT_DIR" || exit 1
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
export SINGULARITYENV_OMP_NUM_THREADS=1 SINGULARITYENV_OPENBLAS_NUM_THREADS=1

mean_pss() {
    local launcher=$1 total=0 samples=0 best=0 sum count proc key value rest
    while kill -0 "$launcher" 2>/dev/null; do
        sum=0 count=0
        for proc in /proc/[0-9]*; do
            [[ -O "$proc" ]] || continue
            [[ $(<"$proc/comm") == pw.x ]] 2>/dev/null || continue
            grep -Fzxq -- "$PWD/V.scf.in" "$proc/cmdline" 2>/dev/null || continue
            while read -r key value rest; do
                [[ $key == Pss: ]] || continue
                ((sum += value, count += 1))
                break
            done 2>/dev/null < "$proc/smaps_rollup"
        done
        (( count > best )) && best=$count
        (( count == SLURM_NTASKS )) && ((total += sum, samples += 1))
        sleep 1
    done
    (( samples )) && printf 'Average total rank RAM: %s MiB (PSS, %s samples)\n' "$((total / samples / 1024))" "$samples" ||
        printf 'Average total rank RAM: unavailable (most ranks readable at once: %s, expected: %s)\n' "$best" "$SLURM_NTASKS"
}

module load gcc/gcc-11.2.0 fftw/3.3.8
start=$SECONDS
mpirun -np "$SLURM_NTASKS" "${PWD%/*}/qe-7.4.1/bin/pw.x" -in "$PWD/V.scf.in" >"$PWD/native.out" 2>"$PWD/native.err" &
#mpirun --mca plm '^slurm' --mca ras '^slurm' --host "localhost:$SLURM_NTASKS" --bind-to none -np "$SLURM_NTASKS" "${PWD%/*}/qe-7.4.1/bin/pw.x" -ndiag 16 -in "$PWD/V.scf.in" >"$PWD/native.out" 2>"$PWD/native.err" &
mean_pss "$!"
wait "$!"
native_rc=$?
(( native_rc )) || grep -q 'JOB DONE\.' "$SLURM_SUBMIT_DIR/native.out" || native_rc=1
printf 'Native: %s seconds (exit %s)\n' "$((SECONDS - start))" "$native_rc"
grep -A3 'Real-time Memory Report at c_bands' "$PWD/native.out" | tail -n 4

module purge
module load singularity
export SINGULARITYENV_OMPI_MCA_btl=self,vader
export SINGULARITYENV_OMPI_MCA_plm_rsh_agent=/bin/false
start=$SECONDS
singularity exec --cleanenv --bind "$PWD:$PWD" --pwd "$PWD" \
    --bind /home/BioPhoT-DB/Hubbard/pseudos/SSSP_1.3.0_PBE_efficiency \
    /home/BioPhoT-DB/CONTAINERS/QE/qe_7.4_2026.12_cpu_x8664_conda.sif \
    mpirun -np "$SLURM_NTASKS" pw.x -in "$PWD/V.scf.in" >"$PWD/conda.out" 2>"$PWD/conda.err" &
mean_pss "$!"
wait "$!"
conda_rc=$?
(( conda_rc )) || grep -q 'JOB DONE\.' "$SLURM_SUBMIT_DIR/conda.out" || conda_rc=1
printf 'Conda: %s seconds (exit %s)\n' "$((SECONDS - start))" "$conda_rc"
exit $((native_rc || conda_rc))
