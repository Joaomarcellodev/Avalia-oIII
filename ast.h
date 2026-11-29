#ifndef AST_H
#define AST_H

/* Kinds of nodes of the abstract syntax tree. */
typedef enum {
    NODE_NUMBER,    /* numeric literal                         */
    NODE_BINARY,    /* binary operation: left op right         */
    NODE_NEGATE     /* unary minus applied to left             */
} NodeType;

typedef struct Ast {
    NodeType type;
    int line;               /* source line, used in error messages */
    int op;                 /* operator of binary nodes            */
    double number;          /* value of numeric literals           */
    struct Ast *left;
    struct Ast *right;
} Ast;

Ast *ast_number(double value, int line);
Ast *ast_binary(int op, Ast *left, Ast *right, int line);
Ast *ast_negate(Ast *operand, int line);

/* Evaluates an expression tree and returns its value. */
double ast_eval(const Ast *node);

/* Releases a tree and all of its children. */
void ast_free(Ast *node);

#endif
