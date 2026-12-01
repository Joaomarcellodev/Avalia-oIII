#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "ast.h"
#include "parser.tab.h"
#include "symtab.h"

extern FILE *yyin;
extern int yylex_destroy(void);

static void print_usage(FILE *out, const char *program)
{
    fprintf(out,
            "Uso: %s [programa]\n"
            "Interpreta um programa escrito em MiniLang. Sem arquivo, o programa\n"
            "é lido da entrada padrão.\n",
            program);
}

int main(int argc, char *argv[])
{
    int status;

    if (argc > 2) {
        print_usage(stderr, argv[0]);
        return EXIT_FAILURE;
    }

    if (argc == 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
        print_usage(stdout, argv[0]);
        return EXIT_SUCCESS;
    }

    if (argc == 2) {
        yyin = fopen(argv[1], "r");
        if (yyin == NULL) {
            perror(argv[1]);
            return EXIT_FAILURE;
        }
    } else {
        yyin = stdin;
        if (isatty(STDIN_FILENO))
            fprintf(stderr, "Digite o programa (Ctrl+D para finalizar):\n");
    }

    status = yyparse();

    if (yyin != stdin)
        fclose(yyin);
    yylex_destroy();
    symtab_free();

    if (status != 0 || syntax_error_count() > 0 || ast_error_count() > 0)
        return EXIT_FAILURE;
    return EXIT_SUCCESS;
}
