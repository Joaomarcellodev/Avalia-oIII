%option noyywrap nounput noinput

%{
#include <stdlib.h>

#include "parser.tab.h"

/* Current line of the source program. */
static int line_number = 1;

/* Every token is tagged with the line where it starts. */
#define YY_USER_ACTION \
    yylloc.first_line = yylloc.last_line = line_number;
%}

DIGIT   [0-9]

%%

{DIGIT}+("."{DIGIT}+)?  { yylval.number = atof(yytext); return NUMBER; }

"+"     { return '+'; }
"-"     { return '-'; }
"*"     { return '*'; }
"/"     { return '/'; }
"%"     { return '%'; }
"("     { return '('; }
")"     { return ')'; }

\n      { line_number++; return NEWLINE; }
[ \t\r]+ { /* ignore whitespace */ }

.       { return yytext[0]; }

%%
