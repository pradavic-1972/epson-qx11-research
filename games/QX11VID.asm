; ============================================================================
; QX-11 Color/Monochrome V2 - SCI0 video driver for Epson QX-11
; Derived from the PC1.DRV source supplied by the user.
;
; Target:
;   Epson QX-11 / QC-11, 8088 compatible CPU
;   QX native 640x200 planar color mode (verified 0100h row pitch)
;
; Confirmed QX mode-2 plane mapping:
;   8000h = Blue
;   8008h = Red
;   9000h = Green
;
; SCI framebuffer:
;   320x200, packed 4-bit pixels, two pixels per byte, 160 bytes/row
;
; Conversion:
;   Four SCI pixels (two source bytes) become one QX byte in 0each plane.
;   0Each SCI pixel is doubled horizontally:
;       pixel 0 -> bits 7,6 (0C0h)
;       pixel 1 -> bits 5,4 (30h)
;       pixel 2 -> bits 3,2 (0Ch)
;       pixel 3 -> bits 1,0 (03h)
;
; SCI color bits:
;   bit 0 = Blue
;   bit 1 = Green
;   bit 2 = Red
;   bit 3 = Intensity
;
; Intensity approximation:
;   Color mode mixes up to four QX dots (2 wide x 2 lines) per SCI color; see
;   the "COLOR MIX" list below.
;
; BUILD:
;   nasm -f bin -o QX11V2.DRV QX11VID.asm
;
; NOTE:
;   Color and mono rows are written straight to VRAM, always one byte at a
;   time: word writes to VRAM cause visible snow on the real QX-11.
;   When the next four pixels equal the last four, the previous result is
;   reused. Long repeats are filled with REP STOSB. If such a run has one
;   color on black, the combined window (9008h) fills all three planes at once.
;   The cursor is drawn by byte from the saved background.
;
;   Optional build switch:  -dGENTLE_FILL
;   replaces REP STOSB with a slower loop, in case fast fills cause snow. Tested on a
;   real QX-11 without it: no snow seen.
; ============================================================================

[bits 16]
[cpu 8086]
[org 0]

SRC_BPR         equ 0A0h        ; 160 bytes per SCI source row
QX_BPR          equ 0100h       ; verified working-driver row pitch
QX_VISIBLE_BPR  equ 0050h       ; 80 visible bytes per row
QX_ROWS         equ 200

VIDEO_MONO      equ 0
VIDEO_COLOR     equ 1
BDA_VIDEO_MODE  equ 0049h
MONO_BPR        equ 0200h       ; next SCI source row / next pair of physical rows
MONO_SECOND_ROW equ 0100h       ; second physical line for same SCI source row
MONO_ROWS       equ 400

QX_BLUE_SEG     equ 08000h
QX_RED_SEG      equ 08008h
QX_GREEN_SEG    equ 09000h
QX_COMBINED_OFS equ 0080h        ; from 9000h: window 9008h, writes all planes
GAVDP_COMBINED  equ 0D269h       ; bits 0-2 color of 1 bits, 4-6 of 0 bits
COMBINED_NORMAL equ 07h          ; BIOS value: white on black
RUN_LOOKAHEAD   equ 3            ; words ahead to test before trying a fill
MONO_BOTTOM_SEG equ 09000h       ; working 640x400 driver second 200-row bank

; QX-11 GAVDP display-origin registers (memory mapped through segment 8000h)
GAVDP_HORIGIN   equ 0C462h
GAVDP_VORIGIN   equ 0C663h
SHAKE_AMOUNT    equ 02h
SHAKE_REPEAT_X8 equ 1       ; expand SCI shake count to 8x more phases

; ============================================================================
; SCI DRIVER HEADER
; ============================================================================

entry:
        db      0E9h
        dw      dispatch - entry - 3

signature:
        db      00h,21h,43h,65h,87h,00h

driver_name:
        db      4,"qx11"

description:
        db      25,"QX-11 Color/Monochrome V2"

call_tab:
        dw      get_color_depth         ; BP =  0
        dw      init_video_mode         ; BP =  2
        dw      restore_mode            ; BP =  4
        dw      update_rect             ; BP =  6
        dw      show_cursor             ; BP =  8
        dw      hide_cursor             ; BP = 10
        dw      move_cursor             ; BP = 12
        dw      load_cursor             ; BP = 14
        dw      shake_screen            ; BP = 16
        dw      scroll_rect             ; BP = 18

video_type     db      VIDEO_COLOR
cursor_counter  dw      0
cursor_x        dw      0
cursor_y        dw      0

; update_rect working variables. Driver calls are not expected to be reentrant.
rect_top        dw      0
rect_left       dw      0
rect_bottom     dw      0
rect_right      dw      0
fb_segment      dw      0
left_qx_byte    dw      0
width_qx_bytes  dw      0
rows_left       dw      0
src_row_offset  dw      0
dst_row_offset  dw      0

combined_now    db      COMBINED_NORMAL ; value now in GAVDP_COMBINED
fill_left       dw      0               ; bytes still to do after a fill
and_mask        times 6 db 0            ; one cursor row, two dots per pixel
xor_mask        times 6 db 0

; SCI software cursor: 4-byte header + 16 AND words + 16 XOR words.
cursor_shape    times 68 db 0
; Four cursor pixels to eight QX dots.
double_dots     db 000h,003h,00Ch,00Fh,030h,033h,03Ch,03Fh
                db 0C0h,0C3h,0CCh,0CFh,0F0h,0F3h,0FCh,0FFh

; ============================================================================
; COLOR MIX - edit these 16 lines to change how each Sierra color looks
; ============================================================================
; Each SCI pixel is two QX dots wide. Even and odd screen lines have their own
; pair, so a color is a mix of four dots:
;
;           even line: left,right    odd line: left,right
;
; The digits are QX colors: 0 black  1 blue     2 green   3 cyan
;                           4 red    5 magenta  6 yellow  7 white
; The lookup tables are made from this list when the driver is assembled.

