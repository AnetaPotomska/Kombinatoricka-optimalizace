#!/bin/bash

PROGRAM=../src/a.out
alfa=0.99
Nk=1.6
penalty=0.8
neighbour_constant=2
frozen_constant=0.05
DATASETS=("wuf20-71" "wuf20-91" "wruf36-157" "wuf50-218" "wuf75-325" "wuf100-430") 
VARIANTS=("M" "N" "R" "Q")
DATA_DIR=../data
RESULTS_DIR=../results
FILES_MAX=100
SUMMARY_OUTPUT_FILE="$RESULTS_DIR/summary.csv"

echo "dataset_variant,avg_succ,avg_sat_clauses,avg_relative_error,min_relative_error,max_relative_error" > $SUMMARY_OUTPUT_FILE

for DATASET in "${DATASETS[@]}"; do
    for VARIANT in "${VARIANTS[@]}"; do
        INPUT_DIR="${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}/"
        OPTIMUM_FILE="${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}-opt.dat"
        FILES=($(ls "$INPUT_DIR" | sort -t'-' -k2,2n -k1,1 | head -n $FILES_MAX))

        total_sat=0
        total_sat_clauses=0
        total_relative_error=0
        min_relative_error=99999999  
        max_relative_error=-99999999 
        count=0

        for file in "${FILES[@]}"; do
            INPUT_FILE="${INPUT_DIR}/${file}"

            OUTPUT=$($PROGRAM "$alfa" "$Nk" "$penalty" "$neighbour_constant" "$frozen_constant" "$INPUT_FILE")

            SATISFIED=$(echo "$OUTPUT" | sed -n '3p' | awk '{print $2}')
            SAT_CLAUSES_CNT=$(echo "$OUTPUT" | sed -n '3p' | awk '{print $3}')
            FOUND_WEIGHT=$(echo "$OUTPUT" | sed -n '4p' | awk '{print $2}')
            
            OPT_FILE_NAME=$(echo "$file" | sed 's/^w//; s/\.mwcnf$//')

            if [ -f "$OPTIMUM_FILE" ]; then
                OPTIMUM=$(grep "^$OPT_FILE_NAME " "$OPTIMUM_FILE" | awk '{print $2}')
                
                if [ -n "$OPTIMUM" ]; then
                    RELATIVE_ERROR=$(echo "scale=6; (($FOUND_WEIGHT - $OPTIMUM) / $OPTIMUM) * 100" | bc | sed 's/-//')
                else
                    RELATIVE_ERROR=0
                fi
            else
                RELATIVE_ERROR=0
            fi

            if (( $(echo "$RELATIVE_ERROR < $min_relative_error" | bc -l) )); then
                min_relative_error=$RELATIVE_ERROR
            fi

            if (( $(echo "$RELATIVE_ERROR > $max_relative_error" | bc -l) )); then
                max_relative_error=$RELATIVE_ERROR
            fi

            total_relative_error=$(echo "$total_relative_error + $RELATIVE_ERROR" | bc)
            total_sat_clauses=$(echo "$total_sat_clauses + $SAT_CLAUSES_CNT" | bc)
            total_sat=$(echo "$total_sat + $SATISFIED" | bc)
            count=$((count + 1))
        done

        if (( count > 0 )); then
            avg_sat=$(echo "scale=6; $total_sat / $count" | bc)
            avg_sat_clauses=$(echo "scale=6; $total_sat_clauses / $count" | bc)
            avg_relative_error=$(echo "scale=6; $total_relative_error / $count" | bc)
            echo "${DATASET}_$VARIANT,$avg_sat,$avg_sat_clauses,$avg_relative_error,$min_relative_error,$max_relative_error" >> "$SUMMARY_OUTPUT_FILE"
        fi
    done
done
