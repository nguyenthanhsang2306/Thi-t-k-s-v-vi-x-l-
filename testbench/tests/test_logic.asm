; ============================================================
; Test Program : test_logic
; Instructions : 18 words (17 executed cycles to HALT)
; ============================================================
; Initial Data Memory (word-aligned byte addresses):
;   [0x00] = 0x00000000  
;   [0x04] = 0xFFFFFFFF  
;   [0x08] = 0xAAAAAAAA  
;   [0x0C] = 0x55555555  
;   [0x10] = 0x00000001  
;   [0x14] = 0x80000000  
;   [0x18] = 0x0F0F0F0F  
;   [0x1C] = 0xF0F0F0F0  
; ------------------------------------------------------------
; PC     HEX       ASSEMBLY
0x00:   E04F000F  SUB R0, R15, R15       ; R0 = 0
0x04:   E5901000  LDR R1, [R0, #0]       ; R1 = 0x00000000
0x08:   E5902004  LDR R2, [R0, #4]       ; R2 = 0xFFFFFFFF
0x0C:   E5903008  LDR R3, [R0, #8]       ; R3 = 0xAAAAAAAA
0x10:   E590400C  LDR R4, [R0, #12]      ; R4 = 0x55555555
0x14:   E5905010  LDR R5, [R0, #16]      ; R5 = 0x00000001
0x18:   E5906014  LDR R6, [R0, #20]      ; R6 = 0x80000000
0x1C:   E0117001  ANDS R7, R1, R1        ; 0 & 0 = 0 (Z=1)
0x20:   E1918001  ORRS R8, R1, R1        ; 0 | 0 = 0 (Z=1)
0x24:   E0129002  ANDS R9, R2, R2        ; FFFFFFFF & FFFFFFFF = FFFFFFFF (N=1)
0x28:   E182A001  ORR R10, R2, R1        ; FFFFFFFF | 0 = FFFFFFFF
0x2C:   E013B004  ANDS R11, R3, R4       ; AAAAAAAA & 55555555 = 0 (alt bits -> 0)
0x30:   E193C004  ORRS R12, R3, R4       ; AAAAAAAA | 55555555 = FFFFFFFF (alt -> all 1)
0x34:   E0027005  AND R7, R2, R5         ; FFFFFFFF & 1 = 1 (single-bit mask)
0x38:   E1818006  ORR R8, R1, R6         ; 0 | 0x80000000 = 0x80000000 (MSB single bit)
0x3C:   E2039055  AND R9, R3, #0x55      ; R9 = 0xAAAAAAAA & 0x55 = 0
0x40:   E385A0AA  ORR R10, R5, #0xAA     ; R10 = 1 | 0xAA = 0xAB
0x44:   EAFFFFFE  B .                    ; halt
; ------------------------------------------------------------
; Final Expected Flags (NZCV): 1000
; Final Expected Registers:
;   R2  = 0xFFFFFFFF (-1)
;   R3  = 0xAAAAAAAA (-1431655766)
;   R4  = 0x55555555 (1431655765)
;   R5  = 0x00000001 (1)
;   R6  = 0x80000000 (-2147483648)
;   R7  = 0x00000001 (1)
;   R8  = 0x80000000 (-2147483648)
;   R10 = 0x000000AB (171)
;   R12 = 0xFFFFFFFF (-1)
