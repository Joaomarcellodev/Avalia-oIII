%{
#include <stdio.h>
#include <stdlib.h>

#include "ast.h"

int yylex(void);
void yyerror(const char *message);

static int syntax_errors;
%}

%code requires {
#include "ast.h"
}

%code provides {
/* Number of syntax errors reported while parsing. */
int syntax_error_count(void);
}

%locations

%union {
    double number;
    char *name;
    char *text;
    Builtin function;
    Ast *node;
}

%token <number> NUMBER
%token <name> IDENT
%token <text> STRING
%token <function> FUNCTION
%token NEWLINE
%token PRINT IF
%token EQ NE LE GE

%type <node> stmt simple_stmt if_stmt print_args print_arg expr args arg_list

%destructor { ast_free($$); } <node>
%destructor { free($$); } <name> <text>

%nonassoc '<' '>' LE GE EQ NE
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
    | error NEWLINE     { yyerrok; /* skips the rest of the line */ }
    ;

stmt
    : simple_stmt
    | if_stmt
    ;

/*
 * The body of an if holds a single assignment or print statement. It may
 * be written on the same line as the condition or on the following line.
 */
if_stmt
    : IF expr opt_newlines simple_stmt  { $$ = ast_if($2, $4, @1.first_line); }
    ;

opt_newlines
    : /* empty */
    | opt_newlines NEWLINE
    ;

simple_stmt
    : IDENT '=' expr    { $$ = ast_assign(symtab_lookup($1), $3, @2.first_line); free($1); }
    | PRINT print_args  { $$ = ast_print($2, @1.first_line); }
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
    | expr '<' expr     { $$ = ast_binary('<', $1, $3, @2.first_line); }
    | expr '>' expr     { $$ = ast_binary('>', $1, $3, @2.first_line); }
    | expr LE expr      { $$ = ast_binary(OP_LE, $1, $3, @2.first_line); }
    | expr GE expr      { $$ = ast_binary(OP_GE, $1, $3, @2.first_line); }
    | expr EQ expr      { $$ = ast_binary(OP_EQ, $1, $3, @2.first_line); }
    | expr NE expr      { $$ = ast_binary(OP_NE, $1, $3, @2.first_line); }
    | '-' expr %prec UMINUS { $$ = ast_negate($2, @1.first_line); }
    | IDENT             { $$ = ast_variable(symtab_lookup($1), @1.first_line); free($1); }
    | FUNCTION '(' args ')' { $$ = ast_call($1, $3, @1.first_line); }
    | '(' expr ')'      { $$ = $2; }
    ;

args
    : /* empty */       { $$ = NULL; }
    | arg_list
    ;

arg_list
    : expr
    | arg_list ',' expr { $$ = ast_append($1, $3); }
    ;

%%

int syntax_error_count(void)
{
    return syntax_errors;
}

void yyerror(const char *message)
{
    syntax_errors++;
    fflush(stdout);
    fprintf(stderr, "Erro na linha %d: %s\n", yylloc.first_line, message);
}
