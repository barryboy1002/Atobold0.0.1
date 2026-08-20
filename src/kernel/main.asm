org 0x7C00
bits 16

%define ENDL 0x0D, 0x0A

start:
  jmp main

;
;Prints a string to the screen.
;Params 
; - ds:si points to the string
;
puts:
  push si 
  push ax

.loop:
  lodsb ;loads next character in al
  or al, al
  jz .done

  mov ah,0x0e
  int 0x10
  jmp .loop

.done:
  pop ax
  pop si 
  ret

;
;Take user input and echo it onto the screen
;
;Params
; -ds:sipoint to the string

echo:
  mov si , buffer

.read:
  mov ah, 0x00
  int 0x16

  cmp al, 0x0D
  je .done

  mov [si], al
  inc si

  jmp .read

.done:
  mov  byte [si],0
  mov si , buffer
  call puts
  ret


buffer times 64 db 0

main:
  ;setup data segment
  mov ax, 0 
  mov ds, ax
  mov es, ax

  ;setup our stack segment
  mov ss, ax
  mov sp ,0x7C00 ;stack grows downwards so it will from where we are loaded in memory that is the start of our os
  
  ;print message
  mov si ,msg_hello
  call puts
  call echo

  hlt

.halt:
  jmp .halt


msg_hello: db "Hello world!",ENDL, 0
  
times 510 -($-$$) db 0 
dw 0AA55h