%macro MIX 5                    ; SCI color, even left, even right, odd left, odd right
%assign mix_0_%1 (%2*8)+%3
%assign mix_1_%1 (%4*8)+%5
%endmacro

        MIX  0,  0,0, 0,0       ; black
        MIX  1,  1,0, 0,1       ; blue
        MIX  2,  2,0, 0,2       ; green
        MIX  3,  3,0, 0,3       ; cyan
        MIX  4,  4,0, 0,4       ; red
        MIX  5,  5,0, 0,5       ; magenta
        MIX  6,  6,0, 0,4       ; brown
        MIX  7,  7,0, 0,7       ; light gray
        MIX  8,  7,0, 0,0       ; dark gray
        MIX  9,  1,1, 1,1       ; light blue
        MIX 10,  2,2, 2,2       ; light green
        MIX 11,  3,3, 3,3       ; light cyan
        MIX 12,  4,4, 4,4       ; light red
        MIX 13,  5,5, 5,5       ; light magenta
        MIX 14,  6,6, 6,6       ; yellow
        MIX 15,  7,7, 7,7       ; white

; One 256-byte table: %1 = line (0 even, 1 odd), %2 = plane bit number
; (0 blue, 1 green, 2 red), %3 = shift (4 = bits 7..4, 0 = bits 3..0).
%macro PLANE_TABLE 3
%assign hi_px 0
%rep 16
%assign lo_px 0
%assign hp mix_%1_%[hi_px]
%assign hb ((((hp >> (3+%2)) & 1) << 1) | ((hp >> %2) & 1)) << 2
%rep 16
%assign lp mix_%1_%[lo_px]
        db (hb | (((lp >> (3+%2)) & 1) << 1) | ((lp >> %2) & 1)) << %3
%assign lo_px lo_px+1
%endrep
%assign hi_px hi_px+1
%endrep
%endmacro

; Blue and red bytes side by side, so one word read fetches both.
; %1 = line, %2 = shift
%macro BLUE_RED_TABLE 2
%assign hi_px 0
%rep 16
%assign lo_px 0
%assign hp mix_%1_%[hi_px]
%assign hb0 ((((hp >> 3) & 1) << 1) | (hp & 1)) << 2
%assign hb2 ((((hp >> 5) & 1) << 1) | ((hp >> 2) & 1)) << 2
%rep 16
%assign lp mix_%1_%[lo_px]
        db (hb0 | (((lp >> 3) & 1) << 1) | (lp & 1)) << %2
        db (hb2 | (((lp >> 5) & 1) << 1) | ((lp >> 2) & 1)) << %2
%assign lo_px lo_px+1
%endrep
%assign hi_px hi_px+1
%endrep
%endmacro

; Each source byte holds two SCI pixels. *_hi fills destination bits 7..4 and
; *_lo bits 3..0. The 0/1 in the names is the even/odd screen line.
blue_red_hi0:   BLUE_RED_TABLE 0,4
blue_red_lo0:   BLUE_RED_TABLE 0,0
green_hi0:      PLANE_TABLE 0,1,4
green_lo0:      PLANE_TABLE 0,1,0
blue_red_hi1:   BLUE_RED_TABLE 1,4
blue_red_lo1:   BLUE_RED_TABLE 1,0
green_hi1:      PLANE_TABLE 1,1,4
green_lo1:      PLANE_TABLE 1,1,0


; 2x2 ordered-dither lookup tables for monochrome mode.
; Each packed SCI byte contributes four output bits: two physical pixels for
; each of its two SCI pixels. HI tables target bits 7..4, LO bits 3..0.
mono_top_hi:
        db 00h,20h,20h,20h,20h,20h,20h,30h,20h,20h,30h,30h,20h,30h,30h,30h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 0C0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0F0h,0E0h,0E0h,0F0h,0F0h,0E0h,0F0h,0F0h,0F0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 0C0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0F0h,0E0h,0E0h,0F0h,0F0h,0E0h,0F0h,0F0h,0F0h
        db 0C0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0F0h,0E0h,0E0h,0F0h,0F0h,0E0h,0F0h,0F0h,0F0h
        db 80h,0A0h,0A0h,0A0h,0A0h,0A0h,0A0h,0B0h,0A0h,0A0h,0B0h,0B0h,0A0h,0B0h,0B0h,0B0h
        db 0C0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0F0h,0E0h,0E0h,0F0h,0F0h,0E0h,0F0h,0F0h,0F0h
        db 0C0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0F0h,0E0h,0E0h,0F0h,0F0h,0E0h,0F0h,0F0h,0F0h
        db 0C0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0F0h,0E0h,0E0h,0F0h,0F0h,0E0h,0F0h,0F0h,0F0h
mono_bottom_hi:
        db 00h,00h,10h,10h,00h,10h,10h,10h,00h,10h,10h,10h,10h,10h,30h,30h
        db 00h,00h,10h,10h,00h,10h,10h,10h,00h,10h,10h,10h,10h,10h,30h,30h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 00h,00h,10h,10h,00h,10h,10h,10h,00h,10h,10h,10h,10h,10h,30h,30h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 00h,00h,10h,10h,00h,10h,10h,10h,00h,10h,10h,10h,10h,10h,30h,30h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 40h,40h,50h,50h,40h,50h,50h,50h,40h,50h,50h,50h,50h,50h,70h,70h
        db 0C0h,0C0h,0D0h,0D0h,0C0h,0D0h,0D0h,0D0h,0C0h,0D0h,0D0h,0D0h,0D0h,0D0h,0F0h,0F0h
        db 0C0h,0C0h,0D0h,0D0h,0C0h,0D0h,0D0h,0D0h,0C0h,0D0h,0D0h,0D0h,0D0h,0D0h,0F0h,0F0h
mono_top_lo:
        db 00h,02h,02h,02h,02h,02h,02h,03h,02h,02h,03h,03h,02h,03h,03h,03h
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 0Ch,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,0Fh,0Eh,0Eh,0Fh,0Fh,0Eh,0Fh,0Fh,0Fh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 0Ch,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,0Fh,0Eh,0Eh,0Fh,0Fh,0Eh,0Fh,0Fh,0Fh
        db 0Ch,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,0Fh,0Eh,0Eh,0Fh,0Fh,0Eh,0Fh,0Fh,0Fh
        db 08h,0Ah,0Ah,0Ah,0Ah,0Ah,0Ah,0Bh,0Ah,0Ah,0Bh,0Bh,0Ah,0Bh,0Bh,0Bh
        db 0Ch,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,0Fh,0Eh,0Eh,0Fh,0Fh,0Eh,0Fh,0Fh,0Fh
        db 0Ch,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,0Fh,0Eh,0Eh,0Fh,0Fh,0Eh,0Fh,0Fh,0Fh
        db 0Ch,0Eh,0Eh,0Eh,0Eh,0Eh,0Eh,0Fh,0Eh,0Eh,0Fh,0Fh,0Eh,0Fh,0Fh,0Fh
