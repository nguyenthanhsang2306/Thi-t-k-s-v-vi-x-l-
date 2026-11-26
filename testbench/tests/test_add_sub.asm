; ============================================================
; Test Program : test_add_sub
; Instructions : 19 words (18 executed cycles to HALT)
; ============================================================
; Initial Data Memory (word-aligned byte addresses):
;   [0x00] = 0x7FFFFFFF  
;   [0x04] = 0x80000000  
;   [0x08] = 0xFFFFFFFF  
;   [0x0C] = 0x00000001  
; ------------------------------------------------------------
; PC     HEX       ASSEMBLY
0x00:   E04F000F  SUB R0, R15, R15       ; R0 = 0 (clear base register)
0x04:   E2801000  ADD R1, R0, #0         ; R1 = 0 + 0 = 0 (zero operands)
0x08:   E2802019  ADD R2, R0, #25        ; R2 = 0 + 25 = 25
0x0C:   E0823000  ADD R3, R2, R0         ; R3 = 25 + 0 = 25 (zero rhs)
0x10:   E0424000  SUB R4, R2, R0         ; R4 = 25 - 0 = 25
0x14:   E0525003  SUBS R5, R2, R3        ; R5 = 25 - 25 = 0, Z=1 C=1 (equal)
0x18:   E250600A  SUBS R6, R0, #10       ; R6 = 0 - 10 = -10 (0xFFFFFFF6), N=1
0x1C:   E286700F  ADD R7, R6, #15        ; R7 = -10 + 15 = +5 (neg + pos)
0x20:   E247800C  SUB R8, R7, #12        ; R8 = 5 - 12 = -7 (pos - larger pos)
0x24:   E5909000  LDR R9, [R0, #0]       ; R9 = 0x7FFFFFFF (INT32_MAX)
0x28:   E590A004  LDR R10, [R0, #4]      ; R10 = 0x80000000 (INT32_MIN)
0x2C:   E590B008  LDR R11, [R0, #8]      ; R11 = 0xFFFFFFFF (-1)
0x30:   E590C00C  LDR R12, [R0, #12]     ; R12 = 1
0x34:   E099100C  ADDS R1, R9, R12       ; 0x7FFFFFFF + 1 = 0x80000000 (N=1, V=1)
0x38:   E05A200C  SUBS R2, R10, R12      ; 0x80000000 - 1 = 0x7FFFFFFF (C=1, V=1)
0x3C:   E09B300C  ADDS R3, R11, R12      ; 0xFFFFFFFF + 1 = 0 (Z=1, C=1)
0x40:   E050400C  SUBS R4, R0, R12       ; 0 - 1 = 0xFFFFFFFF (N=1, C=0)
0x44:   E087E008  ADD R14, R7, R8        ; R14 = 5 + (-7) = -2 (write R14)
0x48:   EAFFFFFE  B .                    ; halt
; ------------------------------------------------------------
; Final Expected Flags (NZCV): 1000
; Final Expected Registers:
;   R1  = 0x80000000 (-2147483648)
;   R2  = 0x7FFFFFFF (2147483647)
;   R4  = 0xFFFFFFFF (-1)
;   R6  = 0xFFFFFFF6 (-10)
;   R7  = 0x00000005 (5)
;   R8  = 0xFFFFFFF9 (-7)
;   R9  = 0x7FFFFFFF (2147483647)
;   R10 = 0x80000000 (-2147483648)
;   R11 = 0xFFFFFFFF (-1)
;   R12 = 0x00000001 (1)
;   R14 = 0xFFFFFFFE (-2)
