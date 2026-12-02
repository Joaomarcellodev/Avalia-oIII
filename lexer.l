%option noyywrap nounput noinput

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "parser.tab.h"

/* Current line of the source program. */
static int line_number = 1;

/* Set once the end of the input was reached. */
static int at_end;

/*
 * Copies the contents of a string literal, translating the escape
 * sequences \n, \t, \" and \\.
 */
static char *unescape(const char *text, int length)
{
    char *result = malloc(length + 1);
    int j = 0;

    if (result == NULL) {
        perror("malloc");
        exit(EXIT_FAILURE);
    }
    for (int i = 0; i < length; i++) {
        if (text[i] == '\\' && i + 1 < length) {
            switch (text[++i]) {
            case 'n': result[j++] = '\n'; break;
            case 't': result[j++] = '\t'; break;
            default:  result[j++] = text[i]; break;
            }
        } else {
            result[j++] = text[i];
        }
    }
    result[j] = '\0';
    return result;
}

/* Every token is tagged with the line where it starts. */
#define YY_USER_ACTION \
    yylloc.first_line = yylloc.last_line = line_number;
%}

DIGIT   [0-9]
LETTER  [A-Za-z_]
EXP     [eE][+-]?{DIGIT}+

%%

{DIGIT}+("."{DIGIT}*)?{EXP}? |
"."{DIGIT}+{EXP}?       { yylval.number = atof(yytext); return NUMBER; }

\"([^"\\\n]|\\.)*\"   { yylval.text = unescape(yytext + 1, yyleng - 2); return STRING; }

"print" { return PRINT; }
"if"    { return IF; }
"and"   { return AND; }
"or"    { return OR; }
"not"   { return NOT; }
"sqrt"  { yylval.function = BUILTIN_SQRT; return FUNCTION; }
"pow"   { yylval.function = BUILTIN_POW; return FUNCTION; }

\"([^"\\\n]|\\.)*\\?  {
            lexical_error(line_number, "texto sem aspas de fechamento");
            return LEXICAL_ERROR;
        }

{LETTER}({LETTER}|{DIGIT})* { yylval.name = strdup(yytext); return IDENT; }

"+"     { return '+'; }
"-"     { return '-'; }
"*"     { return '*'; }
"/"     { return '/'; }
"%"     { return '%'; }
"=="    { return EQ; }
"!="    { return NE; }
"<="    { return LE; }
">="    { return GE; }
"<"     { return '<'; }
">"     { return '>'; }
"="     { return '='; }
","     { return ','; }
"{"     { return '{'; }
"}"     { return '}'; }
"("     { return '('; }
")"     { return ')'; }

\n          { line_number++; return NEWLINE; }
[ \t\r]+    { /* ignore whitespace */ }
"#".*       { /* comments go until the end of the line */ }

.       {
            char message[64];

            snprintf(message, sizeof message, "caractere inválido '%s'", yytext);
            lexical_error(line_number, message);
            return LEXICAL_ERROR;
        }

<<EOF>> {
            /* A last line without a line break still ends a statement. */
            if (at_end)
                yyterminate();
            at_end = 1;
            return NEWLINE;
        }

%%
