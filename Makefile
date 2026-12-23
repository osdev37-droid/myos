myos-shell: src/shell.cpp src/launch.c src/cpu.asm
	nasm -f elf64 src/cpu.asm -o cpu.o
	gcc -O2 -c src/launch.c -o launch.o
	g++ -O2 src/shell.cpp launch.o cpu.o -o $@ -lX11 -lImlib2
