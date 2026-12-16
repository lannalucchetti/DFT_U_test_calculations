#!/bin/bash
#SBATCH --job-name=qe-si64-benchmark
#SBATCH --output=%j.out
#SBATCH --error=%j.err
#SBATCH --time=06:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=16
#SBATCH --ntasks-per-core=1
#SBATCH --mem-per-cpu=3000M
#SBATCH --account=lu_hpc_latvijas-1-17
#SBATCH --partition=power

set -euo pipefail
module load singularity

job_dir="$SLURM_SUBMIT_DIR"
results="$job_dir/results-$SLURM_JOB_ID"
mkdir "$results"
summary="$results/timings.tsv"
printf 'image\tstatus\texit_code\twall_seconds\n' > "$summary"

cpu_list=$(awk '/^Cpus_allowed_list:/ {print $2}' /proc/self/status)
printf 'Batch CPUs: %s\n' "$cpu_list" | tee "$results/batch-affinity.txt"
cpu_count=$(awk -v list="$cpu_list" 'BEGIN {
    n = split(list, ranges, ",")
    for (i = 1; i <= n; i++) {
        fields = split(ranges[i], ends, "-")
        count += (fields == 2 ? ends[2] - ends[1] + 1 : 1)
    }
    print count
}')
if (( cpu_count < SLURM_NTASKS )); then
    printf 'Batch shell can use %s CPUs for %s MPI ranks. Benchmark stopped before MPI launch.\n' "$cpu_count" "$SLURM_NTASKS" >&2
    exit 1
fi

export SINGULARITYENV_OMP_NUM_THREADS=1
export SINGULARITYENV_OMP_PROC_BIND=false
export SINGULARITYENV_OPENBLAS_NUM_THREADS=1
export SINGULARITYENV_MKL_NUM_THREADS=1

# qe_7.6_2026.12_cpu__amd__zen3avx_ollosc.sif
run_dir="$results/qe_7.6_2026.12_cpu__amd__zen3avx_ollosc"
mkdir -p "$run_dir/scratch"
cp "$job_dir/si64.in" "$run_dir/"
ln -s "$job_dir/pseudo" "$run_dir/pseudo"

printf '\nMemory before run 1 on %s\n' "$(hostname)"
free -h
start=$SECONDS
rc=0
timeout --kill-after=30s 40m singularity exec --bind "$job_dir:$job_dir" --pwd "$run_dir" "/home/BioPhoT-DB/CONTAINERS/QE/qe_7.6_2026.12_cpu__amd__zen3avx_ollosc.sif" mpirun -launcher fork -np "$SLURM_NTASKS" pw.x -nk 4 -in si64.in > "$run_dir/qe.out" 2> "$run_dir/qe.err" || rc=$?
elapsed=$((SECONDS - start))
status=failed
if (( rc == 0 )); then
    status=incomplete
    if grep -q 'convergence has been achieved' "$run_dir/qe.out" && grep -qE '^[[:space:]]*!.*total energy' "$run_dir/qe.out" && grep -q 'JOB DONE' "$run_dir/qe.out"; then
        status=ok
    fi
fi
printf '%s\t%s\t%s\t%s\n' 'qe_7.6_2026.12_cpu__amd__zen3avx_ollosc.sif' "$status" "$rc" "$elapsed" | tee -a "$summary"
rm -rf -- "$run_dir/scratch"
printf '\nMemory after %s exited and scratch was removed\n' "${run_dir##*/}"
free -h

# qe_7.6_2026.12_cpu__amd__zen5avx_ollosc.sif
run_dir="$results/qe_7.6_2026.12_cpu__amd__zen5avx_ollosc"
mkdir -p "$run_dir/scratch"
cp "$job_dir/si64.in" "$run_dir/"
ln -s "$job_dir/pseudo" "$run_dir/pseudo"

printf '\nMemory before run 2 on %s\n' "$(hostname)"
free -h
start=$SECONDS
rc=0
timeout --kill-after=30s 40m singularity exec --bind "$job_dir:$job_dir" --pwd "$run_dir" "/home/BioPhoT-DB/CONTAINERS/QE/qe_7.6_2026.12_cpu__amd__zen5avx_ollosc.sif" mpirun -launcher fork -bind-to none -np "$SLURM_NTASKS" pw.x -nk 4 -in si64.in > "$run_dir/qe.out" 2> "$run_dir/qe.err" || rc=$?
elapsed=$((SECONDS - start))
status=failed
if (( rc == 0 )); then
    status=incomplete
    if grep -q 'convergence has been achieved' "$run_dir/qe.out" && grep -qE '^[[:space:]]*!.*total energy' "$run_dir/qe.out" && grep -q 'JOB DONE' "$run_dir/qe.out"; then
        status=ok
    fi
fi
printf '%s\t%s\t%s\t%s\n' 'qe_7.6_2026.12_cpu__amd__zen5avx_ollosc.sif' "$status" "$rc" "$elapsed" | tee -a "$summary"
rm -rf -- "$run_dir/scratch"
printf '\nMemory after %s exited and scratch was removed\n' "${run_dir##*/}"
free -h

