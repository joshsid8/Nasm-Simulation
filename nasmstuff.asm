
section .bss
    inputBuffer: resb 100
    outputBuffer: resb 100
    buffer1: resb gridSize
    buffer2: resb gridSize

section .data
    sizeMsg:  db "Input size is: "
    errorMsg: db "Invalid character: "
    tooBigMsg: db "Input should be smaller than 99 characters.", 10
    enter: db 10

    width equ 10
    height equ 6
    stride equ width + 1 ; where +1 retains the newline
    gridSize equ stride * height

section .text
    global _start

_start:

    mov rax, 0
    mov rdi, 0 ; keyboard input
    mov rsi, inputBuffer
    mov rdx, 99 ; max number of chars
    syscall

    mov r8, rax ; save number of bytes read
    mov byte [inputBuffer + r8], 10 ; ensure newline at the end if not there
    mov rcx, 0 ; current counter index

_count_loop:
; ensures the counter is at the final number (10) to finish counting
    mov al, [inputBuffer + rcx]
    cmp al, 10
    je _end_count

; else increments the counter and loops via recursion
    inc rcx
    jmp _count_loop

_end_count:
    mov r12, rcx ; map size

    ; if the map size is larger than 100, it will give an error message
    cmp r12, 100
    jge _too_big

    mov rdx, 0
    mov rax, r12
    mov rbx, 10
    div rbx ; rax = tens, rdx = ones

    cmp rax, 0
    jne _convert_tens
    mov byte [outputBuffer], ' '
    jmp _convert_ones

_convert_tens:
    add rax, 48 ; switches numbers into ascii code to print real numbers
    mov [outputBuffer], al

_convert_ones:
    add rdx, 48
    mov [outputBuffer + 1], dl
    mov byte [outputBuffer + 2], ' '

    ; prints the input size message
    mov rax, 1
    mov rdi, 1 ; stdout
    mov rsi, sizeMsg
    mov rdx, 15
    syscall

    mov rax, 1
    mov rdi, 1
    mov rsi, outputBuffer
    mov rdx, 3
    syscall

    mov rax, 1
    mov rdi, 1
    mov rsi, enter
    mov rdx, 1
    syscall

    mov rcx, 0

_validity_loop:
; loops through each character to check whether if it is valid
    cmp rcx, r12
    je _map_valid

    mov al, [inputBuffer + rcx]

    cmp al, 'x'
    je _next_char

    cmp al, '-'
    je _next_char

    cmp al, 'o'
    je _next_char

    jmp _map_invalid

_next_char:
    inc rcx
    jmp _validity_loop

_map_invalid:
    ;prints an invalid map error
    mov [outputBuffer], al
    mov rax, 1
    mov rdi, 2
    mov rsi, errorMsg
    mov rdx, 19
    syscall

    ;following with the first invalid character
    mov rax, 1
    mov rdi, 2
    mov rsi, outputBuffer
    mov rdx, 1
    syscall

    mov rax, 1
    mov rdi, 2
    mov rsi, enter
    mov rdx, 1
    syscall

    mov rax, 60
    mov rdi, 1
    syscall

_too_big:
; prints the size error message
    mov rax, 1
    mov rdi, 2
    mov rsi, tooBigMsg
    mov rdx, 44
    syscall

    mov rax, 60
    mov rdi, 1
    syscall

_map_valid:
    cmp r12, 0
    je _exit

; prints the initial state of the valid map
    mov rax, 1
    mov rdi, 1
    mov rsi, inputBuffer
    mov rdx, r12
    syscall

    mov rax, 1
    mov rdi, 1
    mov rsi, enter
    mov rdx, 1
    syscall

    mov rcx, 0

_copy_to_sim:
; moves the map data into more suitable registers before starting
    cmp rcx, r12
    je _start_simulation

    mov al, [inputBuffer + rcx]
    mov [buffer1 + rcx], al
    inc rcx
    jmp _copy_to_sim

_start_simulation:
    mov r13, 1 ; character index
    mov r14, buffer1 ; source buffer
    mov r15, buffer2 ; destination buffer

_step_loop:
; initialises the (next/current) step with starting values
    cmp r13, r12
    jge _exit
    mov rsi, r14
    mov rdi, r15
    mov rbx, 0

_scan_loop:
; goes through each character to check if it's a rock
    cmp rbx, r12
    je _end_scan

    mov al, [rsi + rbx] ; rsi - message, rbx = index. its like using indexOf() in c# kinda but we get the actual char instead
    cmp al, 'x' ; if the target character is a rock
    je _rock

    mov [rdi + rbx], al

    ; loops n (map size) times
    inc rbx
    jmp _scan_loop

_rock:
    mov rdx, rbx
    inc rdx
    cmp rdx, r12
    je _rock_blocked
    mov ah, [rsi + rbx + 1] ; this is the next character's index

; checks the next character's value
    cmp ah, 10 ; aka '\n'
    je _rock_blocked
    cmp ah, 'x'
    je _rock_blocked
    cmp ah, 'o'
    je _hole_filled

; if it is a space, it will just move the rock forward
    mov byte [rdi + rbx], '-'
    mov byte [rdi + rbx + 1], 'x'
    add rbx, 2
    jmp _scan_loop

_rock_blocked:
; keeps the rock still while
    mov byte [rdi + rbx], 'x'
    inc rbx
    jmp _scan_loop

_hole_filled:
; dissipates and abolishes both the hold and the rock >:(
    mov byte [rdi + rbx], '-'
    mov byte [rdi + rbx + 1], '-'
    add rbx, 2
    jmp _scan_loop

_end_scan:
; prints the finalised map before looping to the next step of the simulation
    mov rax, 1
    mov rsi, r15
    mov rdi, 1
    mov rdx, r12
    syscall

    mov rax, 1
    mov rdi, 1
    mov rsi, enter
    mov rdx, 1
    syscall

; switches buffers before starting again
    xchg r14, r15
    mov rcx, 0
    mov rdi, r15

    inc r13
    jmp _step_loop

_exit:
; clean stuff up before exiting
    mov rax, 60
    mov rdi, 0
    syscall