org 0x7C00
bits 16


%define ENDL 0x0D, 0x0A


;
;FAT12 headers
;
jmp short start
nop

bdb_oem:                    db'MSWIN4.1'             ;8bytes
bdb_bytes_per_sector:       dw 512
bdb_sectors_per_cluster:    db 1 
bdb_reserved_sectors:       dw 1 
bdb_fat_count:              db 2
bdb_dir_entries_count:      dw 0E0h
bdb_total_sectors:          dw 2880                  ;2880*512 = 1440k
bdb_media_descriptor_type:  db 0F0h                  ;F0 = 3.5" Floppy disk
bdb_sectors_per_fat:        dw 9                     ;9 sectors
bdb_sector_per_track:       dw 18
bdb_head_count:             dw 2 
bdb_hidden_sectors:         dd 0
bdb_larger_sector_count:    dd 0



;extended boot record
ebr_driver_number:          db 0                      ;0x00=Floppy 0x80=hdd
                            db 0                      ;reserved 
ebr_signature:              db 29h 
ebr_volume_id:              db 12h, 34h, 56h, 78h     ;serial number, value doesn't matter
ebr_volume_label:           db 'Atobold0.0.1'         ;volume label has to be 11 bytes
ebr_system_id:              db 'FAT12   '             ;8bytes


;
;Code goes here again
;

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
