#define NUM_FLOORS 5
#define NUM_ELEVATORS 2
#define MAX_REQS 5

// Estado dos elevadores e direcao (1 = subindo, 0 = descendo)
byte elevator_floor[NUM_ELEVATORS];
bit dir[NUM_ELEVATORS];

// Estado das portas e pedidos
bit doorisopen[NUM_FLOORS * NUM_ELEVATORS];
bit ext_request[NUM_FLOORS];
bit int_request[NUM_ELEVATORS * NUM_FLOORS];

// Escalonamento Round Robin
byte turn = 1;

// Macros auxiliares de indice e pedidos
#define DOOR_IDX(e, f) (((f)-1)*NUM_ELEVATORS + ((e)-1))

#define INT_IDX(e, f) (((e)-1)*NUM_FLOORS + ((f)-1))

#define HAS_REQ(id, f_idx) (ext_request[f_idx] == 1 || int_request[((id)-1)*NUM_FLOORS + (f_idx)] == 1)

#define TOTAL_REQS ( \
    ext_request[0] + ext_request[1] + ext_request[2] + ext_request[3] + ext_request[4] + \
    int_request[0] + int_request[1] + int_request[2] + int_request[3] + int_request[4] + \
    int_request[5] + int_request[6] + int_request[7] + int_request[8] + int_request[9] \
)

#define REQ_ABOVE(id, curr) ( \
    ((curr) <= 1 && HAS_REQ(id, 1)) || \
    ((curr) <= 2 && HAS_REQ(id, 2)) || \
    ((curr) <= 3 && HAS_REQ(id, 3)) || \
    ((curr) <= 4 && HAS_REQ(id, 4)) \
)

#define REQ_BELOW(id, curr) ( \
    ((curr) >= 2 && HAS_REQ(id, 0)) || \
    ((curr) >= 3 && HAS_REQ(id, 1)) || \
    ((curr) >= 4 && HAS_REQ(id, 2)) || \
    ((curr) >= 5 && HAS_REQ(id, 3)) \
)

#define CAN_ACT(e) ( \
    doorisopen[DOOR_IDX(e, elevator_floor[(e)-1])] == 1 || \
    HAS_REQ(e, elevator_floor[(e)-1]-1) || \
    REQ_ABOVE(e, elevator_floor[(e)-1]) || \
    REQ_BELOW(e, elevator_floor[(e)-1]) \
)

// Processo do elevador com Round Robin e algoritmo SCAN
proctype elevator(byte id) {
    do
        // Subir: mantem subida ou inverte se nao houver pedidos abaixo
        :: atomic {
            (turn == id || !CAN_ACT(3-id)) &&
            elevator_floor[id-1] < NUM_FLOORS &&
            doorisopen[DOOR_IDX(id, elevator_floor[id-1])] == 0 &&
            !HAS_REQ(id, elevator_floor[id-1]-1) &&
            REQ_ABOVE(id, elevator_floor[id-1]) &&
            (dir[id-1] == 1 || !REQ_BELOW(id, elevator_floor[id-1])) ->
            
            elevator_floor[id-1]++;
            if
                :: elevator_floor[id-1] == NUM_FLOORS -> dir[id-1] = 0
                :: else -> dir[id-1] = 1
            fi;
            printf("Elevator %d moved up to floor %d.\n", id, elevator_floor[id-1]);
            turn = 3 - id;
        }

        // Descer: mantem descida ou inverte se nao houver pedidos acima
        :: atomic {
            (turn == id || !CAN_ACT(3-id)) &&
            elevator_floor[id-1] > 1 &&
            doorisopen[DOOR_IDX(id, elevator_floor[id-1])] == 0 &&
            !HAS_REQ(id, elevator_floor[id-1]-1) &&
            REQ_BELOW(id, elevator_floor[id-1]) &&
            (dir[id-1] == 0 || !REQ_ABOVE(id, elevator_floor[id-1])) ->

            elevator_floor[id-1]--;
            if
                :: elevator_floor[id-1] == 1 -> dir[id-1] = 1
                :: else -> dir[id-1] = 0
            fi;
            printf("Elevator %d moved down to floor %d.\n", id, elevator_floor[id-1]);
            turn = 3 - id;
        }

        // Abrir porta e limpar pedidos do andar atual
        :: atomic {
            (turn == id || !CAN_ACT(3-id)) &&
            doorisopen[DOOR_IDX(id, elevator_floor[id-1])] == 0 &&
            HAS_REQ(id, elevator_floor[id-1]-1) ->

            doorisopen[DOOR_IDX(id, elevator_floor[id-1])] = 1;
            ext_request[elevator_floor[id-1]-1] = 0;
            int_request[INT_IDX(id, elevator_floor[id-1])] = 0;
            printf("Elevator %d opened door and served floor %d.\n", id, elevator_floor[id-1]);
            turn = 3 - id;
        }

        // Fechar porta
        :: atomic {
        (turn == id || !CAN_ACT(3-id)) &&
        doorisopen[DOOR_IDX(id, elevator_floor[id-1])] == 1 ->
        doorisopen[DOOR_IDX(id, elevator_floor[id-1])] = 0;
        printf("Elevator %d closed door at floor %d.\n", id, elevator_floor[id-1]);
        turn = 3 - id;
        }
    od
}

