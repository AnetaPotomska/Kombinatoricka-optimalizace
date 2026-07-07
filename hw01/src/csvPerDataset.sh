#!/bin/bash

# Hlavní složka s výsledky
baseDir="../results"
programs=( "gsat2" "probsat")
datasets=("ruf20-91_1000" "ruf36-157_5000" "ruf50-218_10000" "ruf75-320_30000")

for program in "${programs[@]}"; do
    for programDir in "${baseDir}/${program}"; do
        for datasetDir in "$programDir"/*; do
            # Skip if not folder
            if [[ ! -d "$datasetDir" ]]; then
                continue
            fi

            # Crete csv file + header
            datasetName=$(basename "$datasetDir")
            csvFile="$programDir/$datasetName.csv"

            {
                echo "Dataset name,# Satisfied,# Unsatisfied,# Steps,Avg success rate, Avg steps,Avg fined"
            } > "$csvFile"


            for file in "$datasetDir"/*; do                
                satisfiedCnt=0
                unsatisfiedCnt=0
                stepCnt=0
                runCnt=0
                penalizedRuntime=0
                
                while read -r iterations maxIteration filled clauses; do
                    if [[ $filled -eq $clauses ]]; then
                        satisfiedCnt=$((satisfiedCnt + 1))  
                    else
                        unsatisfiedCnt=$((unsatisfiedCnt + 1)) 
                    fi
                    
                    stepCnt=$((stepCnt + iterations))
                    runCnt=$((runCnt + 1))

                    if [[ $filled -eq $clauses ]]; then
                        penalizedRuntime=$((penalizedRuntime + iterations))
                    else
                        penalizedRuntime=$((penalizedRuntime + (10 * maxIteration)))
                    fi
                done < "$file"

                # Avgs
                if [[ $runCnt -gt 0 ]]; then
                    succRateAvg=$(printf "%.2f" "$(echo "scale=4; $satisfiedCnt / $runCnt * 100" | bc)")
                    stepsAvg=$(printf "%.2f" "$(echo "scale=4; $stepCnt / $runCnt" | bc)")
                    penalizedRuntimeAvg=$(printf "%.2f" "$(echo "scale=4; $penalizedRuntime / $runCnt" | bc)")
                else 
                    succRateAvg=0
                    stepsAvg=0
                    penalizedRuntimeAvg=0
                fi
                
                {
                    echo "$(basename "$file"),$satisfiedCnt,$unsatisfiedCnt,$stepCnt,$succRateAvg,$stepsAvg,$penalizedRuntimeAvg"
                } >> "$csvFile"
            done
        done
    done
done