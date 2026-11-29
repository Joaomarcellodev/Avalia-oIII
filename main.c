#include <stdio.h>
#include <stdlib.h>

int yyparse(void);

int main(void)
{
    return yyparse() == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