// Processo unico de pedidos com bloqueio de reclique no andar do elevador
proctype requests() {
    do
        // Pedidos externos (bloqueados se qualquer elevador estiver no andar)
        :: atomic { (TOTAL_REQS < MAX_REQS && ext_request[0] == 0 && elevator_floor[0] != 1 && elevator_floor[1] != 1) -> ext_request[0] = 1; printf("External request at floor 1.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && ext_request[1] == 0 && elevator_floor[0] != 2 && elevator_floor[1] != 2) -> ext_request[1] = 1; printf("External request at floor 2.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && ext_request[2] == 0 && elevator_floor[0] != 3 && elevator_floor[1] != 3) -> ext_request[2] = 1; printf("External request at floor 3.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && ext_request[3] == 0 && elevator_floor[0] != 4 && elevator_floor[1] != 4) -> ext_request[3] = 1; printf("External request at floor 4.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && ext_request[4] == 0 && elevator_floor[0] != 5 && elevator_floor[1] != 5) -> ext_request[4] = 1; printf("External request at floor 5.\n"); }

        // Pedidos internos do elevador 1
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[0] == 0 && elevator_floor[0] != 1) -> int_request[0] = 1; printf("Internal request: elevator 1, floor 1.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[1] == 0 && elevator_floor[0] != 2) -> int_request[1] = 1; printf("Internal request: elevator 1, floor 2.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[2] == 0 && elevator_floor[0] != 3) -> int_request[2] = 1; printf("Internal request: elevator 1, floor 3.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[3] == 0 && elevator_floor[0] != 4) -> int_request[3] = 1; printf("Internal request: elevator 1, floor 4.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[4] == 0 && elevator_floor[0] != 5) -> int_request[4] = 1; printf("Internal request: elevator 1, floor 5.\n"); }

        // Pedidos internos do elevador 2
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[5] == 0 && elevator_floor[1] != 1) -> int_request[5] = 1; printf("Internal request: elevator 2, floor 1.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[6] == 0 && elevator_floor[1] != 2) -> int_request[6] = 1; printf("Internal request: elevator 2, floor 2.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[7] == 0 && elevator_floor[1] != 3) -> int_request[7] = 1; printf("Internal request: elevator 2, floor 3.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[8] == 0 && elevator_floor[1] != 4) -> int_request[8] = 1; printf("Internal request: elevator 2, floor 4.\n"); }
        :: atomic { (TOTAL_REQS < MAX_REQS && int_request[9] == 0 && elevator_floor[1] != 5) -> int_request[9] = 1; printf("Internal request: elevator 2, floor 5.\n"); }
    od
}

// Inicializacao (arrays globais ja comecam zerados no Promela)
init {
    atomic {
        elevator_floor[0] = 1;
        elevator_floor[1] = 1;
        dir[0] = 1;
        dir[1] = 1;
        turn = 1;
        printf("Elevator system initialized with %d floors and %d elevators.\n",
        NUM_FLOORS, NUM_ELEVATORS);
        run elevator(1);
        run elevator(2);
        run requests();
    }
}

// Verification macros
#define open1 (doorisopen[0] == 1)
#define close1 (doorisopen[0] == 0)
#define open2 (doorisopen[2] == 1)
#define close2 (doorisopen[2] == 0)
#define open3 (doorisopen[4] == 1)
#define close3 (doorisopen[4] == 0)
#define ext_req_floor_1 (ext_request[0] == 1)
#define any_door_open_floor_1 (doorisopen[0] == 1 || doorisopen[1] == 1)
#define elev_1_at_floor_2 (elevator_floor[0] == 2)
#define e2_at_5 (elevator_floor[1] == 5)
#define e2_open_5 (doorisopen[9] == 1)
#define both_open_f2 (doorisopen[2] == 1 && doorisopen[3] == 1)

// LTL Properties

// Liveness:
// Toda requisição externa no andar 1 resulta eventualmente na abertura de uma porta nesse andar
ltl guaranteed_service {
    [] (ext_req_floor_1 -> <> any_door_open_floor_1)
}

// Se o elevador 2 chega ao andar 5, deve eventualmente abrir a porta lá
ltl no_wasted_trip_e2 {
    [] (e2_at_5 -> <> e2_open_5)
}

// Safety:
// A porta do andar 2 (elevador 1) só pode estar aberta se o elevador 1 estiver no andar 2
ltl physical_consistency {
    [] (open2 -> elev_1_at_floor_2)
}

// As duas portas nunca abrem juntas no andar 2
ltl no_simultaneous_open_f2 {
    [] (!both_open_f2)
}
