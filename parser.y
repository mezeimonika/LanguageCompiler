%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

void yyerror(const char *s);
int yylex();
extern int yylineno;
extern FILE *asm_out, *ir_file;

static int in_text_section = 0;

void enter_data_section() {
    if (asm_out && in_text_section) {
        fprintf(asm_out, ".section .data\n");
        in_text_section = 0;
    }
}

void enter_text_section() {
    static int start_printed = 0;
    if (asm_out && !in_text_section) {
        fprintf(asm_out, ".section .text\n");
        if (!start_printed) {
            fprintf(asm_out, ".global _start\n_start:\n");
            start_printed = 1;
        }
        in_text_section = 1;
    }
}

struct Symbol {
    char* name;
    char* type;
    int val_int;
    float val_float;
    int initialized;
    struct Symbol* next;
};

struct Symbol* symbolTable = NULL;

void emit(const char* op, const char* arg1, int val, const char* label) {
    if (!asm_out || !ir_file) return;

    if (label)
        fprintf(ir_file, "%s: ", label);
    if (arg1)
        fprintf(ir_file, "%s %s, %d\n", op, arg1, val);
    else
        fprintf(ir_file, "%s %d\n", op, val);

    if (strcmp(op, "STORE") == 0) {
        fprintf(asm_out, "    movl $%d, %s\n", val, arg1);
        fprintf(asm_out, "    movl $%d, %%eax\n", val);
    }
    else if (strcmp(op, "PRINT_EXIT") == 0) {
        fprintf(asm_out, "    movl $%d, %%edi\n", val);
        fprintf(asm_out, "    movq $60, %%rax\n");
        fprintf(asm_out, "    syscall\n");
    }
    else if (strcmp(op, "IF_HEADER") == 0 || strcmp(op, "WHILE_COND") == 0) {
        fprintf(asm_out, "    cmpl $0, %%eax\n");
        fprintf(asm_out, "    je %s\n", label);
    }
    else if (strcmp(op, "JUMP") == 0) {
            fprintf(asm_out, "    jmp %s\n", label);
    }
    else if (strcmp(op, "LABEL") == 0) {
        fprintf(asm_out, "    %s:\n", label);
    }
}

void updateVarValue(char* name, int val) {
    struct Symbol* current = symbolTable;
    while (current) {
        if (strcmp(current->name, name) == 0) {
            if (strcmp(current->type, "bool") == 0) {
                if (val != 0 && val != 1) {
                    fprintf(stderr, "Avertisment SEMANTIC: Valoare non-booleana (%d) atribuita variabilei bool '%s' la linia %d\n", val, name, yylineno);
                }
            }
            current->val_int = val;
            current->initialized = 1;
            return;
        }
        current = current->next;
    }
}

int getVarValue(char* name) {
    struct Symbol* current = symbolTable;
    while (current) {
        if (strcmp(current->name, name) == 0) {
            if (!current->initialized) {
                fprintf(stderr, "Eroare SEMANTICA: Variabila '%s' folosita fara a fi initializata la linia %d\n", name, yylineno);
                exit(1);
            }
            return current->val_int;
        }
        current = current->next;
    }
    return 0;
}

void addVar(char* name, char* type) {
    struct Symbol* current = symbolTable;
    while (current) {
        if (strcmp(current->name, name) == 0) {
            fprintf(stderr, "Eroare SEMANTICA: Variabila '%s' redefinita la linia %d\n", name, yylineno);
            exit(1);
        }
        current = current->next;
    }
    struct Symbol* new_sym = malloc(sizeof(struct Symbol));
    new_sym->name = strdup(name);
    new_sym->type = strdup(type);
    new_sym->initialized = 0;
    new_sym->next = symbolTable;
    symbolTable = new_sym;
    int was_in_text = in_text_section;
    enter_data_section();
    if(asm_out)
        fprintf(asm_out, "    %s: .long 0\n", name);
    if (was_in_text)
        enter_text_section();
}

void checkVar(char* name) {
    struct Symbol* current = symbolTable;
    while (current) {
        if (strcmp(current->name, name) == 0) return;
        current = current->next;
    }
    fprintf(stderr, "Eroare SEMANTICA: Variabila '%s' nedeclarata la linia %d\n", name, yylineno);
    exit(1);
}

void checkDivision(int divisor) {
    if (divisor == 0) {
        fprintf(stderr, "Eroare SEMANTICA la linia %d: Impartire la zero!\n", yylineno);
        exit(1);
    }
}

void checkSqrt(int value) {
    if (value < 0) {
        fprintf(stderr, "Eroare SEMANTICA la linia %d: Radical dintr-un numar negativ (%d)!\n", yylineno, value);
        exit(1);
    }
}

