#include <math.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>

#include "ast.h"

/* Name and number of arguments of each built-in function. */
static const struct {
    const char *name;
    int arity;
} builtins[] = {
    [BUILTIN_SQRT] = { "sqrt", 1 },
    [BUILTIN_POW]  = { "pow",  2 },
};

/* Set when the evaluation of the current statement fails. */
static int failed;

/* Number of runtime errors reported since the program started. */
static int error_count;

static void runtime_error(int line, const char *format, ...)
{
    va_list args;

    /* Only the first error of a statement is reported. */
    if (failed)
        return;
    failed = 1;
    error_count++;

    /* Keeps messages in order with the output when both are redirected. */
    fflush(stdout);
    fprintf(stderr, "Erro na linha %d: ", line);
    va_start(args, format);
    vfprintf(stderr, format, args);
    va_end(args);
    fputc('\n', stderr);
}

int ast_error_count(void)
{
    return error_count;
}

static Ast *ast_new(NodeType type, int line)
{
    Ast *node = calloc(1, sizeof *node);

    if (node == NULL) {
        perror("calloc");
        exit(EXIT_FAILURE);
    }
    node->type = type;
    node->line = line;
    return node;
}

Ast *ast_number(double value, int line)
{
    Ast *node = ast_new(NODE_NUMBER, line);

    node->number = value;
    return node;
}

Ast *ast_binary(int op, Ast *left, Ast *right, int line)
{
    Ast *node = ast_new(NODE_BINARY, line);

    node->op = op;
    node->left = left;
    node->right = right;
    return node;
}

Ast *ast_negate(Ast *operand, int line)
{
    Ast *node = ast_new(NODE_NEGATE, line);

    node->left = operand;
    return node;
}

Ast *ast_not(Ast *operand, int line)
{
    Ast *node = ast_new(NODE_NOT, line);

    node->left = operand;
    return node;
}

Ast *ast_variable(Symbol *symbol, int line)
{
    Ast *node = ast_new(NODE_VARIABLE, line);

    node->symbol = symbol;
    return node;
}

Ast *ast_assign(Symbol *symbol, Ast *value, int line)
{
    Ast *node = ast_new(NODE_ASSIGN, line);

    node->symbol = symbol;
    node->left = value;
    return node;
}

/* Takes ownership of text. */
Ast *ast_string(char *text, int line)
{
    Ast *node = ast_new(NODE_STRING, line);

    node->text = text;
    return node;
}

Ast *ast_print(Ast *arguments, int line)
{
    Ast *node = ast_new(NODE_PRINT, line);

    node->left = arguments;
    return node;
}

Ast *ast_if(Ast *condition, Ast *body, int line)
{
    Ast *node = ast_new(NODE_IF, line);

    node->left = condition;
    node->right = body;
    return node;
}

Ast *ast_call(Builtin function, Ast *arguments, int line)
{
    Ast *node = ast_new(NODE_CALL, line);

    node->op = function;
    node->left = arguments;
    return node;
}

Ast *ast_block(Ast *statements, int line)
{
    Ast *node = ast_new(NODE_BLOCK, line);

    node->left = statements;
    return node;
}

Ast *ast_append(Ast *list, Ast *item)
{
    Ast *last = list;

    if (list == NULL)
        return item;
    while (last->next != NULL)
        last = last->next;
    last->next = item;
    return list;
}

static double eval_binary(const Ast *node)
{
    double left = ast_eval(node->left);
    double right;

    /* The right side of and/or is evaluated only when it is needed. */
    if (node->op == OP_AND)
        return left != 0.0 && ast_eval(node->right) != 0.0;
    if (node->op == OP_OR)
        return left != 0.0 || ast_eval(node->right) != 0.0;

    right = ast_eval(node->right);

    switch (node->op) {
    case '+': return left + right;
    case '-': return left - right;
    case '*': return left * right;
    case '/':
    case '%':
        if (right == 0.0) {
            runtime_error(node->line, "divisão por zero");
            return 0.0;
        }
        return node->op == '/' ? left / right : fmod(left, right);
    /* Comparisons evaluate to 1 when true and 0 when false. */
    case '<':   return left < right;
    case '>':   return left > right;
    case OP_LE: return left <= right;
    case OP_GE: return left >= right;
    case OP_EQ: return left == right;
    case OP_NE: return left != right;
    }
    fprintf(stderr, "internal error: unknown operator %d\n", node->op);
    return 0.0;
}

