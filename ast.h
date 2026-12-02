#ifndef AST_H
#define AST_H

#include "symtab.h"

/* Kinds of nodes of the abstract syntax tree. */
typedef enum {
    NODE_NUMBER,    /* numeric literal                            */
    NODE_BINARY,    /* binary operation: left op right            */
    NODE_NEGATE,    /* unary minus applied to left                */
    NODE_NOT,       /* logical negation of left                   */
    NODE_VARIABLE,  /* reference to a variable                    */
    NODE_ASSIGN,    /* symbol = left                              */
    NODE_STRING,    /* string literal, only valid inside print    */
    NODE_PRINT,     /* print statement, left is the first argument */
    NODE_IF,        /* if left is true, executes right            */
    NODE_CALL,      /* built-in function op applied to left       */
    NODE_BLOCK      /* statements of left, linked by next         */
} NodeType;

/*
 * Operators made of more than one character. Single character operators
 * use the character itself as code.
 */
enum {
    OP_EQ = 256,    /* == */
    OP_NE,          /* != */
    OP_LE,          /* <= */
    OP_GE,          /* >= */
    OP_AND,         /* and */
    OP_OR           /* or */
};

/* Built-in mathematical functions. */
typedef enum {
    BUILTIN_SQRT,
    BUILTIN_POW
} Builtin;

typedef struct Ast {
    NodeType type;
    int line;               /* source line, used in error messages */
    int op;                 /* operator or built-in function       */
    double number;          /* value of numeric literals           */
    char *text;             /* contents of string literals         */
    Symbol *symbol;         /* variable used or assigned           */
    struct Ast *left;
    struct Ast *right;
    struct Ast *next;       /* next item of a list (arguments)     */
} Ast;

Ast *ast_number(double value, int line);
Ast *ast_binary(int op, Ast *left, Ast *right, int line);
Ast *ast_negate(Ast *operand, int line);
Ast *ast_not(Ast *operand, int line);
Ast *ast_variable(Symbol *symbol, int line);
Ast *ast_assign(Symbol *symbol, Ast *value, int line);
Ast *ast_string(char *text, int line);
Ast *ast_print(Ast *arguments, int line);
Ast *ast_if(Ast *condition, Ast *body, int line);
Ast *ast_call(Builtin function, Ast *arguments, int line);
Ast *ast_block(Ast *statements, int line);

/* Appends item to the end of the list and returns the list. */
Ast *ast_append(Ast *list, Ast *item);

/* Evaluates an expression tree and returns its value. */
double ast_eval(const Ast *node);

/* Executes a statement. */
void ast_exec(const Ast *node);

/* Number of runtime errors reported so far. */
int ast_error_count(void);

/* Releases a tree and all of its children. */
void ast_free(Ast *node);

#endif
