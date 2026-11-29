%{
#include <stdio.h>
#include <stdlib.h>

#include "ast.h"

int yylex(void);
void yyerror(const char *message);
%}

%code requires {
#include "ast.h"
}

%locations

%union {
    double number;
    char *name;
    Ast *node;
}

%token <number> NUMBER
%token <name> IDENT
%token NEWLINE

%type <node> expr

%destructor { ast_free($$); } <node>
%destructor { free($$); } <name>

%left '+' '-'
%left '*' '/' '%'
%right UMINUS

%%

program
    : /* empty */
    | program line
    ;

line
    : NEWLINE
    | expr NEWLINE      { printf("= %g\n", ast_eval($1)); ast_free($1); }
    ;

expr
    : NUMBER            { $$ = ast_number($1, @1.first_line); }
    | expr '+' expr     { $$ = ast_binary('+', $1, $3, @2.first_line); }
    | expr '-' expr     { $$ = ast_binary('-', $1, $3, @2.first_line); }
    | expr '*' expr     { $$ = ast_binary('*', $1, $3, @2.first_line); }
    | expr '/' expr     { $$ = ast_binary('/', $1, $3, @2.first_line); }
    | expr '%' expr     { $$ = ast_binary('%', $1, $3, @2.first_line); }
    | '-' expr %prec UMINUS { $$ = ast_negate($2, @1.first_line); }
    | '(' expr ')'      { $$ = $2; }
    ;

%%

void yyerror(const char *message)
{
    fprintf(stderr, "Erro na linha %d: %s\n", yylloc.first_line, message);
}