static double eval_call(const Ast *node)
{
    double args[2], result;
    int count = 0;
    const Ast *argument;

    for (argument = node->left; argument != NULL; argument = argument->next)
        count++;

    if (count != builtins[node->op].arity) {
        runtime_error(node->line, "a função '%s' espera %d argumento(s), mas recebeu %d",
                      builtins[node->op].name, builtins[node->op].arity, count);
        return 0.0;
    }

    count = 0;
    for (argument = node->left; argument != NULL; argument = argument->next)
        args[count++] = ast_eval(argument);
    if (failed)
        return 0.0;

    switch ((Builtin) node->op) {
    case BUILTIN_SQRT:
        if (args[0] < 0.0) {
            runtime_error(node->line, "raiz quadrada de número negativo (%.10g)", args[0]);
            return 0.0;
        }
        return sqrt(args[0]);
    case BUILTIN_POW:
        result = pow(args[0], args[1]);
        if (!isfinite(result)) {
            runtime_error(node->line, "pow(%.10g, %.10g) não possui resultado real",
                          args[0], args[1]);
            return 0.0;
        }
        return result;
    }
    return 0.0;
}

double ast_eval(const Ast *node)
{
    switch (node->type) {
    case NODE_NUMBER:
        return node->number;
    case NODE_BINARY:
        return eval_binary(node);
    case NODE_NEGATE:
        return -ast_eval(node->left);
    case NODE_NOT:
        return ast_eval(node->left) == 0.0;
    case NODE_VARIABLE:
        if (!node->symbol->defined) {
            runtime_error(node->line, "variável '%s' não definida", node->symbol->name);
            return 0.0;
        }
        return node->symbol->value;
    case NODE_CALL:
        return eval_call(node);
    default:
        break;
    }
    fprintf(stderr, "internal error: node %d is not an expression\n", node->type);
    return 0.0;
}

/*
 * Whole numbers are shown with all of their digits; other numbers with up
 * to 10 significant digits, without trailing zeros.
 */
static void print_number(double value)
{
    /* Adding zero turns -0 into 0. */
    value += 0.0;

    if (value == floor(value) && fabs(value) < 1e15)
        printf("%.0f", value);
    else
        printf("%.10g", value);
}

/*
 * A word without quotes that is not a variable is printed as text, as in
 * "print aprovado" from the example of the assignment.
 */
static int is_bare_word(const Ast *argument)
{
    return argument->type == NODE_VARIABLE && !argument->symbol->defined;
}

/*
 * Prints the arguments separated by a space and followed by a line break.
 * Every expression is evaluated before anything is written, so a failing
 * argument does not leave a half printed line.
 */
static void exec_print(const Ast *node)
{
    const Ast *argument;
    double *values;
    int count = 0, i = 0;

    for (argument = node->left; argument != NULL; argument = argument->next)
        count++;

    values = malloc(count * sizeof *values);
    if (values == NULL) {
        perror("malloc");
        exit(EXIT_FAILURE);
    }

    for (argument = node->left; argument != NULL; argument = argument->next, i++)
        if (argument->type != NODE_STRING && !is_bare_word(argument))
            values[i] = ast_eval(argument);

    if (!failed) {
        i = 0;
        for (argument = node->left; argument != NULL; argument = argument->next, i++) {
            if (i > 0)
                putchar(' ');
            if (argument->type == NODE_STRING)
                fputs(argument->text, stdout);
            else if (is_bare_word(argument))
                fputs(argument->symbol->name, stdout);
            else
                print_number(values[i]);
        }
        putchar('\n');
    }
    free(values);
}

void ast_exec(const Ast *node)
{
    const Ast *statement;
    double value;

    failed = 0;
    switch (node->type) {
    case NODE_ASSIGN:
        value = ast_eval(node->left);
        if (!failed) {
            node->symbol->value = value;
            node->symbol->defined = 1;
        }
        break;
    case NODE_PRINT:
        exec_print(node);
        break;
    case NODE_IF:
        /* Any value other than zero is true. */
        value = ast_eval(node->left);
        if (!failed && value != 0.0)
            ast_exec(node->right);
        break;
    case NODE_BLOCK:
        /* A failing statement stops the rest of the block. */
        for (statement = node->left; statement != NULL && !failed; statement = statement->next)
            ast_exec(statement);
        break;
    default:
        fprintf(stderr, "internal error: node %d is not a statement\n", node->type);
        break;
    }
}

void ast_free(Ast *node)
{
    if (node == NULL)
        return;
    ast_free(node->left);
    ast_free(node->right);
    ast_free(node->next);
    free(node->text);
    free(node);
}
