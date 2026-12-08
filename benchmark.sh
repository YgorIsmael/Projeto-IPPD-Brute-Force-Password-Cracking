#!/usr/bin/env bash
#
# Benchmark harness for the three brute-force MD5 crackers.
#
# Experimental design (for statistical relevance):
#   * WORST CASE: by default the target hash is NOT in the search space, so
#     every version must scan the whole space of the chosen length -- the
#     measured time reflects real CPU work, not luck about where the password
#     happens to sit.
#   * CPU-BOUND LENGTH: use length 5 or 6 so the brute-force dominates process
#     startup (seconds/minutes, not milliseconds).
#   * REPETITIONS: each configuration is run REPS times (default 10); the
#     summary reports mean, sample standard deviation, median, min and max.
#   * MATCHED THREADS: OpenMP and PThread are run at the SAME thread counts
#     (THREADS list) so the effect of the thread count is isolated from the
#     effect of the library. The sequential program is the 1-thread baseline.
#
# Two CSV files are written:
#   results_raw.csv      one row per individual run
#   results_summary.csv  one row per (version, threads) configuration
#
# Usage:
#   ./benchmark.sh                                  # worst case, length 5, 10 reps
#   LENGTH=6 ./benchmark.sh
#   HASH=<md5hex> LENGTH=4 REPS=10 THREADS="1 2 4 8 16" ./benchmark.sh
#
# Configuration (environment variables):
#   HASH     target MD5 hash (default: 32 zeros -> not found -> full scan)
#   LENGTH   password length to scan (default 5)
#   REPS     repetitions per configuration (default 10)
#   THREADS  thread counts for the parallel versions (default "1 2 4 8 16")

set -u

HASH="${HASH:-00000000000000000000000000000000}"
LENGTH="${LENGTH:-5}"
REPS="${REPS:-10}"
THREADS="${THREADS:-1 2 4 8 16}"
RAW="${RAW:-results_raw.csv}"
SUMMARY="${SUMMARY:-results_summary.csv}"

ROOT="$(cd "$(dirname "$0")" && pwd)"
SEQ="$ROOT/Programa-Sequencial/password_bf"
OMP="$ROOT/Programa-OpenMP/password_openmp"
PT="$ROOT/Programa-PThread/password_pthread"

resolve_bin() {
    if   [ -x "$1" ];     then echo "$1"
    elif [ -x "$1.exe" ]; then echo "$1.exe"
    else echo ""; fi
}

build_all() {
    echo ">> building all versions..."
    for d in Programa-Sequencial Programa-OpenMP Programa-PThread; do
        if ! make -C "$ROOT/$d" >/dev/null 2>&1; then
            echo "ERROR: build failed in $d" >&2
            make -C "$ROOT/$d"
            exit 1
        fi
    done
}

# Compute mean, sample stddev, median, min, max from a list of numbers.
# Prints: mean,stddev,median,min,max
summarize() {
    printf '%s\n' "$@" | LC_ALL=C sort -n | LC_ALL=C awk '
        { a[NR] = $1; sum += $1 }
        END {
            n = NR;
            mean = sum / n;
            for (i = 1; i <= n; i++) { d = a[i] - mean; ss += d * d }
            std = (n > 1) ? sqrt(ss / (n - 1)) : 0;
            median = (n % 2) ? a[(n + 1) / 2] : (a[n / 2] + a[n / 2 + 1]) / 2;
            printf "%.6f,%.6f,%.6f,%.6f,%.6f", mean, std, median, a[1], a[n];
        }'
}

# Time one command. Prints: "<elapsed_seconds>|<stdout>"
run_timed() {
    local start end out
    start=$(date +%s.%N)
    out="$("$@" 2>/dev/null)"
    end=$(date +%s.%N)
    LC_ALL=C awk -v a="$start" -v b="$end" 'BEGIN{printf "%.6f", b - a}'
    printf '|%s' "$out"
}

# Time the sequential version (hash comes from a 3rd arg: fixed-length mode).
run_seq() {
    local start end out
    start=$(date +%s.%N)
    out="$("$SEQ_BIN" "$HASH" "$LENGTH" 2>/dev/null)"
    end=$(date +%s.%N)
    LC_ALL=C awk -v a="$start" -v b="$end" 'BEGIN{printf "%.6f", b - a}'
    printf '|%s' "$out"
}

# Run one configuration REPS times: append raw rows and one summary row.
# args: version threads run_command...
bench_config() {
    local version="$1" threads="$2"; shift 2
    local times=() r res elapsed out
    for r in $(seq 1 "$REPS"); do
        res="$("$@")"
        elapsed="${res%%|*}"
        out="${res#*|}"
        times+=("$elapsed")
        echo "$version,$threads,$LENGTH,$r,$elapsed,$out" >> "$RAW"
    done
    local stats; stats="$(summarize "${times[@]}")"
    echo "$version,$threads,$LENGTH,$REPS,$stats" >> "$SUMMARY"
    printf "   %-10s threads=%-3s  mean=%ss  (%s)\n" \
        "$version" "$threads" "${stats%%,*}" "${out:-<no output>}"
}

# ---- main ----------------------------------------------------------------
build_all
SEQ_BIN="$(resolve_bin "$SEQ")"
OMP_BIN="$(resolve_bin "$OMP")"
PT_BIN="$(resolve_bin "$PT")"

echo "version,threads,length,run,elapsed_seconds,result" > "$RAW"
echo "version,threads,length,reps,mean_s,stddev_s,median_s,min_s,max_s" > "$SUMMARY"

echo ">> hash:   $HASH"
echo ">> length: $LENGTH   reps: $REPS   threads: $THREADS"
case "$HASH" in
    00000000000000000000000000000000)
        echo ">> WORST CASE: hash not in the space -> full scan of length $LENGTH" ;;
esac
echo ">> writing: $RAW and $SUMMARY"
echo

# Sequential baseline (single thread, fixed-length worst-case mode).
bench_config "sequential" 1 run_seq

# OpenMP and PThread at matched thread counts.
for t in $THREADS; do
    bench_config "openmp"  "$t" run_timed "$OMP_BIN" "$HASH" "$LENGTH" "$t"
    bench_config "pthread" "$t" run_timed "$PT_BIN"  "$HASH" "$LENGTH" "$t"
done

echo
echo ">> done."
echo ">> summary:"
column -t -s, "$SUMMARY" 2>/dev/null || cat "$SUMMARY"
