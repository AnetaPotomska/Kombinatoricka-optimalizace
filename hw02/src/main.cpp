#include <iostream>
#include <string>
#include <fstream>
#include <vector>
#include <sstream>
#include <math.h>
#include <random>
#include <chrono>

using namespace std;
using namespace std::chrono;

mt19937 e2;

void initRandom() {
    long long seed = std::time(0);
    e2 = mt19937(seed);
}

uint_fast32_t getRandInt() {
    return e2();
}

// 0 - 1
double getRandDouble() {
    return (double)getRandInt() / std::mt19937::max();
}

// ---------------------------------------------------------------------------------------------------

struct MWSATInstance {
    int variablesCount;
    int clausesCount;
    vector<int> weights;
    int sumWeight = 0;
    vector<vector<int>> clauses;

    friend std::ostream & operator << (std::ostream & stream, const MWSATInstance & instance) { 
        stream << instance.variablesCount << " " << instance.clausesCount << endl;
        for (auto w : instance.weights) {
            stream << w << " ";
        }
        stream << "= " << instance.sumWeight << endl;
        // for (const auto& clause : instance.clauses) {
        //     for (int literal : clause) {
        //         stream << literal << " ";
        //     }
        //     stream << "0" << endl; 
        // }
        return stream;
    }
};

struct Config {
    int Tstart;
    double Tend;
    double alpha;
    int innerStepsCountConstant;
    int innerStepsCount;
    double penaltyConstant;
    int neigbourConstant;
    double frozenConstant;
};

struct State {
    double cost;
    int weight = -1;
    int satisfiedClausesCount = 0;
    vector<bool> value;
};

struct StepValue {
    int step;
    double temperature;
    int weight; // only sum of weights of satisfied clauses
    double cost; // penalized weight for unsatisfied clauses
    int bestWeight;
    double bestCost;
    int clausesSatCount;
    int clausesSatBestCount;
};

struct Result {
    string name;
    int steps;
    int Tstart;
    double Tend;
    int clauses;
    bool sat;
    int satClauses;
    int unsatClauses;
    vector<bool> resultState;
    vector<StepValue> stepValues;
    int resultWeight;
    double resultCost;

    void setName(string path) {
        path = path.substr(path.find_last_of('/') + 1);
        path = path.substr(1, path.find_last_of('.') - 1);

        this->name = path;
    }
    
    friend std::ostream & operator << (std::ostream & stream, const Result & result) {
        stream << result.steps << ' ';
        stream << result.sat << ' ';
        stream << result.satClauses << ' ';
        stream << result.unsatClauses << ' ';
        stream << result.clauses << ' ';
        stream << result.Tstart << ' ';
        stream << result.Tend << ' ';
        stream << result.resultCost; 
        stream << endl;

        // jméno instance
        // dosažená váha řešení
        // řešení 
        stream << result.name << ' ';
        stream << result.resultWeight << ' ';
        int cnt = result.resultState.size();
        for (int i = 1; i <= cnt; ++i) {
            bool value = result.resultState.at(i-1);
            stream << i*(value ? 1 : -1) << " ";
        }
        stream << 0;
        stream << endl;
        return stream;
    }

    
    void printCsv(string filename) {
        std::ofstream csvFile;
        csvFile.open(filename);

        csvFile << "step,temperature,weight,cost,best_weight,best_cost,sat_clauses_count,sat_clauses_best_count\n";

        for (auto & step : this->stepValues) {
            csvFile << step.step << ',' << step.temperature << ',' << step.weight << ',' << step.cost << ',' << step.bestWeight << ',' << step.bestCost << ',' << step.clausesSatCount <<  ',' << step.clausesSatBestCount << '\n';
        }

        csvFile.close();
    }
};

bool loadConfig(int argc, char *argv[], Config & config) {
    if(argc < 7) {
        cerr << "Wrong number of arguments" << endl;
        return false;
    }

    config.alpha = stod(argv[1]);
    config.innerStepsCountConstant= stod(argv[2]);
    config.penaltyConstant = stod(argv[3]);
    config.neigbourConstant = stoi(argv[4]);
    config.frozenConstant = stod(argv[5]);

    if (config.innerStepsCount < 1 || config.alpha < 0.8 || config.alpha >= 1) {
        cerr << "Wrong parameters" << endl;
        return false;
    }
    return true;
}


