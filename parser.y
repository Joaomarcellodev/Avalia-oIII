%{
#include <stdio.h>

int yylex(void);
void yyerror(const char *message);
%}

%union {
    double number;
}

%token <number> NUMBER
%token NEWLINE

%type <number> expr

%left '+' '-'
%left '*' '/'

%%

program
    : /* empty */
    | program line
    ;

line
    : NEWLINE
    | expr NEWLINE      { printf("= %g\n", $1); }
    ;

expr
    : NUMBER            { $$ = $1; }
    | expr '+' expr     { $$ = $1 + $3; }
    | expr '-' expr     { $$ = $1 - $3; }
    | expr '*' expr     { $$ = $1 * $3; }
    | expr '/' expr     { $$ = $1 / $3; }
    | '(' expr ')'      { $$ = $2; }
    ;

%%

void yyerror(const char *message)
{
    fprintf(stderr, "Erro: %s\n", message);
}
