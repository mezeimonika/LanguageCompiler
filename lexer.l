%{
#include "parser.tab.h"
#include <string.h>
%}

%%
"int"       { return INT; }
"float"     { return FLOAT; }
"bool"      { return BOOL; }
"if"        { return IF; }
"while"     { return WHILE; }
"print"     { return PRINT; }
"sqrt"      { return SQRT; }
"pow"       { return POW; }
"true"      { yylval.val = 1; return INT_VAL; }
"false"     { yylval.val = 0; return INT_VAL; }

[0-9]+\.[0-9]+ { yylval.fval = atof(yytext); return FLOAT_VAL; }
[0-9]+      { yylval.val = atoi(yytext); return INT_VAL; }

[a-zA-Z_][a-zA-Z0-9_]* {
    yylval.str = strdup(yytext);
    return ID;
}

"=="        { return EQ; }
"!="        { return NEQ; }
"<="        { return LEQ; }
">="        { return GEQ; }
"<"         { return LT; }
">"         { return GT; }
"&&"        { return AND; }
"||"        { return OR; }
"!"         { return NOT; }
"%"         { return MOD; }

"="         { return ASSIGN; }
"-"         { return MINUS; }
"*"         { return MULTIPLY; }
"+"         { return PLUS; }
"/"         { return DIV; }
";"         { return SEMI; }
"("         { return LPAREN; }
")"         { return RPAREN; }
"{"         { return LBRACE; }
"}"         { return RBRACE; }
"//".*      {  }
[ \t\r]+    { }
\n          { yylineno++; }

.           { printf("Eroare Lexicala: Caracter necunoscut [%s] la linia %d\n", yytext, yylineno); }
%%
int yywrap() { return 1; }