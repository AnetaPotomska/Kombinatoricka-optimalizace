PROGRAM=../src/a.out
alfa=0.99
Nk=1.6
penalty=0.8
neighbour_constant=2
frozen_constant=0.05
DATASET=wuf50-218
VARIANT=M
INSTANCE=wuf50-0199
DATA_DIR=../data
RESULTS_DIR=../results

INPUT_PATH=${DATA_DIR}/${DATASET}/${DATASET}-${VARIANT}/${INSTANCE}.mwcnf
ID=${DATASET}-${VARIANT}_${INSTANCE}
RESULT_DIR=${RESULTS_DIR}/${ID}
mkdir ${RESULT_DIR}
CSV_PATH=${RESULT_DIR}/${INSTANCE}.csv
OUTPUT_PATH=${RESULT_DIR}/${INSTANCE}.txt

$PROGRAM "$alfa" "$N" "$penalty" "$neighbour_constant" "$frozen_constant" "$INPUT_FILE" ${CSV_PATH} > ${OUTPUT_PATH}
