%option noyywrap nounput noinput

%{
#include <stdlib.h>
#include <string.h>

#include "parser.tab.h"

/* Current line of the source program. */
static int line_number = 1;

/* Set once the end of the input was reached. */
static int at_end;

/* Every token is tagged with the line where it starts. */
#define YY_USER_ACTION \
    yylloc.first_line = yylloc.last_line = line_number;
%}

DIGIT   [0-9]
LETTER  [A-Za-z_]

%%

{DIGIT}+("."{DIGIT}+)?  { yylval.number = atof(yytext); return NUMBER; }

{LETTER}({LETTER}|{DIGIT})*  { yylval.name = strdup(yytext); return IDENT; }

"+"     { return '+'; }
"-"     { return '-'; }
"*"     { return '*'; }
"/"     { return '/'; }
"%"     { return '%'; }
"="     { return '='; }
"("     { return '('; }
")"     { return ')'; }

\n      { line_number++; return NEWLINE; }
[ \t\r]+ { /* ignore whitespace */ }

.       { return yytext[0]; }

<<EOF>> {
            /* A last line without a line break still ends a statement. */
            if (at_end)
                yyterminate();
            at_end = 1;
            return NEWLINE;
        }

%%
