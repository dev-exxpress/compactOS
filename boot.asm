; boot.asm - bootloader mínimo que carga 20 sectores en 0x8000
BITS 16
ORG 0x7C00

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti

    ; guardar unidad de arranque (DL)
    mov [BootDrive], dl

    ; preparar destino ES:BX = 0x0000:0x8000
    mov ax, 0x0000
    mov es, ax
    mov bx, 0x8000

    ; SI = sector actual (empezamos en 2)
    mov si, 2
    ; DI = contador de sectores a leer (20)
    mov di, 20

load_loop:
    ; PUSH SI y DI para preservarlos antes de la INT 13h
    push si
    push di
    
    ; Convertir LBA (SI) a CHS
    ; Para BIOS con geometría de floppy: 80 cilindros, 2 cabezas, 18 sectores/pista
    ; Fórmula: cilindro = LBA / (cabezas * sectores_pista)
    ;           cabeza  = (LBA / sectores_pista) % cabezas
    ;           sector  = (LBA % sectores_pista) + 1
    
    mov ax, si           ; LBA en AX
    xor dx, dx           ; Limpiar DX para división
    mov bx, 18           ; 18 sectores por pista (para floppy 1.44MB)
    div bx               ; AX = LBA / 18, DX = LBA % 18
    
    ; Guardar resultado del sector
    mov cl, dl           ; Resto en CL (0-17)
    inc cl               ; Sector comienza en 1 (1-18)
    
    ; Calcular cabeza y cilindro
    xor dx, dx           ; Limpiar DX
    mov bx, 2            ; 2 cabezas
    div bx               ; AX = cilindro, DX = cabeza
    
    ; Configurar registros para INT 13h
    mov ch, al           ; CH = cilindro (bits 0-7)
    mov dh, dl           ; DH = cabeza
    mov dl, [BootDrive]  ; DL = unidad
    
    ; Leer sector
    mov ah, 0x02         ; Función: leer sectores
    mov al, 1            ; Leer 1 sector
    mov bx, word [dest_ptr]  ; Usar puntero guardado
    
    int 0x13
    jc disk_error
    
    ; Restaurar SI y DI
    pop di
    pop si
    
    ; Actualizar puntero destino
    mov bx, [dest_ptr]
    add bx, 512
    mov [dest_ptr], bx
    
    ; Actualizar contadores
    inc si               ; siguiente sector LBA
    dec di               ; decrementar contador
    jnz load_loop        ; continuar si quedan sectores

    ; saltar al kernel cargado en 0x8000
    jmp 0x0000:0x8000

disk_error:
    ; mostrar mensaje simple en pantalla y detenerse
    mov si, err_msg
.errp:
    lodsb
    test al, al
    jz .hang
    mov ah, 0x0E
    mov bh, 0x00
    int 0x10
    jmp .errp
.hang:
    hlt
    jmp .hang

; datos
BootDrive db 0
dest_ptr dw 0x8000    ; Puntero para almacenar la posición actual
err_msg db 'Disk read error',13,10,0

; rellenar hasta 510 bytes y firma 0xAA55
times 510-($-$$) db 0
dw 0xAA55