mono_bottom_lo:
        db 00h,00h,01h,01h,00h,01h,01h,01h,00h,01h,01h,01h,01h,01h,03h,03h
        db 00h,00h,01h,01h,00h,01h,01h,01h,00h,01h,01h,01h,01h,01h,03h,03h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 00h,00h,01h,01h,00h,01h,01h,01h,00h,01h,01h,01h,01h,01h,03h,03h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 00h,00h,01h,01h,00h,01h,01h,01h,00h,01h,01h,01h,01h,01h,03h,03h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 04h,04h,05h,05h,04h,05h,05h,05h,04h,05h,05h,05h,05h,05h,07h,07h
        db 0Ch,0Ch,0Dh,0Dh,0Ch,0Dh,0Dh,0Dh,0Ch,0Dh,0Dh,0Dh,0Dh,0Dh,0Fh,0Fh
        db 0Ch,0Ch,0Dh,0Dh,0Ch,0Dh,0Dh,0Dh,0Ch,0Dh,0Dh,0Dh,0Dh,0Dh,0Fh,0Fh

; Saved QX bytes beneath cursor. A 16-pixel SCI cursor becomes 32 QX pixels
; and can span at most five QX bytes when X is not four-pixel aligned.
cursor_saved       db 0
cursor_redraw_after_update db 0
cursor_save_width  dw 0
cursor_save_rows   dw 0
cursor_save_xbyte  dw 0
cursor_save_y      dw 0
cursor_bg_blue     times 80 db 0
cursor_bg_red      times 80 db 0
cursor_bg_green    times 80 db 0
cursor_bg_mono     times 160 db 0

; ============================================================================
; DISPATCH
; ============================================================================

dispatch:
        push    es
        push    ds
        push    cs
        pop     ds
        cld
        call    [cs:call_tab+bp]
        pop     ds
        pop     es
        retf

; ============================================================================
; VIDEO MODE FUNCTIONS
; ============================================================================

get_color_depth:
        ; Match the known-good Hercules-derived QX driver exactly.
        ; SCI expects this driver class/value, not the literal number of colors.
        mov     ax,2
        ret

; Requests BIOS mode 07h. On the QX-11 color configuration, BIOS selects the
; native 640x200 color mode used by the proven Hercules-derived driver.
; Returns AX = previous BIOS mode number, matching the SCI driver convention.
init_video_mode:
        mov     ah,0Fh
        int     10h
        push    ax

        mov     ax,0007h
        int     10h

        ; Match the known-good driver initialization exactly.
        ; INT 10h/AH=01h, CX=2000h hides the text cursor and is part of
        ; the verified mode-2 setup sequence.
        mov     ah,01h
        mov     cx,2000h
        int     10h

        call    detect_qx_video
        call    clear_screen

        pop     ax
        xor     ah,ah
        ret

detect_qx_video:
        push    ax
        push    es
        mov     ax,0040h
        mov     es,ax
        cmp     byte [es:BDA_VIDEO_MODE],07h
        je      .mono
        mov     byte [cs:video_type],VIDEO_COLOR
        jmp     .done
.mono:
        mov     byte [cs:video_type],VIDEO_MONO
.done:
        pop     es
        pop     ax
        ret

restore_mode:
        xor     ah,ah
        int     10h
        ret

; Clear only the 80 visible bytes of 0each 256-byte row in 0each plane.
; The verified working driver uses DI = Y*0100h + Xbyte.  Clearing a large
; contiguous block would overwrite neighboring row/plane areas.
clear_screen:
        cmp     byte [cs:video_type],VIDEO_MONO
        je      clear_screen_mono
        jmp     clear_screen_color

clear_screen_color:
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es

        cld
        ; One zero byte in the combined window clears all three planes.
        mov     ax,QX_BLUE_SEG
        mov     es,ax
        mov     byte [es:GAVDP_COMBINED],COMBINED_NORMAL
        mov     byte [cs:combined_now],COMBINED_NORMAL
        mov     bx,QX_GREEN_SEG+(QX_COMBINED_OFS/16)
        call    clear_plane

        pop     es
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

clear_screen_mono:
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es
        cld
        xor     bx,bx                  ; local source row within bank, 0..99
        mov     dx,QX_BLUE_SEG
.bank:
        mov     es,dx
        xor     bx,bx
.row:
        mov     ax,bx
        shl     ax,1
        mov     ah,al
        xor     al,al                  ; AX = local_y * 0200h
        mov     di,ax
        xor     ax,ax
        mov     cx,QX_VISIBLE_BPR
        rep     stosb
        ; rebuild pair base because STOSB advanced DI
        mov     ax,bx
        shl     ax,1
        mov     ah,al
        xor     al,al
        mov     di,ax
        add     di,MONO_SECOND_ROW
        xor     ax,ax
        mov     cx,QX_VISIBLE_BPR
        rep     stosb
        inc     bx
        cmp     bx,100
        jb      .row
        cmp     dx,QX_BLUE_SEG
        jne     .done
        mov     dx,MONO_BOTTOM_SEG
        jmp     .bank
.done:
        pop     es
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; BX = plane segment
clear_plane:
        mov     es,bx
        xor     di,di
        mov     dx,QX_ROWS
        xor     ax,ax
.row:
        mov     cx,QX_VISIBLE_BPR
        rep     stosb
        add     di,QX_BPR-QX_VISIBLE_BPR
        dec     dx
        jnz     .row
        ret

; Fill CX bytes at ES:DI with AL.
%macro FILL 0
%ifdef GENTLE_FILL
%%again:
        mov     [es:di],al
        inc     di
        loop    %%again
%else
        rep     stosb
%endif
%endmacro

