; ============================================================
; Test Program : test_integration
; Instructions : 17 words (15 executed cycles to HALT)
; ============================================================
; Initial Data Memory (word-aligned byte addresses):
;   [0x10] = 0x0000000C  
; ------------------------------------------------------------
; PC     HEX       ASSEMBLY
0x00:   E04F000F  SUB R0, R15, R15       ; R0 = 0
0x04:   E2802005  ADD R2, R0, #5         ; R2 = 5
0x08:   E5903010  LDR R3, [R0, #0x10]    ; R3 = mem[0x10] = 12
0x0C:   E2437009  SUB R7, R3, #9         ; R7 = 12 - 9 = 3
0x10:   E1874002  ORR R4, R7, R2         ; R4 = 3 | 5 = 7
0x14:   E0035004  AND R5, R3, R4         ; R5 = 12 & 7 = 4
0x18:   E0855004  ADD R5, R5, R4         ; R5 = 4 + 7 = 11
0x1C:   E0558007  SUBS R8, R5, R7        ; R8 = 11 - 3 = 8 (Z=0)
0x20:   0A000003  BEQ FAIL_PATH          ; NOT TAKEN (Z=0)
0x24:   E5834054  STR R4, [R3, #0x54]    ; mem[12 + 84 = 96 (0x60)] = 7
0x28:   E5906060  LDR R6, [R0, #0x60]    ; R6 = mem[0x60] = 7
0x2C:   E0549006  SUBS R9, R4, R6        ; R9 = 7 - 7 = 0 (Z=1)
0x30:   0A000000  BEQ COMMIT             ; TAKEN (Z=1)
0x34:   E2806063  ADD R6, R0, #99        ; poison (must not execute)
0x38:   E5806064  STR R6, [R0, #0x64]    ; mem[100 (0x64)] = 7
0x3C:   E590A064  LDR R10, [R0, #0x64]   ; R10 = mem[0x64] = 7
0x40:   EAFFFFFE  B .                    ; halt
; ------------------------------------------------------------
; Final Expected Flags (NZCV): 0110
; Final Expected Registers:
;   R2  = 0x00000005 (5)
;   R3  = 0x0000000C (12)
;   R4  = 0x00000007 (7)
;   R5  = 0x0000000B (11)
;   R6  = 0x00000007 (7)
;   R7  = 0x00000003 (3)
;   R8  = 0x00000008 (8)
;   R10 = 0x00000007 (7)
