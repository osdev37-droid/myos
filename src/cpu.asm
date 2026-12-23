; void cpu_vendor(char out[13]);  x86-64 System V
global cpu_vendor
section .text
cpu_vendor:
    push rbx
    xor eax, eax
    cpuid
    mov [rdi], ebx
    mov [rdi+4], edx
    mov [rdi+8], ecx
    mov byte [rdi+12], 0
    pop rbx
    ret
section .note.GNU-stack noalloc noexec nowrite progbits
