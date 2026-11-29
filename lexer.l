%option noyywrap nounput noinput

%{
#include <stdlib.h>

#include "parser.tab.h"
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

\n      { return NEWLINE; }
[ \t\r]+ { /* ignore whitespace */ }

.       { return yytext[0]; }

%%
