[org 100h]
jmp start

player_x:       db 39
player_y:       db 23
score:          dw 0
score_txt:      db 'Score: ',0
seed:           dw 0

k_left:         db 0
k_right:        db 0
k_fire:         db 0
fire_timer:     db 0

max_bullets     equ 5
bullet_x:       times 5 db 0
bullet_y:       times 5 db 0
bullet_active:  times 5 db 0

bubble_count:   db 0
bubbles:        times 30 db 0
bubble_timer:   db 20

current_task:   db 0
video_lock:     db 0
task_sp:        dw 0, 0

old_int08:      dd 0
old_int09:      dd 0

    align 16
stack_task0:    times 512 db 0
stack_top0:

    align 16
stack_task1:    times 512 db 0
stack_top1:

start:
    mov ax, 0003h
    int 10h
    
    mov ah, 01h
    mov ch, 32
    int 10h

    mov word [score], 0
    call init_bubbles
    
    mov cx, max_bullets
    mov si, 0
clear_b_loop:
    mov byte [bullet_active + si], 0
    inc si
    loop clear_b_loop

    call draw_score_ui
    call draw_player
    call draw_bubbles

    cli
    mov bx, stack_top1
    
    mov word [bx-2], 0200h
    mov ax, cs
    mov [bx-4], ax
    mov word [bx-6], bullet_task_loop
    
    mov [bx-8], ax
    mov [bx-10], ax
    mov [bx-12], ax
    mov [bx-14], ax
    mov [bx-16], ax
    mov [bx-18], ax
    mov [bx-20], ax
    mov [bx-22], ax
    mov [bx-24], cs
    mov [bx-26], cs
    
    mov word [task_sp + 2], bx
    sub word [task_sp + 2], 26
    
    mov word [task_sp], sp
    sti

    call setup_system

game_loop:
    in al, 60h
    cmp al, 1
    je shorty

    cmp byte [k_left], 1
    jne check_right_move
    
    cmp byte [player_x], 1
    jle check_right_move
    
    call lock_video
    call erase_player
    dec byte [player_x]
    call draw_player
    call unlock_video

check_right_move:
    cmp byte [k_right], 1
    jne check_fire_action
    
    cmp byte [player_x], 78
    jge check_fire_action
    
    call lock_video
    call erase_player
    inc byte [player_x]
    call draw_player
    call unlock_video

check_fire_action:
    cmp byte [fire_timer], 0
    je try_fire
    dec byte [fire_timer]
    jmp loop_delay
    shorty:
    jmp exit_game
try_fire:
    cmp byte [k_fire], 1
    jne loop_delay
    
    call fire_logic
    mov byte [fire_timer], 8

loop_delay:
    mov cx, 20000
p_delay:
    nop
    loop p_delay
    
    jmp game_loop

bullet_task_loop:
    call lock_video
    call update_bullets_all
    call move_bubbles_down
    call unlock_video

    mov cx, 15000
b_delay:
    nop
    loop b_delay

    jmp bullet_task_loop

scheduler_isr:
    pusha
    push ds
    push es
    
    mov bp, sp
    mov bl, [cs:current_task]
    mov bh, 0
    shl bx, 1
    mov [cs:task_sp + bx], bp
    
    mov al, [cs:current_task]
    xor al, 1
    mov [cs:current_task], al
    
    mov bl, al
    mov bh, 0
    shl bx, 1
    mov sp, [cs:task_sp + bx]
    
    mov al, 20h
    out 20h, al
    
    pop es
    pop ds
    popa
    iret

keyboard_isr:
    push ax
    in al, 60h
    
    cmp al, 4Bh
    jne key1
    mov byte [cs:k_left], 1
    jmp done
key1:
    cmp al, 0CBh
    jne key2
    mov byte [cs:k_left], 0
    jmp done
    
key2:
    cmp al, 4Dh
    jne key3
    mov byte [cs:k_right], 1
    jmp done
key3:
    cmp al, 0CDh
    jne key4
    mov byte [cs:k_right], 0
    jmp done
    
key4:
    cmp al, 48h
    jne key5
    mov byte [cs:k_fire], 1
    jmp done
key5:
    cmp al, 0C8h
    jne done
    mov byte [cs:k_fire], 0
    
done:
    pop ax
    jmp far [cs:old_int09]

setup_system:
    push es
    
    mov ax, 3508h
    int 21h
    mov [old_int08], bx
    mov [old_int08+2], es
    
    mov ax, 2508h
    mov dx, scheduler_isr
    push cs
    pop ds
    int 21h
    
    mov ax, 3509h
    int 21h
    mov [old_int09], bx
    mov [old_int09+2], es
    
    mov ax, 2509h
    mov dx, keyboard_isr
    push cs
    pop ds
    int 21h
    
    pop es
    ret

exit_game:
    push ds
    mov dx, [old_int08]
    mov ds, [old_int08+2]
    mov ax, 2508h
    int 21h
    mov dx, [old_int09]
    mov ds, [old_int09+2]
    mov ax, 2509h
    int 21h
    pop ds

    mov ax, 0003h
    int 10h
    mov ax, 4C00h
    int 21h

lock_video:
    push ax
l_try:
    cli
    cmp byte [video_lock], 0
    je l_get
    sti
    jmp l_try
l_get:
    mov byte [video_lock], 1
    sti
    pop ax
    ret

unlock_video:
    mov byte [video_lock], 0
    ret

fire_logic:
    mov cx, max_bullets
    mov si, 0
fl_loop:
    cmp byte [bullet_active + si], 0
    je fl_found
    inc si
    loop fl_loop
    ret
