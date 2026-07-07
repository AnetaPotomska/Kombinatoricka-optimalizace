BINDIR?=../
LDLIBS+=-lm
CC=gcc ${DBG} -O ${TRACE} -Wall -Wpedantic
PROGS=gsat2 rngstart rngstub probsat
INSTALL_PROGS=gsat2 probsat

all: $(PROGS)
gsat2: gsat2.o sat_inst.o sat_sol.o xoshiro256plus.o rngctrl.o num_opts.o ctrlc_handler.o util_files.o
probsat: probsat.o sat_inst.o sat_sol.o xoshiro256plus.o rngctrl.o num_opts.o ctrlc_handler.o util_files.o
rngstart: rngstart.o xoshiro256plus.o rngctrl.o 
rngstub: rngstub.o xoshiro256plus.o rngctrl.o 

gsat2.o:: sat_inst.h sat_sol.h rngctrl.h xoshiro256plus.h
probsat.o:: sat_inst.h sat_sol.h rngctrl.h xoshiro256plus.h
rngstart.o:: rngctrl.h xoshiro256plus.h
rngstub.o:: rngctrl.h xoshiro256plus.h
sat_inst.o:: sat_inst.h 
sat_sol.o:: sat_sol.h xoshiro256plus.h
xoshiro256plus.o:: xoshiro256plus.h
rngctrl.o:: rngctrl.h xoshiro256plus.h
num_opts.o:: num_opts.h
ctrlc_handler.o:: ctrlc_handler.h
util_files.o:: util_files.h

clean:
	- rm *.o *.log ${PROGS}
	
install:
	cp ${INSTALL_PROGS} ${BINDIR}