; Called by both update routines once the rectangle is known in QX bytes.
; Removes the cursor if the bytes about to be written touch the bytes saved
; under it. Comparing bytes, not pixels, keeps the saved background correct
; when something changes right beside the cursor.
cursor_hide_if_touched:
        cmp     word [cs:cursor_counter],0
        jle     .done
        cmp     byte [cs:cursor_saved],0
        je      .done
        mov     ax,[cs:cursor_save_xbyte]
        mov     bx,[cs:left_qx_byte]
        mov     dx,ax
        add     dx,[cs:cursor_save_width]
        cmp     bx,dx
        jae     .done
        add     bx,[cs:width_qx_bytes]
        cmp     bx,ax
        jbe     .done
        mov     ax,[cs:cursor_save_y]
        cmp     [cs:rect_bottom],ax
        jb      .done
        add     ax,[cs:cursor_save_rows]
        cmp     [cs:rect_top],ax
        jae     .done
        call    cursor_restore_background
        mov     byte [cs:cursor_redraw_after_update],1
.done:
        ret

; Find how far a repeat goes. In: AX = word, ES:SI = next source word,
; CX = bytes left including the current one. Out: CX = bytes to fill,
; SI moved past the repeat, [fill_left] = bytes left afterwards.
; Uses AX.
%macro MEASURE_RUN 0
        push    di
        mov     di,si
        push    cx
        dec     cx                  ; also sets ZF if nothing follows
        repe    scasw
        je      %%all
        dec     di
        dec     di
        inc     cx
%%all:
        mov     si,di
        mov     [cs:fill_left],cx
        pop     ax
        sub     ax,cx
        mov     cx,ax
        pop     di
%endmacro

; ============================================================================
; UPDATE_RECT
; ============================================================================
; Parameters:
;   AX = top Y
;   BX = left X
;   CX = bottom Y
;   DX = right X
;   SI = SCI framebuffer segment
;
; The horizontal rectangle is expanded to a four-SCI-pixel boundary because
; four source pixels become exactly one byte in 0each QX plane.
; ============================================================================

update_rect:
        cmp     byte [cs:video_type],VIDEO_MONO
        je      update_rect_mono
        jmp     update_rect_color

update_rect_color:
        ; DS = CS on entry from dispatch, so save parameters before changing DS.
        mov     [rect_top],ax
        mov     [rect_left],bx
        mov     [rect_bottom],cx
        mov     [rect_right],dx
        mov     [fb_segment],si

        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        push    es
        cld

        ; A visible software cursor must be removed before SCI redraws VRAM under
        ; it. cursor_hide_if_touched below does that and sets this flag.
        mov     byte [cs:cursor_redraw_after_update],0

        ; left_qx_byte = floor(left / 4)
        mov     ax,[cs:rect_left]
        shr     ax,1
        shr     ax,1
        mov     [cs:left_qx_byte],ax

        ; right byte = ceil(right / 4), preserving the working PC1 semantics.
        mov     dx,[cs:rect_right]
        add     dx,3
        shr     dx,1
        shr     dx,1

        ; width in QX bytes
        sub     dx,ax
        mov     [cs:width_qx_bytes],dx
        or      dx,dx
        jnz     .has_width
        jmp     .done
.has_width:

        ; rows_left = bottom - top + 1
        mov     cx,[cs:rect_bottom]
        sub     cx,[cs:rect_top]
        inc     cx
        jnz     .has_rows
        jmp     .done
.has_rows:
        mov     [cs:rows_left],cx
        call    cursor_hide_if_touched

        ; Source offset = top * 160 + (left_qx_byte * 2).
        ; Avoid slow 8088 MUL: 160 = 128 + 32.
        mov     ax,[cs:rect_top]
        mov     dx,ax
        shl     ax,1               ; *2
        shl     ax,1               ; *4
        shl     ax,1               ; *8
        shl     ax,1               ; *16
        shl     ax,1               ; *32
        shl     dx,1               ; *2
        shl     dx,1               ; *4
        shl     dx,1               ; *8
        shl     dx,1               ; *16
        shl     dx,1               ; *32
        shl     dx,1               ; *64
        shl     dx,1               ; *128
        add     ax,dx
        mov     bx,[cs:left_qx_byte]
        add     bx,bx
        add     ax,bx
        mov     [cs:src_row_offset],ax

        ; Destination = Y*0100h + QX byte X. Y is 0..199, so form Y*256
        ; directly by placing Y in AH.
        mov     ax,[cs:rect_top]
        mov     ah,al
        xor     al,al
        add     ax,[cs:left_qx_byte]
        mov     [cs:dst_row_offset],ax

        ; ES = SCI framebuffer, DS = blue/red planes. Tables are read through CS.
        mov     ax,[cs:fb_segment]
        mov     es,ax
        mov     ax,QX_BLUE_SEG
        mov     ds,ax

.y_loop:
        mov     si,[cs:src_row_offset]
        mov     di,[cs:dst_row_offset]
        mov     cx,[cs:width_qx_bytes]  ; 1..80, so CH = 0
        xor     bx,bx
        mov     bp,[es:si]
        not     bp                      ; no previous pixels in this row

        ; High byte of the destination offset is the screen line. Even and odd
        ; lines use different tables.
        test    word [cs:dst_row_offset],0100h
        jz      .x_even
        jmp     .x_odd

; Two SCI bytes contain four pixels = one byte in each plane.
; DL = blue, DH = red, CH = green, CL = bytes left, BP = last source word,
; BX = 0 between pixels. %1 = 0 even line, 1 odd line.
%macro CONVERT_ROW 1
%%next:
        es lodsw
        cmp     ax,bp
        je      %%same
        mov     bp,ax
        mov     bl,al
        mov     ch,[cs:green_hi%1+bx]
        shl     bx,1
        mov     dx,[cs:blue_red_hi%1+bx]
        xor     bh,bh
        mov     bl,ah
        or      ch,[cs:green_lo%1+bx]
        shl     bx,1
        or      dx,[cs:blue_red_lo%1+bx]
        xor     bx,bx
%%store:
        mov     [di],dl
        mov     [di+(QX_RED_SEG-QX_BLUE_SEG)*16],dh
        mov     ax,QX_GREEN_SEG
        mov     ds,ax
        mov     [di],ch
        mov     ax,QX_BLUE_SEG
        mov     ds,ax
        inc     di
        dec     cl
        jnz     %%next
        jmp     .x_done
