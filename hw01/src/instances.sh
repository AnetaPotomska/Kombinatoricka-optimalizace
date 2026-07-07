#!/bin/bash

gsat2=../programs/gsat2
probsat=../programs/probsat
dataFolder=../data

# Init variables
MAX_TRIES=1
MAX_FLIPS=300
MAX_INSTANCE_CALL=1000
dataset=""
datasetFolder=""
program=""
runProgram=""

# Check if programs is known
checkProgram() {
    if [[ $program != "gsat2" && $program != "probsat" ]]; then
        echo "Unknow program: only possibilities are gsat and probsat"
        exit 1
    fi
}

# Check if dataset name was provided and if folder of that name exists
checkDataset() {
    if [[ -z "$dataset" || ! -d "$datasetFolder" || ! $(ls -A "$datasetFolder") ]]; then
        echo "Dataset $dataset doesn't exists"
        exit 1
    fi
}

# Parse arguments
while [ "$1" != "" ]; do
    case $1 in
        --maxTries=*)
            MAX_TRIES="${1#*=}"
            ;;
        --maxFlips=*)
            MAX_FLIPS="${1#*=}"
            ;;
        --maxInstanceCall=*)
            MAX_INSTANCE_CALL="${1#*=}"
            ;;
        --dataset=*)
            dataset="${1#*=}"
            datasetFolder="${dataFolder}/${dataset}"
            ;;
        --program=*)
            program="${1#*=}"
            ;;
        *)
            echo "Error: Invalid argument: $1"
            exit 1
    esac
    shift
done

checkProgram
checkDataset

# Crate output folder for particular program and dataset 
outputFolder="../results/${program}/${dataset}_${MAX_FLIPS}"
mkdir -p ${outputFolder}

for fileInstance in $datasetFolder/*
do
    fileName=$(basename "$fileInstance")
    outputFile=${outputFolder}/${fileName}
    for i in $(seq 1 "$MAX_INSTANCE_CALL")
    do
        # echo "Processing instance $fileInstance from dataset $dataset for:
        # - program $program
        # - max tries $MAX_TRIES
        # - max flips $MAX_FLIPS" 
        if [[ $program == "gsat2"  ]]; then
            ${gsat2} -r time -p 0.4 -i ${MAX_FLIPS} -T ${MAX_TRIES} $fileInstance > /dev/null 2>> $outputFile
        else 
            ${probsat} -r time -i ${MAX_FLIPS} -T ${MAX_TRIES} $fileInstance > /dev/null 2>> $outputFile
        fi
    done
done




