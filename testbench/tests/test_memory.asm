; ============================================================
; Test Program : test_memory
; Instructions : 16 words (15 executed cycles to HALT)
; ============================================================
; Initial Data Memory (word-aligned byte addresses):
;   [0x00] = 0x00000000  
;   [0x04] = 0xDEADBEEF  
;   [0x08] = 0xA5A5A5A5  
;   [0x10] = 0x12345678  
; ------------------------------------------------------------
; PC     HEX       ASSEMBLY
0x00:   E04F000F  SUB R0, R15, R15       ; R0 = 0
0x04:   E5901000  LDR R1, [R0, #0]       ; read 0x00 -> 0x00000000
0x08:   E5902004  LDR R2, [R0, #4]       ; read 0x04 -> 0xDEADBEEF
0x0C:   E5903008  LDR R3, [R0, #8]       ; read 0x08 -> 0xA5A5A5A5
0x10:   E5904010  LDR R4, [R0, #16]      ; read 0x10 -> 0x12345678
0x14:   E2805020  ADD R5, R0, #0x20      ; R5 = base address 0x20
0x18:   E5852000  STR R2, [R5, #0]       ; mem[0x20] = 0xDEADBEEF
0x1C:   E5853004  STR R3, [R5, #4]       ; mem[0x24] = 0xA5A5A5A5
0x20:   E5851008  STR R1, [R5, #8]       ; mem[0x28] = 0x00000000
0x24:   E58040FC  STR R4, [R0, #0xFC]    ; mem[0xFC] = 0x12345678
0x28:   E5956000  LDR R6, [R5, #0]       ; read-after-write mem[0x20] -> 0xDEADBEEF
0x2C:   E5854000  STR R4, [R5, #0]       ; overwrite mem[0x20] = 0x12345678
0x30:   E5957000  LDR R7, [R5, #0]       ; read overwritten mem[0x20] -> 0x12345678
0x34:   E5958004  LDR R8, [R5, #4]       ; verify neighbor mem[0x24] untouched
0x38:   E59090FC  LDR R9, [R0, #0xFC]    ; read mem[0xFC] -> 0x12345678
0x3C:   EAFFFFFE  B .                    ; halt
; ------------------------------------------------------------
; Final Expected Flags (NZCV): 0000
; Final Expected Registers:
;   R2  = 0xDEADBEEF (-559038737)
;   R3  = 0xA5A5A5A5 (-1515870811)
;   R4  = 0x12345678 (305419896)
;   R5  = 0x00000020 (32)
;   R6  = 0xDEADBEEF (-559038737)
;   R7  = 0x12345678 (305419896)
;   R8  = 0xA5A5A5A5 (-1515870811)
;   R9  = 0x12345678 (305419896)