# qe_7.6_2026.12_cpu_x8664_conda.sif
run_dir="$results/qe_7.6_2026.12_cpu_x8664_conda"
mkdir -p "$run_dir/scratch"
cp "$job_dir/si64.in" "$run_dir/"
ln -s "$job_dir/pseudo" "$run_dir/pseudo"

printf '\nMemory before run 5 on %s\n' "$(hostname)"
free -h
start=$SECONDS
rc=0
SINGULARITYENV_UCX_TLS=self,posix,sysv timeout --kill-after=30s 40m singularity exec --bind "$job_dir:$job_dir" --pwd "$run_dir" /home/BioPhoT-DB/CONTAINERS/QE/qe_7.6_2026.12_cpu_x8664_conda.sif /opt/qe/bin/mpirun -np "$SLURM_NTASKS" /opt/qe/bin/pw.x -nk 4 -in si64.in > "$run_dir/qe.out" 2> "$run_dir/qe.err" || rc=$
elapsed=$((SECONDS - start))
status=failed
if (( rc == 0 )); then
    status=incomplete
    if grep -q 'convergence has been achieved' "$run_dir/qe.out" && grep -qE '^[[:space:]]*!.*total energy' "$run_dir/qe.out" && grep -q 'JOB DONE' "$run_dir/qe.out"; then
        status=ok
    fi
fi
printf '%s\t%s\t%s\t%s\n' 'qe_7.6_2026.12_cpu_x8664_conda.sif' "$status" "$rc" "$elapsed" | tee -a "$summary"
rm -rf -- "$run_dir/scratch"
printf '\nMemory after %s exited and scratch was removed\n' "${run_dir##*/}"
free -h

# qe_7.6_2026.12_cpu_x8664_ollosc.sif
run_dir="$results/qe_7.6_2026.12_cpu_x8664_ollosc"
mkdir -p "$run_dir/scratch"
cp "$job_dir/si64.in" "$run_dir/"
ln -s "$job_dir/pseudo" "$run_dir/pseudo"

printf '\nMemory before run 6 on %s\n' "$(hostname)"
free -h
start=$SECONDS
rc=0
timeout --kill-after=30s 40m singularity exec --bind "$job_dir:$job_dir" --pwd "$run_dir" "/home/BioPhoT-DB/CONTAINERS/QE/qe_7.6_2026.12_cpu_x8664_ollosc.sif" mpirun --mca plm isolated --bind-to none -np "$SLURM_NTASKS" pw.x -nk 4 -in si64.in > "$run_dir/qe.out" 2> "$run_dir/qe.err" || rc=$?
elapsed=$((SECONDS - start))
status=failed
if (( rc == 0 )); then
    status=incomplete
    if grep -q 'convergence has been achieved' "$run_dir/qe.out" && grep -qE '^[[:space:]]*!.*total energy' "$run_dir/qe.out" && grep -q 'JOB DONE' "$run_dir/qe.out"; then
        status=ok
    fi
fi
printf '%s\t%s\t%s\t%s\n' 'qe_7.6_2026.12_cpu_x8664_ollosc.sif' "$status" "$rc" "$elapsed" | tee -a "$summary"
rm -rf -- "$run_dir/scratch"
printf '\nMemory after %s exited and scratch was removed\n' "${run_dir##*/}"
free -h

# qe_7.6_2026.12_cpu_x8664_vanilla.sif
run_dir="$results/qe_7.6_2026.12_cpu_x8664_vanilla"
mkdir -p "$run_dir/scratch"
cp "$job_dir/si64.in" "$run_dir/"
ln -s "$job_dir/pseudo" "$run_dir/pseudo"

printf '\nMemory before run 7 on %s\n' "$(hostname)"
free -h
start=$SECONDS
rc=0
timeout --kill-after=30s 40m singularity exec --bind "$job_dir:$job_dir" --pwd "$run_dir" "/home/BioPhoT-DB/CONTAINERS/QE/qe_7.6_2026.12_cpu_x8664_vanilla.sif" mpirun --mca plm isolated --bind-to none -np "$SLURM_NTASKS" pw.x -nk 4 -in si64.in > "$run_dir/qe.out" 2> "$run_dir/qe.err" || rc=$?
elapsed=$((SECONDS - start))
status=failed
if (( rc == 0 )); then
    status=incomplete
    if grep -q 'convergence has been achieved' "$run_dir/qe.out" && grep -qE '^[[:space:]]*!.*total energy' "$run_dir/qe.out" && grep -q 'JOB DONE' "$run_dir/qe.out"; then
        status=ok
    fi
fi
printf '%s\t%s\t%s\t%s\n' 'qe_7.6_2026.12_cpu_x8664_vanilla.sif' "$status" "$rc" "$elapsed" | tee -a "$summary"
rm -rf -- "$run_dir/scratch"
printf '\nMemory after %s exited and scratch was removed\n' "${run_dir##*/}"
free -h

awk -F '\t' 'NR > 1 && $2 != "ok" {failed=1} END {exit failed}' "$summary"
