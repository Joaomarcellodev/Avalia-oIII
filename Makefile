CC      = gcc
CFLAGS  = -Wall -Wextra -std=gnu99 -O2
LDLIBS  = -lm
LEX     = flex
YACC    = bison
TARGET  = minilang
DIST    = trabalho-pratico-3-minilang
SOURCES = Makefile README.md lexer.l parser.y main.c \
          ast.c ast.h symtab.c symtab.h

OBJS    = main.o parser.tab.o lex.yy.o ast.o symtab.o

all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) $(CFLAGS) -o $@ $(OBJS) $(LDLIBS)

parser.tab.c parser.tab.h: parser.y
	$(YACC) -d -o parser.tab.c $<

lex.yy.c: lexer.l parser.tab.h
	$(LEX) -o $@ $<

lex.yy.o: lex.yy.c parser.tab.h ast.h symtab.h
	$(CC) $(CFLAGS) -Wno-unused-function -c -o $@ $<

parser.tab.o: parser.tab.c ast.h symtab.h
main.o: main.c ast.h parser.tab.h symtab.h
ast.o: ast.c ast.h symtab.h
symtab.o: symtab.c symtab.h

# Runs the example program from the assignment.
run: $(TARGET)
	./$(TARGET) examples/exemplo.mini

test: $(TARGET)
	sh tests/run_tests.sh

# Compressed package with the source files, as required for delivery.
dist: clean
	rm -rf $(DIST) $(DIST).zip
	mkdir $(DIST)
	cp $(SOURCES) $(DIST)/
	cp -r tests examples $(DIST)/
	zip -qr $(DIST).zip $(DIST)
	rm -rf $(DIST)
	@echo "Created $(DIST).zip"

clean:
	rm -f $(TARGET) lex.yy.c parser.tab.c parser.tab.h parser.output *.o

.PHONY: all run test dist clean