%%same:
        ; Same four pixels again. If they also match a few words further on,
        ; fill the whole repeat at once.
        cmp     cl,RUN_LOOKAHEAD+1
        jbe     %%store
        cmp     ax,[es:si+(RUN_LOOKAHEAD-1)*2]
        jne     %%store
        call    color_run
        jcxz    .x_done
        jmp     %%next
%endmacro

.x_odd:
        CONVERT_ROW 1
.x_even:
        CONVERT_ROW 0
.x_done:

        add     word [cs:src_row_offset],SRC_BPR
        add     word [cs:dst_row_offset],QX_BPR ; next row: +0100h
        dec     word [cs:rows_left]
        jz      .done
        jmp     .y_loop

.done:
        ; Leave the combined window the way the BIOS set it.
        cmp     byte [cs:combined_now],COMBINED_NORMAL
        je      .combined_ok
        mov     ax,QX_BLUE_SEG
        mov     ds,ax
        mov     byte [GAVDP_COMBINED],COMBINED_NORMAL
        mov     byte [cs:combined_now],COMBINED_NORMAL
.combined_ok:
        ; If update_rect removed a visible cursor, capture the newly rendered
        ; background and draw the cursor again without changing nesting state.
        cmp     byte [cs:cursor_redraw_after_update],0
        je      .no_cursor_redraw
        mov     byte [cs:cursor_redraw_after_update],0
        call    cursor_save_background
        call    cursor_draw
.no_cursor_redraw:
        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; Fill a repeat in the color planes. Registers as in CONVERT_ROW, AX = BP = the
; repeated word, SI just past its second copy. Returns CX = 0 at the row end.
color_run:
        mov     bl,ch                   ; BL = green while CX counts
        xor     ch,ch
        MEASURE_RUN
        mov     ax,QX_GREEN_SEG
        mov     es,ax

        ; One color on black? Then every plane is either 0 or the same pattern.
        mov     al,dl
        or      al,dh
        or      al,bl
        jz      .fill                   ; all black: any color register will do
        xor     ah,ah
        or      dl,dl
        jz      .blue_ok
        cmp     dl,al
        jne     .three_planes
        or      ah,1
.blue_ok:
        or      bl,bl
        jz      .green_ok
        cmp     bl,al
        jne     .three_planes
        or      ah,2
.green_ok:
        or      dh,dh
        jz      .red_ok
        cmp     dh,al
        jne     .three_planes
        or      ah,4
.red_ok:
        cmp     ah,[cs:combined_now]
        je      .fill
        mov     [cs:combined_now],ah
        mov     [GAVDP_COMBINED],ah
.fill:
        add     di,QX_COMBINED_OFS
        FILL
        sub     di,QX_COMBINED_OFS
        jmp     .filled

.three_planes:
        push    di
        push    cx
        mov     al,bl
        FILL                            ; green
        pop     cx
        pop     di
        push    ds
        pop     es
        push    di
        push    cx
        add     di,(QX_RED_SEG-QX_BLUE_SEG)*16
        mov     al,dh
        FILL                            ; red
        pop     cx
        pop     di
        mov     al,dl
        FILL                            ; blue
.filled:
        mov     ax,[cs:fb_segment]
        mov     es,ax
        mov     cx,[cs:fill_left]
        jcxz    .done
        mov     ch,bl
        xor     bx,bx
.done:
        ret

; ============================================================================
; UPDATE_RECT_MONO - 320x200 SCI color framebuffer to 640x400 monochrome
; Ordered 2x2 dithering: every SCI pixel becomes a 2x2 monochrome cell.
; QX physical row pair for source Y is at Y*0200h and Y*0200h+0100h.
; ============================================================================
update_rect_mono:
        mov     [rect_top],ax
        mov     [rect_left],bx
        mov     [rect_bottom],cx
        mov     [rect_right],dx
        mov     [fb_segment],si

        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        push    es
        cld

        mov     byte [cs:cursor_redraw_after_update],0
        mov     ax,[cs:rect_left]
        shr     ax,1
        shr     ax,1
        mov     [cs:left_qx_byte],ax
        mov     dx,[cs:rect_right]
        add     dx,3
        shr     dx,1
        shr     dx,1
        sub     dx,ax
        mov     [cs:width_qx_bytes],dx
        or      dx,dx
        jnz     .has_width
        jmp     .done
.has_width:

        mov     cx,[cs:rect_bottom]
        sub     cx,[cs:rect_top]
        inc     cx
        jnz     .has_rows
        jmp     .done
.has_rows:
        mov     [cs:rows_left],cx
        call    cursor_hide_if_touched

        ; source = top*160 + left_byte*2
        mov     ax,[cs:rect_top]
        mov     dx,ax
        shl     ax,1
        shl     ax,1
        shl     ax,1
        shl     ax,1
        shl     ax,1
        shl     dx,1
        shl     dx,1
        shl     dx,1
        shl     dx,1
        shl     dx,1
        shl     dx,1
        shl     dx,1
        add     ax,dx
        mov     bx,[cs:left_qx_byte]
        add     bx,bx
        add     ax,bx
        mov     [cs:src_row_offset],ax

.y_loop:
        ; Exact geometry used by the working 640x400 binary:
        ; SCI Y 0..99   -> segment 8000h, local_y=Y
        ; SCI Y 100..199-> segment 9000h, local_y=Y-100
        ; pair base = local_y*0200h + Xbyte
        mov     ax,[cs:rect_top]
        mov     bx,[cs:left_qx_byte]
        call    mono_pair_address       ; ES:DI
        push    es
        pop     ds                      ; DS:DI = VRAM
        mov     ax,[cs:fb_segment]
        mov     es,ax                   ; ES:SI = SCI framebuffer
        mov     si,[cs:src_row_offset]
        mov     cx,[cs:width_qx_bytes]
        xor     bh,bh
        mov     bp,[es:si]
        not     bp                      ; no previous pixels in this row
.x_loop:
        es lodsw
        cmp     ax,bp
        je      .same
        mov     bp,ax
        mov     bl,al
        mov     dl,[cs:mono_top_hi+bx]
        mov     dh,[cs:mono_bottom_hi+bx]
        mov     bl,ah
        or      dl,[cs:mono_top_lo+bx]
        or      dh,[cs:mono_bottom_lo+bx]
