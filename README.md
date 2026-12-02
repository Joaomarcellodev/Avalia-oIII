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

| Operadores               | Significado                         | Precedência |
|--------------------------|-------------------------------------|-------------|
| `-x` `( )`               | menos unário, parênteses            | maior       |
| `*` `/` `%`              | multiplicação, divisão, resto       |             |
| `+` `-`                  | soma, subtração                     |             |
| `<` `>` `<=` `>=` `==` `!=` | comparação (resulta em 1 ou 0)   |             |
| `not`                    | negação lógica                      |             |
| `and`                    | "e" lógico                          |             |
| `or`                     | "ou" lógico                         | menor       |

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
