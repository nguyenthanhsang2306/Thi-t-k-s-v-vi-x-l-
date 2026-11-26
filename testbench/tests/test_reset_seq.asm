; ============================================================
; Test Program : test_reset_seq
; Instructions : 13 words (11 executed cycles to HALT)
; ============================================================
; ------------------------------------------------------------
; PC     HEX       ASSEMBLY
0x00:   E04F000F  SUB R0, R15, R15       ; R0 = 0
0x04:   E2801007  ADD R1, R0, #7         ; R1 = 7
0x08:   E2802009  ADD R2, R0, #9         ; R2 = 9
0x0C:   E0513002  SUBS R3, R1, R2        ; R3 = -2 (N=1, Z=0)
0x10:   E1814002  ORR R4, R1, R2         ; R4 = 7 | 9 = 15
0x14:   E2045006  AND R5, R4, #6         ; R5 = 15 & 6 = 6
0x18:   E5805040  STR R5, [R0, #0x40]    ; mem[0x40] = 6
0x1C:   E5906040  LDR R6, [R0, #0x40]    ; R6 = 6
0x20:   E0557006  SUBS R7, R5, R6        ; R7 = 0 (Z=1)
0x24:   0A000000  BEQ DONE_RST           ; TAKEN
0x28:   E2806058  ADD R6, R0, #88        ; skipped
0x2C:   E2868004  ADD R8, R6, #4         ; R8 = 10
0x30:   EAFFFFFE  B .                    ; halt
; ------------------------------------------------------------
; Final Expected Flags (NZCV): 0110
; Final Expected Registers:
;   R1  = 0x00000007 (7)
;   R2  = 0x00000009 (9)
;   R3  = 0xFFFFFFFE (-2)
;   R4  = 0x0000000F (15)
;   R5  = 0x00000006 (6)
;   R6  = 0x00000006 (6)
;   R8  = 0x0000000A (10)