.store:
        mov     [di],dl
        mov     [di+MONO_SECOND_ROW],dh
        inc     di
        loop    .x_loop
        jmp     .x_done
.same:
        cmp     cx,RUN_LOOKAHEAD+1
        jbe     .store
        cmp     ax,[es:si+(RUN_LOOKAHEAD-1)*2]
        jne     .store
        MEASURE_RUN
        push    ds
        pop     es
        push    di
        push    cx
        add     di,MONO_SECOND_ROW
        mov     al,dh
        FILL
        pop     cx
        pop     di
        mov     al,dl
        FILL
        mov     ax,[cs:fb_segment]
        mov     es,ax
        mov     cx,[cs:fill_left]
        jcxz    .x_done
        jmp     .x_loop
.x_done:

        add     word [cs:src_row_offset],SRC_BPR
        inc     word [cs:rect_top]
        dec     word [cs:rows_left]
        jz      .done
        jmp     .y_loop
.done:
        cmp     byte [cs:cursor_redraw_after_update],0
        je      .no_cursor_redraw
        mov     byte [cs:cursor_redraw_after_update],0
        call    cursor_save_background
        call    cursor_draw
.no_cursor_redraw:
        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; ============================================================================
; SOFTWARE CURSOR
; ============================================================================
; SCI cursor format copied by load_cursor:
;   2 header words, 16 AND-mask words, 16 XOR-mask words.
; The cursor is 16x16 in SCI coordinates. 0Each cursor pixel is doubled
; horizontally to match the QX 640x200 display. The background bytes from all
; three color planes are saved before drawing and restored when hidden/moved.

show_cursor:
        inc     word [cursor_counter]
        mov     ax,[cursor_counter]
        cmp     ax,1
        jne     .done
        pushf
        cli
        call    cursor_save_background
        call    cursor_draw
        popf
.done:
        mov     ax,[cursor_counter]
        ret

hide_cursor:
        cmp     word [cursor_counter],0
        je      .done
        dec     word [cursor_counter]
        cmp     word [cursor_counter],0
        jne     .done
        pushf
        cli
        call    cursor_restore_background
        popf
.done:
        mov     ax,[cursor_counter]
        ret

move_cursor:
        ; SCI may report the same position repeatedly. Avoid a full three-plane
        ; restore/save/redraw when nothing moved.
        cmp     ax,[cs:cursor_x]
        jne     .position_changed
        cmp     bx,[cs:cursor_y]
        je      .done
.position_changed:
        push    ax
        push    bx
        pushf
        cli
        cmp     word [cs:cursor_counter],0
        jle     .store_position
        call    cursor_restore_background
.store_position:
        popf
        pop     bx
        pop     ax
        mov     [cs:cursor_x],ax
        mov     [cs:cursor_y],bx
        cmp     word [cs:cursor_counter],0
        jle     .done
        pushf
        cli
        call    cursor_save_background
        call    cursor_draw
        popf
.done:
        ret

load_cursor:
        ; AX:BX points to 68-byte SCI cursor definition. If visible, restore the
        ; old cursor first, replace the shape, then redraw with the new shape.
        push    ds
        push    si
        push    di
        push    cx
        push    es
        pushf
        cli

        cmp     word [cs:cursor_counter],0
        jle     .copy_shape
        call    cursor_restore_background

.copy_shape:
        mov     ds,ax
        mov     si,bx
        push    cs
        pop     es
        mov     di,cursor_shape
        mov     cx,68
        cld
        rep     movsb

        cmp     word [cs:cursor_counter],0
        jle     .copied
        call    cursor_save_background
        call    cursor_draw
.copied:
        popf
        pop     es
        pop     cx
        pop     di
        pop     si
        pop     ds
        mov     ax,[cs:cursor_counter]
        ret

; Save the rectangular QX-byte area covered by the cursor.
cursor_save_background:
        cmp     byte [cs:video_type],VIDEO_MONO
        je      cursor_save_background_mono
        jmp     cursor_save_background_color

cursor_save_background_color:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    es

        ; start byte = X / 4
        mov     ax,[cs:cursor_x]
        cmp     ax,320
        jae     .nothing
        mov     bx,ax
        shr     bx,1
        shr     bx,1
        mov     [cs:cursor_save_xbyte],bx

        ; end byte = ceil(min(X+16,320)/4)
        add     ax,16
        cmp     ax,320
        jbe     .end_x_ok
        mov     ax,320
.end_x_ok:
        add     ax,3
        shr     ax,1
        shr     ax,1
        sub     ax,bx
        mov     [cs:cursor_save_width],ax
        or      ax,ax
        jz      .nothing

        ; visible rows = min(16,200-Y)
        mov     ax,[cs:cursor_y]
        cmp     ax,200
        jae     .nothing
        mov     [cs:cursor_save_y],ax
        mov     dx,200
        sub     dx,ax
        cmp     dx,16
        jbe     .rows_ok
        mov     dx,16
.rows_ok:
        mov     [cs:cursor_save_rows],dx

        ; DI = Y*100h + start byte
        mov     ah,al
        xor     al,al
        add     ax,bx
        mov     di,ax

        mov     ax,QX_BLUE_SEG
        mov     si,cursor_bg_blue
        call    cursor_copy_from_plane
        mov     ax,QX_RED_SEG
        mov     si,cursor_bg_red
        call    cursor_copy_from_plane
        mov     ax,QX_GREEN_SEG
        mov     si,cursor_bg_green
        call    cursor_copy_from_plane

        mov     byte [cs:cursor_saved],1
        jmp     .done
.nothing:
        mov     byte [cs:cursor_saved],0
.done:
        pop     es
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; AX = plane segment, SI = CS buffer, DI = first QX byte.
cursor_copy_from_plane:
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    ds
        push    es
        push    cs
        pop     es
        mov     ds,ax
        xchg    si,di                   ; DS:SI = plane, ES:DI = buffer
        mov     dx,[cs:cursor_save_rows]
        mov     bx,[cs:cursor_save_width]
