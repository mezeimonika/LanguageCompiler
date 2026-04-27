#include <stdio.h>
#include <stdlib.h>
#include "parser.tab.h"

extern int yyparse();
extern FILE* yyin;
FILE* asm_out;
FILE* ir_file;
int main(int argc, char const *argv[]) {
    if (argc != 2) {
        printf("Utilizare: %s test.lang\n", argv[0]);
        return 1;
    }

    FILE* inputFile = fopen(argv[1], "r");
    if (!inputFile) {
        perror("Eroare deschidere fisier intrare");
        return 1;
    }

    asm_out = fopen("output.s", "w");
    if (!asm_out) {
        perror("Eroare creare output.s");
        return 1;
    }

    ir_file = fopen("proiect.ir", "w");
    if (!ir_file) {
        perror("Eroare creare proiect.ir");
    }

    yyin = inputFile;
    int result = yyparse();
    if (result == 0) printf("Compilare reusita!\n");
    if (ir_file)
        fclose(ir_file);
    if (asm_out)
        fclose(asm_out);
    if (inputFile)
        fclose(inputFile);
    return result;
}