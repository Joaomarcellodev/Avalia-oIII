#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "symtab.h"

#define TABLE_SIZE 211

static Symbol *table[TABLE_SIZE];

static unsigned int hash(const char *name)
{
    unsigned int value = 0;

    while (*name != '\0')
        value = value * 31 + (unsigned char) *name++;
    return value % TABLE_SIZE;
}

Symbol *symtab_lookup(const char *name)
{
    unsigned int index = hash(name);
    Symbol *symbol;

    for (symbol = table[index]; symbol != NULL; symbol = symbol->next)
        if (strcmp(symbol->name, name) == 0)
            return symbol;

    symbol = calloc(1, sizeof *symbol);
    if (symbol == NULL || (symbol->name = strdup(name)) == NULL) {
        perror("symtab");
        exit(EXIT_FAILURE);
    }
    symbol->next = table[index];
    table[index] = symbol;
    return symbol;
}

void symtab_free(void)
{
    for (int i = 0; i < TABLE_SIZE; i++) {
        Symbol *symbol = table[i];

        while (symbol != NULL) {
            Symbol *next = symbol->next;

            free(symbol->name);
            free(symbol);
            symbol = next;
        }
        table[i] = NULL;
    }
}
