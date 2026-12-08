#!/usr/bin/env bash
#
# Benchmark harness for the three brute-force MD5 crackers.
#
# It builds each version, runs it several times against the SAME target hash,
# measures the wall-clock time of every run, and appends the results to a CSV
# file. The raw per-run times are stored so you can later compute the average
# runtime, the speedup (T_sequential / T_parallel) and the parallel efficiency
# (speedup / number_of_threads).
#
# Usage:
#   ./benchmark.sh                     # quick smoke test (default hash/length)
#   HASH=<md5hex> LENGTH=<n> ./benchmark.sh
#   REPS=5 THREADS="1 2 4 8" ./benchmark.sh
#
# Configuration (override through environment variables):
#   HASH     target MD5 hash, 32 hex characters
#   LENGTH   length of the target password (used by the parallel versions and
#            recorded for the sequential one)
#   REPS     how many times to repeat each configuration (default 3)
#   THREADS  list of OMP_NUM_THREADS values to sweep for the OpenMP version
#   CSV      output file (default results.csv)

set -u

# ---- configuration -------------------------------------------------------
# Default target: md5("K9z") -> length 3. Override HASH/LENGTH for real runs.
HASH="${HASH:-ea09317e7f87a4cfbd821770a325359e}"
LENGTH="${LENGTH:-3}"
REPS="${REPS:-3}"
THREADS="${THREADS:-1 2 4 8}"
CSV="${CSV:-results.csv}"

ROOT="$(cd "$(dirname "$0")" && pwd)"
SEQ_DIR="$ROOT/Programa-Sequencial"
OMP_DIR="$ROOT/Programa-OpenMP"
PT_DIR="$ROOT/Programa-PThread"

# ---- helpers -------------------------------------------------------------

# Resolve a binary name to the actual file (adds .exe on Windows/MSYS2).
resolve_bin() {
    local path="$1"
    if   [ -x "$path" ];       then echo "$path"
    elif [ -x "$path.exe" ];   then echo "$path.exe"
    else echo ""; fi
}

# Build every version; abort if any build fails.
build_all() {
    echo ">> building all versions..."
    for d in "$SEQ_DIR" "$OMP_DIR" "$PT_DIR"; do
        if ! make -C "$d" >/dev/null 2>&1; then
            echo "ERROR: build failed in $d" >&2
            make -C "$d"   # re-run to show the error
            exit 1
        fi
    done
}

# elapsed_seconds = high-resolution wall clock around a command.
# Prints "<elapsed_seconds>|<stdout of the command>".
run_timed() {
    local start end out
    start=$(date +%s.%N)
    out="$("$@" 2>/dev/null)"
    end=$(date +%s.%N)
    LC_ALL=C awk -v a="$start" -v b="$end" 'BEGIN{ printf "%.6f", b - a }'
    printf '|%s' "$out"
}

# Extract the cracked password from a "found: <pw>" line ("" if not found).
parse_password() {
    case "$1" in
        found:*) echo "${1#found: }" ;;
        *)       echo "" ;;
    esac
}

# Append one measured run to the CSV.
# args: version threads run elapsed output
record() {
    local version="$1" threads="$2" run="$3" elapsed="$4" output="$5"
    local found pw
    if [ -n "$(parse_password "$output")" ]; then found=1; else found=0; fi
    pw="$(parse_password "$output")"
    echo "$version,$threads,$run,$LENGTH,$elapsed,$found,$pw" >> "$CSV"
    printf "   %-18s threads=%-3s run=%s  %ss  (%s)\n" \
        "$version" "$threads" "$run" "$elapsed" "${output:-<no output>}"
}

# ---- main ----------------------------------------------------------------

build_all

SEQ_BIN="$(resolve_bin "$SEQ_DIR/password_bf")"
OMP_BIN="$(resolve_bin "$OMP_DIR/password_openmp")"
PT_BIN="$(resolve_bin "$PT_DIR/password_pthread")"

# number of threads the pthread version actually spawns (one per first letter)
PT_THREADS=$(printf '%s' "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890" | wc -c)

# Write the CSV header only if the file is new.
if [ ! -f "$CSV" ]; then
    echo "version,threads,run,length,elapsed_seconds,found,password" > "$CSV"
fi

echo ">> target hash: $HASH   length: $LENGTH   reps: $REPS"
echo ">> writing results to: $CSV"

# Sequential: single thread, reads the hash from stdin.
for r in $(seq 1 "$REPS"); do
    res="$(echo "$HASH" | { start=$(date +%s.%N); out="$("$SEQ_BIN" 2>/dev/null)"; \
           end=$(date +%s.%N); \
           LC_ALL=C awk -v a="$start" -v b="$end" 'BEGIN{printf "%.6f",b-a}'; \
           printf '|%s' "$out"; })"
    record "sequential" 1 "$r" "${res%%|*}" "${res#*|}"
done

# OpenMP: sweep the thread count so efficiency can be computed.
for t in $THREADS; do
    for r in $(seq 1 "$REPS"); do
        res="$(OMP_NUM_THREADS=$t run_timed "$OMP_BIN" "$HASH" "$LENGTH")"
        record "openmp" "$t" "$r" "${res%%|*}" "${res#*|}"
    done
done

# PThread: fixed thread count (one worker per first character).
for r in $(seq 1 "$REPS"); do
    res="$(run_timed "$PT_BIN" "$HASH" "$LENGTH")"
    record "pthread" "$PT_THREADS" "$r" "${res%%|*}" "${res#*|}"
done

echo ">> done. $(( $(wc -l < "$CSV") - 1 )) rows in $CSV"
