%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ast.h"

extern char *yytext;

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

/*
 * Reports an error found by the scanner, which then returns LEXICAL_ERROR
 * so that the parser skips the rest of the line.
 */
void lexical_error(int line, const char *message);
}

%locations
%define parse.error custom
%define parse.lac full

%union {
    double number;
    char *name;
    char *text;
    Builtin function;
    Ast *node;
}

%token <number> NUMBER     "número"
%token <name> IDENT        "identificador"
%token <text> STRING       "texto"
%token <function> FUNCTION "função"
%token NEWLINE             "fim de linha"
%token PRINT               "'print'"
%token IF                  "'if'"
%token EQ                  "'=='"
%token NE                  "'!='"
%token LE                  "'<='"
%token GE                  "'>='"
%token AND                 "'and'"
%token OR                  "'or'"
%token NOT                 "'not'"
%token LEXICAL_ERROR       "erro léxico"

%type <node> stmt simple_stmt if_stmt if_body block stmt_seq print_args print_arg expr args arg_list

%destructor { ast_free($$); } <node>
%destructor { free($$); } <name> <text>

%left OR
%left AND
%right NOT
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
    | stmt NEWLINE   { ast_exec($1); ast_free($1); }
    | error NEWLINE  { yyerrok; /* skips the rest of the line */ }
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
    : IF expr opt_newlines if_body  { $$ = ast_if($2, $4, @1.first_line); }
    ;

if_body
    : simple_stmt
    | block
    ;

/*
 * A block groups several assignments and prints between braces, one per
 * line. Nested ifs are not accepted, as required by the assignment.
 */
block
    : '{' opt_newlines '}'                    { $$ = ast_block(NULL, @1.first_line); }
    | '{' opt_newlines stmt_seq newlines '}'  { $$ = ast_block($3, @1.first_line); }
    | '{' opt_newlines stmt_seq '}'           { $$ = ast_block($3, @1.first_line); }
    ;

stmt_seq
    : simple_stmt
    | stmt_seq newlines simple_stmt  { $$ = ast_append($1, $3); }
    ;

opt_newlines
    : /* empty */
    | opt_newlines NEWLINE
    ;

newlines
    : NEWLINE
    | newlines NEWLINE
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
    : STRING  { $$ = ast_string($1, @1.first_line); }
    | expr
    ;

expr
    : NUMBER                 { $$ = ast_number($1, @1.first_line); }
    | expr '+' expr          { $$ = ast_binary('+', $1, $3, @2.first_line); }
    | expr '-' expr          { $$ = ast_binary('-', $1, $3, @2.first_line); }
    | expr '*' expr          { $$ = ast_binary('*', $1, $3, @2.first_line); }
    | expr '/' expr          { $$ = ast_binary('/', $1, $3, @2.first_line); }
    | expr '%' expr          { $$ = ast_binary('%', $1, $3, @2.first_line); }
    | expr '<' expr          { $$ = ast_binary('<', $1, $3, @2.first_line); }
    | expr '>' expr          { $$ = ast_binary('>', $1, $3, @2.first_line); }
    | expr LE expr           { $$ = ast_binary(OP_LE, $1, $3, @2.first_line); }
    | expr GE expr           { $$ = ast_binary(OP_GE, $1, $3, @2.first_line); }
    | expr EQ expr           { $$ = ast_binary(OP_EQ, $1, $3, @2.first_line); }
    | expr NE expr           { $$ = ast_binary(OP_NE, $1, $3, @2.first_line); }
    | expr AND expr          { $$ = ast_binary(OP_AND, $1, $3, @2.first_line); }
    | expr OR expr           { $$ = ast_binary(OP_OR, $1, $3, @2.first_line); }
    | NOT expr               { $$ = ast_not($2, @1.first_line); }
    | '-' expr %prec UMINUS  { $$ = ast_negate($2, @1.first_line); }
    | IDENT                  { $$ = ast_variable(symtab_lookup($1), @1.first_line); free($1); }
    | FUNCTION '(' args ')'  { $$ = ast_call($1, $3, @1.first_line); }
    | '(' expr ')'           { $$ = $2; }
    ;

args
    : /* empty */  { $$ = NULL; }
    | arg_list
    ;

arg_list
    : expr
    | arg_list ',' expr  { $$ = ast_append($1, $3); }
    ;

%%

int syntax_error_count(void)
{
    return syntax_errors;
}

/* Name of a token as shown in error messages, without quotes. */
static void print_symbol(FILE *out, yysymbol_kind_t symbol)
{
    const char *name = yysymbol_name(symbol);
    size_t length = strlen(name);

    if (symbol == YYSYMBOL_YYEOF)
        fputs("fim do programa", out);
    else if (symbol == YYSYMBOL_YYUNDEF)
        fputs("caractere inválido", out);
    else if (length >= 2 && name[0] == '"')
        fprintf(out, "%.*s", (int) (length - 2), name + 1);
    else
        fputs(name, out);
}

/*
 * Reports a syntax error in portuguese, naming the unexpected token and up
 * to four tokens that would have been accepted in its place.
 */
static int yyreport_syntax_error(const yypcontext_t *context)
{
    enum { MAX_EXPECTED = 4 };
    yysymbol_kind_t expected[MAX_EXPECTED];
    yysymbol_kind_t unexpected = yypcontext_token(context);
    int count = yypcontext_expected_tokens(context, expected, MAX_EXPECTED);

    /* The scanner has already explained what is wrong with the line. */
    if (unexpected == YYSYMBOL_LEXICAL_ERROR)
        return 0;

    syntax_errors++;
    fflush(stdout);
    fprintf(stderr, "Erro na linha %d: erro de sintaxe", yypcontext_location(context)->first_line);

    if (unexpected != YYSYMBOL_YYEMPTY) {
        fputs(", ", stderr);
        print_symbol(stderr, unexpected);
        if (unexpected == YYSYMBOL_IDENT || unexpected == YYSYMBOL_NUMBER
            || unexpected == YYSYMBOL_YYUNDEF)
            fprintf(stderr, " '%s'", yytext);
        fputs(" inesperado", stderr);
    }

    /* count is zero when there are too many possibilities to list. */
    for (int i = 0; i < count; i++) {
        fputs(i == 0 ? "; esperado: " : " ou ", stderr);
        print_symbol(stderr, expected[i]);
    }
    fputc('\n', stderr);
    return 0;
}

void lexical_error(int line, const char *message)
{
    syntax_errors++;
    fflush(stdout);
    fprintf(stderr, "Erro na linha %d: %s\n", line, message);
}

void yyerror(const char *message)
{
    syntax_errors++;
    fflush(stdout);
    fprintf(stderr, "Erro na linha %d: %s\n", yylloc.first_line, message);
}
