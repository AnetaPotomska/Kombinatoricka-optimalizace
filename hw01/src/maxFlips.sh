#!/bin/bash

gsat2=../programs/gsat2
probsat=../programs/probsat
dataFolder=../data
resultFolder=../results

datasetArray=("ruf20-91" "ruf36-157" "ruf50-218" "ruf75-320") 
maxFlipsTresholds=("300" "500" "1000" "1500" "2000" "5000" "10000" "15000" "20000" "25000" "30000" "35000" "40000")
MAX_INSTANCE_CALL=1

outputFile="${resultFolder}/maxFlips.csv"

mkdir -p "$resultFolder" && touch "$outputFile"

echo "dataset,maxFlips,gsat2SuccProb,probsatSuccProb" > "$outputFile"

for dataset in "${datasetArray[@]}"; do 
    datasetFolder="${dataFolder}/${dataset}"
    for maxFlips in "${maxFlipsTresholds[@]}"; do
        gsatSuccCnt=0
        probsatSuccCnt=0
        datasetFilesCnt=0
        for fileInstance in "$datasetFolder"/*; do
            ((datasetFilesCnt++))
            for i in $(seq 1 "$MAX_INSTANCE_CALL"); do
                # gsat2
                output=$(${gsat2} -r time -p 0.4 -i "$maxFlips" -T 1 "$fileInstance" 2>&1 >/dev/null)
                read -r first second third fourth <<< "$output"
                if [[ "$third" == "$fourth" ]]; then
                    ((gsatSuccCnt++))
                fi
                # probsat
                output=$(${probsat} -r time -i "$maxFlips" -T 1 "$fileInstance" 2>&1 >/dev/null)
                read -r first second third fourth <<< "$output"
                if [[ "$third" == "$fourth" ]]; then
                    ((probsatSuccCnt++))
                fi
            done
        done
        
        gsatAvgSucc=$(echo "scale=2; $gsatSuccCnt * 100 / ( $MAX_INSTANCE_CALL * $datasetFilesCnt )" | bc) 
        probsatAvgSucc=$(echo "scale=2; $probsatSuccCnt * 100 / ( $MAX_INSTANCE_CALL * $datasetFilesCnt )" | bc) 
        
        echo "$dataset,$maxFlips,$gsatAvgSucc,$probsatAvgSucc" >> "$outputFile"
    done
done
