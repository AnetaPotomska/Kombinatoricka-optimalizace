#!/bin/bash

#dataset:maxFlips - every maxFlips is determined from maxFlips.sh csv table
 
datasetMaxFlipsArray=("ruf20-91:1000" "ruf36-157:5000" "ruf50-218:10000" "ruf75-320:30000")
programs=("probsat" "gsat2")
script="./instances.sh"

for datasetEntry  in "${datasetMaxFlipsArray[@]}"; do 
    dataset="${datasetEntry%%:*}"
    maxFlips="${datasetEntry##*:}"
    datasetFolder="${dataFolder}/${dataset}"
    for program in "${programs[@]}"; do
        "$script" --maxFlips="$maxFlips" --dataset="$dataset" --program="$program"
    done
done    