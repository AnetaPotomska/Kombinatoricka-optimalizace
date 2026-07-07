#!/bin/bash

PROGRAM=../src/a.out
alfa=0.95
N=50
penalty=0.8
neighbour_constant=2
DATASET=wuf20-91
VARIANT=R
DATA_DIR=../data
RESULTS_DIR=../results

INPUT_DIR=${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}/
OPTIMUM_FILE=${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}-opt.dat

FILES_MAX=10

FILES=($(ls "$INPUT_DIR" | sort -t'-' -k2,2n -k1,1 | head -n $FILES_MAX))

frozen_constant_start=0.0
frozen_constant_end=0.1
frozen_constant_step=0.01

echo "Frozen Constant & Avg SAT & Avg Rel Error & Rel Error (Sat=1) & Rel Error (Sat=0)"

for frozen_constant in $(seq $frozen_constant_start $frozen_constant_step $frozen_constant_end); do
    total_relative_error=0
    total_relative_error_only_satisfied=0
    total_relative_error_only_unsatisfied=0
    total_sat=0
    count=0
    count_satisfied=0
    count_unsatisfied=0

    for file in "${FILES[@]}"; do
        INPUT_FILE="${INPUT_DIR}/${file}"

        OUTPUT=$($PROGRAM "$alfa" "$N" "$penalty" "$neighbour_constant" "$frozen_constant" "$INPUT_FILE")

        SATISFIED=$(echo "$OUTPUT" | sed -n '3p' | awk '{print $2}')
        FOUND_WEIGHT=$(echo "$OUTPUT" | sed -n '4p' | awk '{print $2}')

        OPT_FILE_NAME=$(echo "$file" | sed 's/^w//; s/\.mwcnf$//')

        OPTIMUM=$(grep "^$OPT_FILE_NAME " "$OPTIMUM_FILE" | awk '{print $2}')

        if [[ -z "$OPTIMUM" ]]; then
            echo "Warning: No optimum found for $file, skipping..."
            continue
        fi

        RELATIVE_ERROR=$(echo "scale=6; (($FOUND_WEIGHT - $OPTIMUM) / $OPTIMUM) * 100" | bc | sed 's/-//')

        total_relative_error=$(echo "$total_relative_error + $RELATIVE_ERROR" | bc)
        total_sat=$(echo "$total_sat + $SATISFIED" | bc)
        count=$((count + 1))

        if [[ "$SATISFIED" -eq 1 ]]; then
            total_relative_error_only_satisfied=$(echo "$total_relative_error_only_satisfied + $RELATIVE_ERROR" | bc)
            count_satisfied=$((count_satisfied + 1))
        else
            total_relative_error_only_unsatisfied=$(echo "$total_relative_error_only_unsatisfied + $RELATIVE_ERROR" | bc)
            count_unsatisfied=$((count_unsatisfied + 1))
        fi
    done

    if (( count > 0 )); then
        avg_relative_error=$(echo "scale=6; $total_relative_error / $count" | bc)
        avg_sat=$(echo "scale=6; $total_sat / $count" | bc)

        if (( count_satisfied > 0 )); then
            avg_rel_error_sat=$(echo "scale=6; $total_relative_error_only_satisfied / $count_satisfied" | bc)
        else
            avg_rel_error_sat="N/A"
        fi

        if (( count_unsatisfied > 0 )); then
            avg_rel_error_unsat=$(echo "scale=6; $total_relative_error_only_unsatisfied / $count_unsatisfied" | bc)
        else
            avg_rel_error_unsat="N/A"
        fi
        
        echo "$frozen_constant & $avg_sat & $avg_relative_error & $avg_rel_error_sat & $avg_rel_error_unsat"
    else
        echo "$frozen_constant & No valid results"
    fi
done