.row:
        mov     cx,bx
        rep     movsb
        sub     si,bx
        add     si,QX_BPR
        dec     dx
        jnz     .row
        mov     si,di
        pop     es
        pop     ds
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; Restore all saved bytes to the three planes.
cursor_restore_background:
        cmp     byte [cs:video_type],VIDEO_MONO
        je      cursor_restore_background_mono
        jmp     cursor_restore_background_color

cursor_restore_background_color:
        cmp     byte [cs:cursor_saved],0
        je      .done
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    es

        mov     ax,[cs:cursor_save_y]
        mov     ah,al
        xor     al,al
        add     ax,[cs:cursor_save_xbyte]
        mov     di,ax

        mov     ax,QX_BLUE_SEG
        mov     si,cursor_bg_blue
        call    cursor_copy_to_plane
        mov     ax,QX_RED_SEG
        mov     si,cursor_bg_red
        call    cursor_copy_to_plane
        mov     ax,QX_GREEN_SEG
        mov     si,cursor_bg_green
        call    cursor_copy_to_plane

        mov     byte [cs:cursor_saved],0
        pop     es
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
.done:
        ret

; AX = plane segment, SI = CS buffer, DI = first QX byte.
cursor_copy_to_plane:
        push    ax
        push    cx
        push    dx
        push    di
        push    bx
        push    ds
        push    cs
        pop     ds
        mov     es,ax
        mov     dx,[cursor_save_rows]
        mov     bx,[cursor_save_width]
.row:
        mov     cx,bx
        rep     movsb
        sub     di,bx
        add     di,QX_BPR
        dec     dx
        jnz     .row
        pop     ds
        pop     bx
        pop     di
        pop     dx
        pop     cx
        pop     ax
        ret

; Draw SCI AND/XOR cursor into all three QX color planes.
cursor_draw:
        cmp     byte [cs:video_type],VIDEO_MONO
        je      cursor_draw_mono
        jmp     cursor_draw_color

; Each plane byte is (saved background AND mask) XOR mask, so VRAM is written
; once per byte and never read.
cursor_draw_color:
        cmp     byte [cs:cursor_saved],0
        jne     .visible
        ret
.visible:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        push    es
        push    cs
        pop     ds

        mov     ax,[cursor_save_y]
        mov     ah,al
        xor     al,al
        add     ax,[cursor_save_xbyte]
        mov     di,ax                   ; QX byte of the cursor's first row
        xor     si,si                   ; offset in the saved background
        xor     bp,bp                   ; cursor row
.row:
        call    cursor_row_masks
        mov     ax,QX_BLUE_SEG
        mov     es,ax
        xor     bx,bx
        mov     cx,[cursor_save_width]
.blue_red:
        mov     dx,[and_mask+bx]        ; DL = this mask byte
        mov     dh,[xor_mask+bx]
        mov     al,[cursor_bg_blue+si]
        and     al,dl
        xor     al,dh
        mov     [es:di],al
        mov     al,[cursor_bg_red+si]
        and     al,dl
        xor     al,dh
        mov     [es:di+(QX_RED_SEG-QX_BLUE_SEG)*16],al
        inc     si
        inc     di
        inc     bx
        loop    .blue_red

        mov     cx,bx                   ; same bytes again for green
        sub     si,bx
        sub     di,bx
        mov     ax,QX_GREEN_SEG
        mov     es,ax
        xor     bx,bx
.green:
        mov     al,[cursor_bg_green+si]
        and     al,[and_mask+bx]
        xor     al,[xor_mask+bx]
        mov     [es:di],al
        inc     si
        inc     di
        inc     bx
        loop    .green

        sub     di,bx
        add     di,QX_BPR
        inc     bp
        cmp     bp,[cursor_save_rows]
        jb      .row

        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; Build and_mask and xor_mask (five bytes each) for cursor row BP: the 16
; pixels moved right by X mod 4, each pixel two dots wide. Pixels outside the
; cursor get AND 1, XOR 0, which leaves the background alone.
; DS = CS. Uses AX, BX, CX, DX.
cursor_row_masks:
        push    si
        push    di
        mov     si,bp
        shl     si,1
        mov     cx,[cursor_x]
        and     cx,3
        push    cx
        mov     dx,[cursor_shape+4+si]
        mov     al,0FFh
        jcxz    .and_ready
.and_shift:
        stc
        rcr     dx,1
        rcr     al,1
        loop    .and_shift
.and_ready:
        mov     di,and_mask
        call    .expand
        pop     cx
        mov     dx,[cursor_shape+36+si]
        xor     al,al
        jcxz    .xor_ready
.xor_shift:
        shr     dx,1
        rcr     al,1
        loop    .xor_shift
.xor_ready:
        mov     di,xor_mask
        call    .expand
        pop     di
        pop     si
        ret

; DX and the top half of AL hold 20 pixels; write them as five bytes at DI.
.expand:
        mov     ah,al
        mov     cl,4
        mov     al,dh
        call    .two
        mov     al,dl
        call    .two
        mov     al,ah
        xor     bh,bh
        mov     bl,al
        shr     bl,cl
        mov     al,[double_dots+bx]
        mov     [di],al
        ret
.two:
        xor     bh,bh
        mov     bl,al
        shr     bl,cl
        mov     ch,[double_dots+bx]
        mov     [di],ch
        mov     bl,al
        and     bl,15
        mov     al,[double_dots+bx]
        mov     [di+1],al
        inc     di
        inc     di
        ret

; ============================================================================
; MONOCHROME CURSOR SUPPORT
; ============================================================================
cursor_save_background_mono:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    es

        mov     ax,[cs:cursor_x]
        cmp     ax,320
        jae     .nothing
        mov     bx,ax
        shr     bx,1
        shr     bx,1
        mov     [cs:cursor_save_xbyte],bx
        add     ax,16
        cmp     ax,320
        jbe     .xok
        mov     ax,320
.xok:
        add     ax,3
        shr     ax,1
        shr     ax,1
        sub     ax,bx
        mov     [cs:cursor_save_width],ax
        or      ax,ax
        jz      .nothing

        mov     ax,[cs:cursor_y]
        cmp     ax,200
        jae     .nothing
        mov     [cs:cursor_save_y],ax
        mov     dx,200
        sub     dx,ax
        cmp     dx,16
        jbe     .rowsok
        mov     dx,16
