; kernel.asm - ORG 0x8000
; Kernel con shell: help, reboot, echo("texto")

BITS 16
ORG 0x8000

%define SHELL_BUFFER 0x9000
%define MAX_LEN      128

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x9FF0
    sti

    mov si, msg_welcome
    call print_string

shell_loop:
    call shell_prompt
    call read_line
    call parse_cmd
    jmp shell_loop

; ---------------------------------------------------------
; print_string – imprime cadena terminada en 0
; ---------------------------------------------------------
print_string:
    push ax
    push si
.next:
    lodsb
    test al, al
    jz .done
    mov ah, 0x0E
    int 0x10
    jmp .next
.done:
    pop si
    pop ax
    ret

; ---------------------------------------------------------
; read_line – lee tecla por tecla hasta ENTER
; Guarda en SHELL_BUFFER y añade 0 final
; ---------------------------------------------------------
read_line:
    push ax
    push bx
    push di

    mov di, SHELL_BUFFER
    mov cx, MAX_LEN

.read:
    mov ah, 0
    int 0x16          ; leer tecla
    cmp al, 13        ; ENTER
    je .end

    cmp al, 8         ; backspace
    jne .normal
    cmp di, SHELL_BUFFER
    je .read
    dec di
    mov ah, 0x0E
    mov al, 8
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 8
    int 0x10
    jmp .read

.normal:
    stosb
    mov ah, 0x0E
    int 0x10
    loop .read
.end:
    mov al, 0
    stosb

    pop di
    pop bx
    pop ax
    ret

; ---------------------------------------------------------
; shell_prompt – imprime "> "
; ---------------------------------------------------------
shell_prompt:
    mov si, prompt
    call print_string
    ret

; ---------------------------------------------------------
; parse_cmd – compara buffer con comandos
; ---------------------------------------------------------
parse_cmd:
    push si
    push di

    mov si, SHELL_BUFFER

    ; --- help ---
    mov di, cmd_help
    call strcmp
    jc .cmd_help

    ; --- reboot ---
    mov di, cmd_reboot
    call strcmp
    jc .cmd_reboot

    ; --- echo("texto") ---
    mov di, cmd_echo
    call startswith
    jc .cmd_echo

    ; comando desconocido
    mov si, msg_unknown
    call print_string
    jmp .done

.cmd_help:
    mov si, msg_help
    call print_string
    jmp .done

.cmd_reboot:
    call reboot
    jmp .done

.cmd_echo:
    call do_echo
    jmp .done

.done:
    pop di
    pop si
    ret

; ---------------------------------------------------------
; strcmp – compara SI con DI (cadenas 0-terminated)
; devuelve CF=1 si son iguales
; ---------------------------------------------------------
strcmp:
    push ax
.nextc:
    mov al, [si]
    mov ah, [di]
    cmp al, ah
    jne .no
    test al, al
    je .yes
    inc si
    inc di
    jmp .nextc
.yes:
    stc
    pop ax
    ret
.no:
    clc
    pop ax
    ret

; ---------------------------------------------------------
; startswith – SI empieza con DI ?
; CF=1 si sí
; ---------------------------------------------------------
startswith:
    push ax
.nexts:
    mov al, [di]
    test al, al
    je .yes   ; DI terminó → coincide
    cmp [si], al
    jne .no
    inc si
    inc di
    jmp .nexts
.yes:
    stc
    pop ax
    ret
.no:
    clc
    pop ax
    ret

; ---------------------------------------------------------
; echo("texto")
; lee dentro de (" ... ")
; ---------------------------------------------------------
do_echo:
    push si
    mov si, SHELL_BUFFER
    ; saltar "echo("
    mov cx, 5
.skip:
    inc si
    loop .skip

    cmp byte [si], '"'
    jne .bad
    inc si

.printloop:
    mov al, [si]
    cmp al, '"'
    je .end
    mov ah, 0x0E
    int 0x10
    inc si
    jmp .printloop

.end:
    mov ah, 0x0E
    mov al, 13
    int 0x10
    mov al, 10
    int 0x10
    pop si
    ret

.bad:
    mov si, msg_bad_echo
    call print_string
    pop si
    ret

; ---------------------------------------------------------
; reboot – usa controladora de teclado
; ---------------------------------------------------------
reboot:
    cli
    mov al, 0xFE
    out 0x64, al
.hang:
    hlt
    jmp .hang

; ---------------------------------------------------------
; Mensajes
; ---------------------------------------------------------
msg_welcome db "Kernel con shell lista.",13,10,0
prompt      db "> ",0
msg_help    db 'Comandos: help, reboot, echo("texto")',13,10,0
msg_bad_echo db 'Uso: echo("texto")',13,10,0

msg_unknown db "Comando no reconocido.",13,10,0


cmd_help    db "help",0
cmd_reboot  db "reboot",0
cmd_echo    db "echo(",0

; ---------------------------------------------------------
; Padding exacto a 20 sectores (10240 bytes)
; ---------------------------------------------------------
times 10240 - ($ - $$) db 0
