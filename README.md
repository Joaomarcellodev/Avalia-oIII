# MiniLang: linguagem de programação com Flex e Bison

Trabalho Prático III da disciplina de Compiladores: construção de uma pequena
linguagem de programação interpretada, utilizando o **Flex** para a análise
léxica e o **Bison** para a análise sintática.

A linguagem permite:

- criar e utilizar **variáveis**;
- escrever **expressões matemáticas** com `+ - * / %`, parênteses e menos unário;
- executar instruções de forma **condicional** com `if`;
- usar as funções matemáticas **`sqrt`** (raiz quadrada) e **`pow`** (potência);
- exibir textos, variáveis e resultados de expressões com **`print`**, que aceita
  uma quantidade indefinida de argumentos separados por vírgula.

## Requisitos

- `flex`
- `bison` (3.6 ou mais recente)
- `gcc`
- `make`

No Debian/Ubuntu: `sudo apt install flex bison gcc make`.

## Compilação

```sh
make
```

Gera o executável `minilang`. Para apagar os arquivos gerados:

```sh
make clean
```

Para gerar o pacote compactado de entrega (`trabalho-pratico-3-minilang.zip`),
com o código-fonte, os testes e os exemplos:

```sh
make dist
```

## Uso

Passando o arquivo do programa como argumento:

```sh
./minilang examples/exemplo.mini
```

Sem argumento, o programa é lido da entrada padrão (teclado ou pipe):

```sh
echo 'print "Olá", 2 + 3' | ./minilang
```

`make run` executa o programa de exemplo do enunciado. O interpretador termina
com código de saída `0` quando o programa roda sem erros e `1` quando algum
erro foi encontrado.

## Exemplo

O programa do enunciado (`examples/exemplo.mini`):

```python
a = 9
b = 3
c = 7

parcial = a + b

if parcial > c
      print aprovado

total = 3

if parcial > 5
      total = total + 1

r = sqrt(2)

print "Raiz de 2 =", r

print pow(r, 2)
```

Saída:

```
aprovado
Raiz de 2 = 1.414213562
2
```

## A linguagem

Cada instrução ocupa uma linha. Linhas em branco e espaços são ignorados, e
`#` inicia um comentário que vai até o fim da linha.

### Variáveis e atribuição

```python
nota = 7.5
total = nota * 2 + 1
```

Os nomes começam com letra ou `_` e podem conter letras, dígitos e `_`. Todos
os valores são números reais. Usar uma variável que ainda não recebeu valor em
uma expressão é um erro.

### Expressões

| Operadores                  | Significado                    | Precedência |
|-----------------------------|--------------------------------|-------------|
| `-x` `( )`                  | menos unário, parênteses       | maior       |
| `*` `/` `%`                 | multiplicação, divisão, resto  |             |
| `+` `-`                     | soma, subtração                |             |
| `<` `>` `<=` `>=` `==` `!=` | comparação (resulta em 1 ou 0) |             |
| `not`                       | negação lógica                 |             |
| `and`                       | "e" lógico                     |             |
| `or`                        | "ou" lógico                    | menor       |

Números podem ser escritos como `3`, `2.5`, `.5` ou `1e3`. Na impressão,
números inteiros aparecem sem casas decimais e os demais com até 10 dígitos
significativos.

### Funções matemáticas

```python
r = sqrt(2)        # raiz quadrada
p = pow(2, 10)     # 2 elevado a 10
h = sqrt(pow(3, 2) + pow(4, 2))
```

### print

```python
print "Texto"
print nota
print "Média:", (a + b) / 2, "Dobro:", nota * 2
print aprovado
```

Os argumentos são separados por vírgula e impressos separados por um espaço,
seguidos de uma quebra de linha. Textos ficam entre aspas e aceitam `\n`, `\t`,
`\"` e `\\`. Como no exemplo do enunciado, uma palavra sem aspas que não é uma
variável (como `aprovado`) é impressa como texto.

### if

```python
if parcial > c
    print "aprovado"

if total < 10 total = total + 1
```

A condição é verdadeira quando seu valor é diferente de zero. O corpo é uma
única instrução de **atribuição** ou **print**, escrita na mesma linha ou na
linha seguinte. Não existem `else`, `else if` ou estruturas de repetição, como
determina o enunciado.