.rowsok:
        mov     [cs:cursor_save_rows],dx ; SCI rows, each saves two physical rows
        mov     si,cursor_bg_mono
        xor     bp,bp
.row:
        mov     ax,[cs:cursor_save_y]
        add     ax,bp
        mov     bx,[cs:cursor_save_xbyte]
        call    mono_pair_address
        push    di
        mov     cx,[cs:cursor_save_width]
        call    .copy
        pop     di
        add     di,MONO_SECOND_ROW
        mov     cx,[cs:cursor_save_width]
        call    .copy
        inc     bp
        cmp     bp,[cs:cursor_save_rows]
        jb      .row
        mov     byte [cs:cursor_saved],1
        jmp     .done
.nothing:
        mov     byte [cs:cursor_saved],0
.done:
        pop     es
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; CX bytes from ES:DI (VRAM) to CS:SI (buffer); SI and DI move on.
.copy:
        push    ds
        push    es
        push    es
        pop     ds
        push    cs
        pop     es
        xchg    si,di
        rep     movsb
        xchg    si,di
        pop     es
        pop     ds
        ret

cursor_restore_background_mono:
        cmp     byte [cs:cursor_saved],0
        je      .done
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    es
        push    ds
        push    cs
        pop     ds
        mov     si,cursor_bg_mono
        xor     bp,bp
.row:
        mov     ax,[cs:cursor_save_y]
        add     ax,bp
        mov     bx,[cs:cursor_save_xbyte]
        call    mono_pair_address
        push    di
        mov     cx,[cs:cursor_save_width]
        rep     movsb
        pop     di
        add     di,MONO_SECOND_ROW
        mov     cx,[cs:cursor_save_width]
        rep     movsb
        inc     bp
        cmp     bp,[cs:cursor_save_rows]
        jb      .row
        mov     byte [cs:cursor_saved],0
        pop     ds
        pop     es
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
.done:
        ret

cursor_draw_mono:
        cmp     byte [cs:cursor_saved],0
        jne     .visible
        ret
.visible:
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        push    es
        push    cs
        pop     ds
        mov     si,cursor_bg_mono
        xor     bp,bp
.row:
        call    cursor_row_masks
        mov     ax,[cursor_save_y]
        add     ax,bp
        mov     bx,[cursor_save_xbyte]
        call    mono_pair_address
        call    .line
        add     di,MONO_SECOND_ROW
        call    .line
        inc     bp
        cmp     bp,[cursor_save_rows]
        jb      .row
        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret
.line:
        xor     bx,bx
        mov     cx,[cursor_save_width]
.byte:
        lodsb
        and     al,[and_mask+bx]
        xor     al,[xor_mask+bx]
        mov     [es:di],al
        inc     di
        inc     bx
        loop    .byte
        sub     di,bx
        ret

; AX = SCI source Y (0..199), BX = QX X byte.
; Returns ES:DI at the first physical row of the 2-row pair.
; This exactly matches the working native 640x400 binary driver.
mono_pair_address:
        push    ax
        push    dx
        cmp     ax,100
        jb      .top_bank
        sub     ax,100
        mov     dx,MONO_BOTTOM_SEG
        jmp     .make_offset
.top_bank:
        mov     dx,QX_BLUE_SEG
.make_offset:
        shl     ax,1
        mov     ah,al
        xor     al,al                  ; AX = local_y * 0200h
        add     ax,bx
        mov     di,ax
        mov     es,dx
        pop     dx
        pop     ax
        ret

; ============================================================================
; SHAKE_SCREEN - QX-11 GAVDP display-origin shake
; ============================================================================
; SCI parameters (same convention used by the reference driver):
;   AX:BX = address of a changing timer-tick byte/word
;   CX    = number of shake phases
;   DL    = direction mask (zero means no shake)
;
; Mode 2 normally uses horizontal and vertical origins of 00h. The routine
; alternates between origin 00h and a small offset, waits for the next supplied
; timer tick, and always restores both origins to zero before returning.
; Because the GAVDP registers are effectively write-only, no readback is used.
shake_screen:
        test    dl,dl
        jnz     .shake_dir_ok
        jmp     .shake_done
.shake_dir_ok:
        or      cx,cx
        jnz     .shake_count_ok
        jmp     .shake_done
.shake_count_ok:

        push    ax
        push    bx
        push    cx
        push    dx
        push    es
        push    bp

        ; SCI often requests only a very small shake count. Expand it to eight
        ; times as many origin toggles so the effect lasts long enough to see.
        ; Three one-bit shifts are 8088-compatible and implement CX *= 8.
        shl     cx,1
        shl     cx,1
        shl     cx,1

        mov     es,ax                   ; ES:BX -> SCI timer tick
        mov     ax,QX_BLUE_SEG          ; memory-mapped GAVDP register segment
        mov     bp,ax
        xor     dh,dh                   ; phase: 0 = normal, 1 = shifted

.shake_loop:
        mov     ax,bp
        push    es
        mov     es,ax

        xor     al,al
        test    dh,1
        jz      .write_origins
        mov     al,SHAKE_AMOUNT

.write_origins:
        ; Apply both axes for a compact diagonal/up-down shake. Small values
        ; avoid the half-screen effects associated with high horizontal bits.
        mov     [es:GAVDP_VORIGIN],al
        mov     [es:GAVDP_HORIGIN],al
        pop     es

        xor     dh,1

        ; Synchronize 0each phase to the timer location supplied by SCI.
        mov     al,[es:bx]
.wait_tick:
        cmp     al,[es:bx]
        je      .wait_tick

        loop    .shake_loop

        ; Always restore the normal mode-2 origins.
        push    es
        mov     ax,bp
        mov     es,ax
        xor     al,al
        mov     [es:GAVDP_VORIGIN],al
        mov     [es:GAVDP_HORIGIN],al
        pop     es

        pop     bp
        pop     es
        pop     dx
        pop     cx
        pop     bx
        pop     ax
.shake_done:
        ret

; SCI scroll delegates to rectangle redraw.
; Parameters: DI = framebuffer segment, rectangle registers as update_rect.
scroll_rect:
        mov     si,di
        jmp     update_rect

; End of driver
