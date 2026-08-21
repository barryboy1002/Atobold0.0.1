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
  
  ;read something from floppy disk
  ;BIOS should set dl  to drive number
  mov [ebr_driver_number], dl
  
  mov ax ,1                   ;LBA=1 second sector from disk
  mov cl, 1                   ; 1 sector to read
  mov bx, 0x7E00              ;data should be after the bootloader
  call disk_read

  ;print message
  mov si ,msg_hello

  call puts

  hlt

floppy_error:
  mov si, msg_read_failed
  call puts
  jmp wait_key_and_reboot

wait_key_and_reboot:
  mov ah,0 
  int 16h 
  jmp 0FFFFH:0
.halt:
  cli       ;disable interrupts 
  hlt


;
;Disk routines
;

;
;Convert an LBA address to CHS
;Parameters
;  -ax: hold the LBA to a CHS address
;returns
; -cx[bits 0-5]:sector number
; -cx[bits 5-16]: cylinder
; -dh: head 

lba_to_chs:
  push ax
  push dx

  xor dx, dx                        ; clearing dx
  div word[bdb_sectors_per_cluster] ; ax = LBA/bdb_sectors_per_cluster
                                    ; dx = LBA % bdb_sectors_per_cluster
  inc dx
  mov cx ,dx                        ;dx = (LBA % bdb_sectors_per_cluster + 1) = sector

  xor dx, dx
  div word[bdb_head_count]          ;ax = (LBA /bdb_sector_per_track) /heads = cylinder
                                    ;dx = (LBA / bdb_sectors_per_track ) % heads = heads
  mov dh , dl                       ;dh = head
  mov ch, al                        ;ch = cylinder (lower 8 bits)
  shl ah,6
  or cl,  ah                        ;put  upper 2 bits of  cylinder  in CL

  pop ax
  mov dl, al                        ;restore dl 
  pop ax
  ret


;Reads sectors from disk
;Parameters:
; - ax : LBA address
; - cl : number of sectors to read
; - dl : drive number
; - es:bx : memory address where to store and read data
;

disk_read:
  push ax           ;save registers we will modify
  push bx
  push cx
  push dx
  push di

  push cx             ;temporarily save cl (number of sectors)
  call lba_to_chs     ;compute CHS
  pop ax              ;AL = the number of sectors to read

  mov ah ,02h 
  mov di ,3

.retry:
  pusha               ;save all registers to the stack using pusha 
  stc                 ; set the carryflag, some bioses don't set it 
  int 13h             ;carry flag cleared = success
  jnc .done

  popa
  call disk_reset

  dec di 
  test di, di 
  jnz .retry
.fail:
  jmp floppy_error

.done:
  popa
  
  push di           ;restore  registers we have modified
  push dx
  push cx
  push bx
  push ax
  
  ret

;
;Disk reset
;Parameter:
; - dl:drive number
disk_reset:
  pusha
  mov ah,0 
  stc
  int 13h 
  jc floppy_error
  popa
  ret


msg_hello: db "Hello world!",ENDL, 0
msg_read_failed: db "Floppy disk failed to read rebooting",ENDL, 0
  
times 510 -($-$$) db 0 
dw 0AA55h