Como funcionalidade adicional, o corpo pode ser um bloco entre chaves, com
várias atribuições e impressões (um `if` dentro do bloco não é permitido):

```python
if delta > 0 {
    x1 = (-b + sqrt(delta)) / (2 * a)
    x2 = (-b - sqrt(delta)) / (2 * a)
    print "x1 =", x1, "x2 =", x2
}
```

### Erros

Os erros são informados com o número da linha, e o programa continua a partir
da linha seguinte:

```
Erro na linha 2: erro de sintaxe, fim de linha inesperado
Erro na linha 4: variável 'x' não definida
Erro na linha 5: divisão por zero
Erro na linha 6: raiz quadrada de número negativo (-1)
```

## Implementação

| Arquivo              | Responsabilidade                                                     |
|----------------------|----------------------------------------------------------------------|
| `lexer.l`            | análise léxica (Flex): números, textos, identificadores, palavras reservadas, operadores, comentários e fim de linha |
| `parser.y`           | gramática (Bison), construção da árvore sintática e mensagens de erro de sintaxe |
| `ast.c`, `ast.h`     | árvore sintática abstrata: avaliação das expressões e execução das instruções |
| `symtab.c`, `symtab.h` | tabela de símbolos (tabela hash) com as variáveis do programa      |
| `main.c`             | linha de comando: leitura do arquivo ou da entrada padrão            |

O funcionamento segue a organização dos exemplos de calculadora do livro texto
(*flex & bison*, John Levine):

1. O **Flex** transforma o texto em tokens. Palavras reservadas (`print`, `if`,
   `and`, `or`, `not`, `sqrt`, `pow`) são reconhecidas antes dos
   identificadores, e cada token guarda a linha em que começa.
2. O **Bison** reconhece as instruções e, nas ações semânticas, monta uma
   **árvore sintática** para cada uma. A precedência dos operadores é declarada
   com `%left`, `%right` e `%nonassoc`.
3. Ao final de cada instrução (ou de um `if` completo, com seu corpo), a árvore
   é **executada** e liberada. Assim o `if` só executa o corpo depois de avaliar
   a condição.
4. Erros de execução interrompem apenas a instrução atual; erros de sintaxe são
   recuperados com o token `error`, descartando o restante da linha.

### Gramática

```
program      : (line)*
line         : NEWLINE | stmt NEWLINE | error NEWLINE
stmt         : simple_stmt | if_stmt
if_stmt      : IF expr NEWLINE* if_body
if_body      : simple_stmt | block
block        : '{' NEWLINE* (simple_stmt (NEWLINE+ simple_stmt)* NEWLINE*)? '}'
simple_stmt  : IDENT '=' expr | PRINT print_arg (',' print_arg)*
print_arg    : STRING | expr
expr         : NUMBER | IDENT | FUNCTION '(' args ')' | '(' expr ')'
             | '-' expr | NOT expr | expr op expr
args         : (expr (',' expr)*)?
```

Apenas `simple_stmt` (atribuição e `print`) pode aparecer no corpo de um `if`,
o que garante pela própria gramática a regra do enunciado.

## Testes

```sh
make test
```

Executa cada programa de `tests/*.mini` e compara a saída (incluindo as
mensagens de erro) com o arquivo correspondente em `tests/expected/`. Também
verifica a leitura pela entrada padrão e os códigos de saída. Os testes cobrem
cada funcionalidade separadamente:

| Arquivo                   | Funcionalidade                                 |
|---------------------------|------------------------------------------------|
| `expressions.mini`        | operações matemáticas, precedência e números   |
| `variables.mini`          | criação e uso de variáveis                     |
| `print.mini`              | `print` com textos, variáveis e expressões     |
| `conditionals.mini`       | `if` com atribuição e impressão                |
| `functions.mini`          | `sqrt` e `pow`                                 |
| `logical.mini`            | `and`, `or` e `not`                            |
| `blocks.mini`             | blocos entre chaves no `if`                    |
| `runtime_errors.mini`     | erros de execução                              |
| `syntax_errors.mini`      | erros léxicos e de sintaxe                     |
| `assignment_example.mini` | programa de exemplo do enunciado               |

Para regenerar as saídas esperadas depois de uma mudança intencional:
`sh tests/run_tests.sh --update`.

Outros programas de exemplo estão em `examples/`.
