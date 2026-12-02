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