bool loadMWcnfFile(const string problemFileName, MWSATInstance & problem) {
    // Open file
    ifstream inputInstanceFile;
    inputInstanceFile.open(problemFileName, std::ios::in);
    if (!inputInstanceFile.is_open() || !inputInstanceFile) {
        cerr << "File does not exist" << std::endl;
        return false;
    }

    // Read lines
    string line;
    while (getline (inputInstanceFile, line)) {
        // Ignore comments
        if (line[0] == 'c') {
            continue;
        }
        // Variables count & clauses count
        else if(line[0] == 'p') {
            string format;
            int variableCount, clauseCount;
            istringstream iss(line);
            iss >> format >> format >> variableCount >> clauseCount; 
            problem.variablesCount = variableCount;
            problem.clausesCount = clauseCount;
        } 
        // Weights
        else if (line[0] == 'w') {
            istringstream iss(line);
            char identifier;
            int num;
            iss >> identifier; 
            while (iss >> num && num != 0) {
                problem.sumWeight += num;
                problem.weights.push_back(num);
            }
        }
        // Clauses
        else {
            istringstream iss(line);
            int literal;
            vector<int> clause;
            while (iss >> literal && literal != 0) {
                clause.push_back(literal);
            }
            problem.clauses.push_back(clause);
        }
    }
    cout << problem;
    return true;
}

// ---------------------------------------------------------------------------------------------------

class StateSpace {
public:
    StateSpace(MWSATInstance instance): instance(instance) {}
    StateSpace() {}

    vector<bool> getRandomState() {
        vector<bool> state;
        for (int i = 0; i < instance.variablesCount; ++i) {
            state.push_back(getRandInt() % 2);
        }
        return state;
    }
    // for now random variable flip
    vector<bool> getRandomNeighbourSimple(vector<bool> & state) {       
        int n = state.size(); 
        int randomIndex = getRandInt() % n;  
        state[randomIndex] = !state[randomIndex];  
        return state;
    }

    vector<bool> getRandomNeighbour(vector<bool> state, int satisfiedClausesCount, int neighbourConstant) {
        if(isSat(satisfiedClausesCount)) {
            return getRandomNeighbourSimple(state);
        }

        vector<vector<int>> selectedClauses;

        // Select 1/factor of clauses
        for (const auto& clause : instance.clauses) {
            if (getRandInt() % neighbourConstant == 0) {
                selectedClauses.push_back(clause);
            }
        }

        vector<vector<int>> unsatisfiedClauses;

        // Find all unsatisfied
        for (const auto& clause : selectedClauses) {
            bool satisfied = false;
            for (int literal : clause) {
                if (state[abs(literal) - 1] == (literal > 0)) {
                    satisfied = true;
                    break;
                }
            }
            if (!satisfied) {
                unsatisfiedClauses.push_back(clause);
            }
        }

        // Flip random literal from chosen clause
        if (!unsatisfiedClauses.empty()) {
            const auto& chosenClause = unsatisfiedClauses[getRandInt() % unsatisfiedClauses.size()];
            int chosenLiteral = chosenClause[getRandInt() % chosenClause.size()];
            int chosenVar = abs(chosenLiteral) - 1;
            state[chosenVar] = !state[chosenVar];
        } 
        else {
            return getRandomNeighbourSimple(state);
        }

        return state;
    }

    int getStateWeight(vector<bool> state) {
        int weight = 0;
        for (int i = 0; i < state.size(); ++i) {
            weight += state[i] * instance.weights[i];
        }
        return weight;
    }

    int getSatisfiedClausesCount(vector<bool> state) {
        int satisfiedCount = 0;
        for (auto & clause : instance.clauses) {
            for (int literal : clause) {
                if((literal > 0) == state[abs(literal) - 1]) {
                    satisfiedCount += 1;
                    break;
                }
            }
        }
        return satisfiedCount;
    }

    bool isSat(vector<bool> state) {
        return isSat(getSatisfiedClausesCount(state));
    }

    bool isSat(int satClauses) {
        return satClauses == instance.clausesCount;
    }

private:
    MWSATInstance instance;
};

class SimulatedAnnealing {
public:
    SimulatedAnnealing(MWSATInstance instance, Config config):config(config), instance(instance) {
        stateSpace = StateSpace(instance);
    }