fl_found:
    mov byte [bullet_active + si], 1
    mov al, [player_x]
    mov [bullet_x + si], al
    mov al, [player_y]
    dec al
    mov [bullet_y + si], al
    ret

update_bullets_all:
    mov cx, max_bullets
    mov si, 0
ub_loop:
    push cx
    cmp byte [bullet_active + si], 0
    je ub_next
    
    mov dh, [bullet_y + si]
    mov dl, [bullet_x + si]
    mov bh, 0
    mov ah, 02h
    int 10h
    mov ah, 09h
    mov al, ' '
    mov bl, 07h
    mov cx, 1
    int 10h
    
    dec byte [bullet_y + si]
    
    cmp byte [bullet_y + si], 0
    jle ub_kill
    
    call check_collision_b
    cmp al, 1
    je ub_kill
    
    mov dh, [bullet_y + si]
    mov dl, [bullet_x + si]
    mov bh, 0
    mov ah, 02h
    int 10h
    mov ah, 09h
    mov al, '^'
    mov bl, 0Ch
    mov cx, 1
    int 10h
    jmp ub_next

ub_kill:
    mov byte [bullet_active + si], 0
ub_next:
    pop cx
    inc si
    loop ub_loop
    ret

check_collision_b:
    push cx
    push bx
    mov cx, 10
    mov bx, bubbles
cc_loop:
    push cx
    cmp byte [bx], 0
    je cc_skip
    
    mov al, [bullet_y + si]
    cmp al, [bx+2]
    jne cc_skip
    
    mov al, [bullet_x + si]
    cmp al, [bx+1]
    jne cc_skip
    
    mov byte [bx], 0
    dec byte [bubble_count]
    
    mov dh, [bx+2]
    mov dl, [bx+1]
    push bx
    mov bh, 0
    mov ah, 02h
    int 10h
    mov ah, 09h
    mov al, ' '
    mov bl, 07h
    mov cx, 1
    int 10h
    pop bx
    
    inc word [score]
    call draw_score_ui
    
    pop cx
    pop bx
    pop cx
    mov al, 1
    ret

cc_skip:
    add bx, 3
    pop cx
    loop cc_loop
    pop bx
    pop cx
    mov al, 0
    ret

draw_score_ui:
    push ax
    push bx
    push cx
    push dx
    push si
    mov ah, 02h
    mov dx, 0
    mov bh, 0
    int 10h
    mov si, score_txt
ds_txt:
    lodsb
    cmp al, 0
    je ds_num
    mov ah, 0Eh
    int 10h
    jmp ds_txt
ds_num:
    mov ax, [score]
    mov cx, 0
    mov bx, 10
ds_div:
    mov dx, 0
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne ds_div
ds_print:
    pop dx
    add dl, '0'
    mov al, dl
    mov ah, 0Eh
    int 10h
    loop ds_print
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

init_bubbles:
    mov ah, 00h
    int 1Ah
    mov [seed], dx
    
    mov byte [bubble_count], 10
    mov cx, 10
    mov si, bubbles
    
    mov bl, 5

ib_loop:
    mov byte [si], 1
    
    mov [si+1], bl
    add bl, 7
    
    push bx
    call get_random
    mov bx, 3
    xor dx, dx
    div bx
    add dl, 1
    mov [si+2], dl
    pop bx
    
    add si, 3
    loop ib_loop
    ret

get_random:
    push dx
    push bx
    mov ax, [seed]
    mov dx, 25173
    mul dx
    add ax, 13849
    mov [seed], ax
    pop bx
    pop dx
    ret

draw_bubbles:
    push cx
    mov cx, 10
    mov si, bubbles
bub_loop:
    push cx
    cmp byte [si], 0
    je bub_skip
    mov dh, [si+2]
    mov dl, [si+1]
    mov bh, 0
    mov ah, 02h
    int 10h
    mov ah, 09h
    mov al, 'O'
    mov bl, 0Eh
    mov cx, 1
    int 10h
bub_skip:
    add si, 3
    pop cx
    loop bub_loop
    pop cx
    ret

draw_player:
    mov dh, [player_y]
    mov dl, [player_x]
    mov bh, 0
    mov ah, 02h
    int 10h
    mov ah, 09h
    mov al, 219
    mov bl, 0Bh
    mov cx, 1
    int 10h
    ret

erase_player:
    mov dh, [player_y]
    mov dl, [player_x]
    mov bh, 0
    mov ah, 02h
    int 10h
    mov ah, 09h
    mov al, ' '
    mov bl, 07h
    mov cx, 1
    int 10h
    ret

move_bubbles_down:
    dec byte [bubble_timer]
    jnz ret_move_bubbles
    mov byte [bubble_timer], 20

    push cx
    push si
    
    mov cx, 10
    mov si, bubbles

move_bub_loop:
    push cx
    
    cmp byte [si], 0
    je next_bub_move

    mov dh, [si+2]
    mov dl, [si+1]
    mov bh, 0
    mov ah, 02h
    int 10h
    
    mov ah, 09h
    mov al, ' '
    mov bl, 07h
    mov cx, 1
    int 10h

    inc byte [si+2]

    cmp byte [si+2], 24
    je game_over_trigger

    mov dh, [si+2]
    mov dl, [si+1]
    mov bh, 0
    mov ah, 02h
    int 10h
    
    mov ah, 09h
    mov al, 'O'
    mov bl, 0Eh
    mov cx, 1
    int 10h

next_bub_move:
    add si, 3
    pop cx
    loop move_bub_loop
    
    pop si
    pop cx

ret_move_bubbles:
    ret

game_over_trigger:
    mov byte [video_lock], 0
    jmp exit_game