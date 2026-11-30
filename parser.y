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
    char *text;
    Ast *node;
}

%token <number> NUMBER
%token <name> IDENT
%token <text> STRING
%token NEWLINE
%token PRINT

%type <node> stmt print_args print_arg expr

%destructor { ast_free($$); } <node>
%destructor { free($$); } <name> <text>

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
    | stmt NEWLINE      { ast_exec($1); ast_free($1); }
    ;

stmt
    : IDENT '=' expr    { $$ = ast_assign(symtab_lookup($1), $3, @2.first_line); free($1); }
    | PRINT print_args  { $$ = ast_print($2, @1.first_line); }
    | expr              { $$ = ast_expr_stmt($1, @1.first_line); }
    ;

print_args
    : print_arg
    | print_args ',' print_arg  { $$ = ast_append($1, $3); }
    ;

print_arg
    : STRING            { $$ = ast_string($1, @1.first_line); }
    | expr
    ;

expr
    : NUMBER            { $$ = ast_number($1, @1.first_line); }
    | expr '+' expr     { $$ = ast_binary('+', $1, $3, @2.first_line); }
    | expr '-' expr     { $$ = ast_binary('-', $1, $3, @2.first_line); }
    | expr '*' expr     { $$ = ast_binary('*', $1, $3, @2.first_line); }
    | expr '/' expr     { $$ = ast_binary('/', $1, $3, @2.first_line); }
    | expr '%' expr     { $$ = ast_binary('%', $1, $3, @2.first_line); }
    | '-' expr %prec UMINUS { $$ = ast_negate($2, @1.first_line); }
    | IDENT             { $$ = ast_variable(symtab_lookup($1), @1.first_line); free($1); }
    | '(' expr ')'      { $$ = $2; }
    ;

%%

void yyerror(const char *message)
{
    fprintf(stderr, "Erro na linha %d: %s\n", yylloc.first_line, message);
}