void free_str(char* s) {
    if (s) free(s);
}

%}

%union {
    int val;
    float fval;
    char* str;
}

%token <str> ID
%token <val> INT_VAL
%token <fval> FLOAT_VAL
%token INT FLOAT BOOL IF WHILE PRINT ASSIGN PLUS DIV SEMI LPAREN RPAREN LBRACE RBRACE MINUS MULTIPLY SQRT POW
%token EQ NEQ LT GT LEQ GEQ AND OR NOT MOD

%type <val> expression
%type <val> if_header
%type <val> while_start

%left OR
%left AND
%left EQ NEQ LT GT LEQ GEQ
%left PLUS MINUS
%left MULTIPLY DIV MOD
%right POW
%right NOT
%left SQRT

%%
program:
    { if(asm_out) fprintf(asm_out, ".section .data\n"); }
    statements;

statements: statement | statements statement ;

statement:
    INT ID SEMI {
        addVar($2, "int");
        free_str($2);
    }
    | FLOAT ID SEMI {
        addVar($2, "float");
        free_str($2);
    }
    | BOOL ID SEMI {
        addVar($2, "bool");
        free_str($2);
    }
    | ID ASSIGN expression SEMI {
        checkVar($1);
        updateVarValue($1, $3);

        enter_text_section();
        emit("STORE", $1, $3, NULL);
        free_str($1);
    }
    | PRINT LPAREN expression RPAREN SEMI {
        enter_text_section();
        emit("PRINT_EXIT", "status", $3, NULL);
    }
    | if_stmt
    | while_stmt ;

    while_stmt: while_start LBRACE statements RBRACE {
        char lbl_start[32], lbl_end[32];
        sprintf(lbl_start, "L_start_while_%d", $1);
        sprintf(lbl_end, "L_end_while_%d", $1);

        emit("JUMP", NULL, 0, lbl_start);
        emit("LABEL", NULL, 0, lbl_end);
    };

    while_start: WHILE LPAREN {
        enter_text_section();
        static int w_cnt = 0;
        char lbl_start[32];
        sprintf(lbl_start, "L_start_while_%d", w_cnt);

        emit("LABEL", NULL, 0, lbl_start);
        $<val>$ = w_cnt++;
    } expression RPAREN {
        char lbl_end[32];
        sprintf(lbl_end, "L_end_while_%d", $<val>3);

        emit("WHILE_COND", NULL, 0, lbl_end);
        $$ = $<val>3;
    };

    if_stmt: if_header LBRACE statements RBRACE {
        char lbl[32];
        sprintf(lbl, "L_end_%d", $1);
        emit("LABEL", NULL, 0, lbl);
    };

    if_header: IF LPAREN expression RPAREN {
        enter_text_section();
        static int l_cnt = 0;
        char lbl[32];
        sprintf(lbl, "L_end_%d", l_cnt);
        emit("IF_HEADER", NULL, 0, lbl);
        $$ = l_cnt++;
    };


expression:
    INT_VAL { $$ = $1; }
    | FLOAT_VAL { $$ = (int)$1; }
    | ID {
        checkVar($1);
        $$ = getVarValue($1);
        free_str($1);
    }
    | expression PLUS expression {
        $$ = $1 + $3;
    }
    | expression DIV expression {
        checkDivision($3);
        $$ = $1 / $3;
    }
    | expression MINUS expression {
        $$ = $1 - $3;
    }
    | expression MULTIPLY expression {
        $$ = $1 * $3;
    }
    | expression EQ expression {
        $$ = ($1 == $3);
    }
    | expression NEQ expression {
        $$ = ($1 != $3);
    }
    | expression LT expression {
        $$ = ($1 < $3);
    }
    | expression GT expression {
        $$ = ($1 > $3);
    }
    | expression LEQ expression {
        $$ = ($1 <= $3);
    }
    | expression GEQ expression {
        $$ = ($1 >= $3);
    }
    | expression AND expression {
        $$ = ($1 && $3);
    }
    | expression OR expression {
        $$ = ($1 || $3);
    }
    | NOT expression {
        $$ = (!$2);
    }
    | expression MOD expression {
        checkDivision($3);
        $$ = ($1 % $3);
    }
    | SQRT LPAREN expression RPAREN {
        checkSqrt($3);
        $$ = (int)sqrt((double)$3);
    }
    | expression POW expression{
        $$ = (int)pow((double)$1, (double)$3);
    }
    | LPAREN expression RPAREN {
        $$ = $2;
    }
    ;
%%

void yyerror(const char *s) {
    fprintf(stderr, "Error la linia %d: %s\n", yylineno, s);
}