    // while (!frozen (T, …)) {
    //     while (!equilibrium (…)) {
    //         state = try(state);
    //         if (state.better(best)) state -> best;
    //     }
    //     T = cool (T, …);
    // }
    Result eval() {
        Result result;
        State state;
        state.value = stateSpace.getRandomState();
        setStateParameters(state);
        
        State bestState;
        bestState = state;

        config.Tstart = instance.sumWeight;
        config.Tend = 0.0000001;
        double T = config.Tstart;

        while (!frozen(T)) {
            initInner();
            while (!equilibrium()) {
                state = tryState(T, state);
                totalSteps++;

                StepValue stepValue;
                stepValue.step = totalSteps;
                stepValue.temperature = T;
                stepValue.weight = state.weight;
                stepValue.cost = state.cost;
                stepValue.bestWeight = bestState.weight;
                stepValue.bestCost = bestState.cost;
                stepValue.clausesSatCount = state.satisfiedClausesCount;
                stepValue.clausesSatBestCount = bestState.satisfiedClausesCount;
                result.stepValues.push_back(stepValue);

                if(state.cost > bestState.cost) {
                    bestState = state;
                }
            }
            T = cool(T);
        }

        result.resultState = bestState.value;
        result.resultWeight = bestState.weight;
        result.resultCost = bestState.cost;
        result.clauses = instance.clausesCount;
        result.satClauses = bestState.satisfiedClausesCount;
        result.unsatClauses = result.clauses - result.satClauses;
        result.steps= totalSteps;
        result.sat = stateSpace.isSat(result.satClauses);
        result.Tstart = config.Tstart;
        result.Tend = T;
        return result;
    }

private:
    int steps = 0;
    int totalSteps = 0;
    StateSpace stateSpace;
    MWSATInstance instance;
    Config config;
    int acceptedNeighbours = -1;

    void initInner() {
        steps = 0;
        acceptedNeighbours = 0;
    }

    bool frozen(double T) {
        return T < config.Tend || (acceptedNeighbours >= 0 && ((double)acceptedNeighbours / config.innerStepsCount) < config.frozenConstant);
    }

    double cool(double T) {
        return T * config.alpha;
    }

    bool equilibrium() {
        steps += 1;
        return steps >= config.innerStepsCount;
    }

    // function try (state) {
    //     q = Q.random_choose();
    //     new = q(state);
    //     if (new.better(state)) return new;
    //     δ = new.howmuchworse(state);
    //     if (random(0,1) < exp(- δ/T))return new;
    //     return state;
    // }
    State tryState(double T, State & oldState) {
        State neighbourState;
        neighbourState.value = stateSpace.getRandomNeighbour(oldState.value, oldState.satisfiedClausesCount, config.neigbourConstant);
        setStateParameters(neighbourState);

        // Always accept new better cost  
        if(neighbourState.cost > oldState.cost) {
            acceptedNeighbours++;
            return neighbourState;  
        }
        // Accept worse new state (neighbour) only with some probability
        else {
            double probability = exp((neighbourState.cost - oldState.cost) / T);
            double random01 = getRandDouble();
            if (random01 < probability) {
                acceptedNeighbours++;
                return neighbourState; 
            }
        }
        
        return oldState; // Stay with current state
    }

    void setStateCost(State & state) {
        if(stateSpace.isSat(state.satisfiedClausesCount)){
            state.cost = state.weight;
            return;
        }
        double penaltyFactor = (double)(state.satisfiedClausesCount) / instance.clausesCount;
        state.cost = (state.weight * penaltyFactor * config.penaltyConstant);
    }

    void setStateParameters(State & state) {
        state.satisfiedClausesCount = stateSpace.getSatisfiedClausesCount(state.value);
        state.weight = stateSpace.getStateWeight(state.value);
        setStateCost(state);
    }
};

// ---------------------------------------------------------------------------------------------------

int main(int argc, char *argv[]) {
    initRandom();

    Config config;
    if(!loadConfig(argc, argv, config)) {
        return 1;
    }

    string problemFileName = argv[6];
    MWSATInstance problem;
    if(!loadMWcnfFile(problemFileName, problem)){
        return 1;
    }
    config.innerStepsCount = config.innerStepsCountConstant * problem.variablesCount;
    SimulatedAnnealing sa(problem, config);

    Result result = sa.eval();
    result.setName(problemFileName);
    cout << result;

    if (argc == 8) {
        result.printCsv(argv[7]);
    }

    return 0;
}
