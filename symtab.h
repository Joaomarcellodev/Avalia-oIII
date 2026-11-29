#ifndef SYMTAB_H
#define SYMTAB_H

/* A variable of the program. */
typedef struct Symbol {
    char *name;
    double value;
    int defined;            /* non-zero once a value was assigned */
    struct Symbol *next;    /* next symbol in the same hash bucket */
} Symbol;

/* Returns the symbol with the given name, creating it when needed. */
Symbol *symtab_lookup(const char *name);

/* Releases every symbol of the table. */
void symtab_free(void);

#endif
