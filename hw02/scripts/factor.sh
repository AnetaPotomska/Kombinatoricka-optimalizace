#!/bin/bash

PROGRAM=../src/a.out
penalty=0.8
neighbour_constant=2
frozen_constant=0.05
DATASETS=("wuf50-218")
VARIANT=M
DATA_DIR=../data
RESULTS_DIR=../results
FILES_MAX=10

alfa_start=0.87
alfa_end=0.99
alfa_step=0.03

Nk_start=0.4
Nk_end=4
Nk_step=0.4

SUMMARY_OUTPUT_FILE="$RESULTS_DIR/factorial_design_summary.csv"

for DATASET in "${DATASETS[@]}"; do
    INPUT_DIR="${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}/"
    OPTIMUM_FILE="${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}-opt.dat"

    FILES=($(ls "$INPUT_DIR" | sort -t'-' -k2,2n -k1,1 | head -n $FILES_MAX))

    for alfa in $(seq $alfa_start $alfa_step $alfa_end); do
        for Nk in $(seq $Nk_start $Nk_step $Nk_end); do
            total_sat=0
            total_relative_error=0
            count=0

            for file in "${FILES[@]}"; do
                INPUT_FILE="${INPUT_DIR}/${file}"

                OUTPUT=$($PROGRAM "$alfa" "$Nk" "$penalty" "$neighbour_constant" "$frozen_constant" "$INPUT_FILE")

                SATISFIED=$(echo "$OUTPUT" | sed -n '3p' | awk '{print $2}')
                FOUND_WEIGHT=$(echo "$OUTPUT" | sed -n '4p' | awk '{print $2}')
                
                OPT_FILE_NAME=$(echo "$file" | sed 's/^w//; s/\.mwcnf$//')
                OPTIMUM=$(grep "^$OPT_FILE_NAME " "$OPTIMUM_FILE" | awk '{print $2}')

                if [[ -z "$OPTIMUM" ]]; then
                    echo "Warning: No optimum found for $file, skipping..."
                    continue
                fi

                RELATIVE_ERROR=$(echo "scale=6; (($FOUND_WEIGHT - $OPTIMUM) / $OPTIMUM) * 100" | bc -l | sed 's/-//')

                total_sat=$(echo "$total_sat + $SATISFIED" | bc)
                total_relative_error=$(echo "$total_relative_error + $RELATIVE_ERROR" | bc)
                count=$((count + 1))
            done

            if (( count > 0 )); then
                avg_sat=$(echo "scale=6; $total_sat / $count" | bc)
                avg_relative_error=$(echo "scale=6; $total_relative_error / $count" | bc)
                echo "$alfa,$Nk,$avg_sat,$avg_relative_error" >> "$SUMMARY_OUTPUT_FILE"
            fi
        done
    done
done

echo "Alpha/Nk,"$(seq $Nk_start $Nk_step $Nk_end | tr '\n' ',' | sed 's/,$//')""

for alfa in $(seq $alfa_start $alfa_step $alfa_end); do
    line="$alfa"
    for Nk in $(seq $Nk_start $Nk_step $Nk_end); do
        avg_sat=$(grep "^$alfa,$Nk," "$SUMMARY_OUTPUT_FILE" | awk -F',' '{print $3}')
        avg_relative_error=$(grep "^$alfa,$Nk," "$SUMMARY_OUTPUT_FILE" | awk -F',' '{print $4}')
        if [[ -z "$avg_sat" || -z "$avg_relative_error" ]]; then
            line="$line,N/A"
        else
            line="$line,$avg_sat / $avg_relative_error"
        fi
    done
    echo "$line"
done
