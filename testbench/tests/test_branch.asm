; ============================================================
; Test Program : test_branch
; Instructions : 21 words (26 executed cycles to HALT)
; ============================================================
; ------------------------------------------------------------
; PC     HEX       ASSEMBLY
0x00:   E04F000F  SUB R0, R15, R15       ; R0 = 0
0x04:   E280100A  ADD R1, R0, #10        ; R1 = 10
0x08:   E2802005  ADD R2, R0, #5         ; R2 = 5
0x0C:   E280300A  ADD R3, R0, #10        ; R3 = 10
0x10:   E0514002  SUBS R4, R1, R2        ; 10 - 5 = 5 (Z=0, unequal)
0x14:   0A000000  BEQ SKIP1              ; NOT TAKEN (Z=0)
0x18:   E2805001  ADD R5, R0, #1         ; executed because BEQ not taken -> R5=1
0x1C:   E0514003  SUBS R4, R1, R3        ; 10 - 10 = 0 (Z=1, equal)
0x20:   0A000000  BEQ FWD_OK             ; TAKEN forward (Z=1)
0x24:   E2805063  ADD R5, R0, #99        ; skipped poison instruction!
0x28:   E2806003  ADD R6, R0, #3         ; loop counter R6 = 3
0x2C:   E2807000  ADD R7, R0, #0         ; accumulator R7 = 0
0x30:   E287700A  ADD R7, R7, #10        ; R7 += 10
0x34:   E2566001  SUBS R6, R6, #1        ; R6--
0x38:   0A000001  BEQ LOOP_DONE          ; taken when R6 == 0
0x3C:   E0508000  SUBS R8, R0, R0        ; Z=1 for unconditional-via-BEQ backward jump
0x40:   0AFFFFFA  BEQ LOOP               ; TAKEN backward (negative imm24)
0x44:   E0119000  ANDS R9, R1, R0        ; 10 & 0 = 0 (Z=1)
0x48:   0A000000  BEQ END_BR             ; TAKEN after ANDS
0x4C:   E28070FF  ADD R7, R0, #255       ; skipped
0x50:   EAFFFFFE  B .                    ; halt
; ------------------------------------------------------------
; Final Expected Flags (NZCV): 0110
; Final Expected Registers:
;   R1  = 0x0000000A (10)
;   R2  = 0x00000005 (5)
;   R3  = 0x0000000A (10)
;   R5  = 0x00000001 (1)
;   R7  = 0x0000001E (30)
