;*****************************************************************
;* This stationery serves as the framework for a                 *
;* user application (single file, absolute assembly application) *
;* For a more comprehensive program that                         *
;* demonstrates the more advanced functionality of this          *
;* processor, please see the demonstration applications          *
;* located in the examples subdirectory of the                   *
;* Freescale CodeWarrior for the HC12 Program directory          *
;*****************************************************************

; export symbols
            XDEF Entry, _Startup            ; export 'Entry' symbol
            ABSENTRY Entry        ; for absolute assembly: mark this as application entry point



; Include derivative-specific definitions 
		INCLUDE 'derivative.inc' 

ROMStart    EQU  $4000  ; absolute address to place my code/constant data

; variable/data section

            ORG RAMStart
; Insert here your data definition.
;--------Genereal Control Variables---------------            

CurrentFLoor      DC.B %00000001
requestedFLoors   DC.B %00000000
Direction         DC.B 0
OverwFlag         DC.B $00
TEMP              DS.B 1 
PERTABLE          DC.B 250,200,225,250,225,250
DUTTABLE          DC.B 125,100,122,125,122,125
SIZE2             DC.B  6
SIZE3             DC.W  40000

;--------LCD Variables---------------            

HELLOMESSAGE      DC.B  'HELLO'
TABLE1            DC.B 'GOING '             ;Define the message to be displayed
TABLE2            DC.B 'UP'
TABLE3            DC.B 'DOWN'
TABLEGF           DC.B 'GF'
TABLEF1           DC.B 'F1'
TABLEF2           DC.B 'F2'
LCD_INIT_TABLE    DC.B $33, $32, $28, $08, $01, $06, $0E
LCD_INIT_SIZE     DC.B  7
SIZE              DS.B  1



; code section
            ORG   ROMStart


Entry:
_Startup:
            LDS   #RAMEnd+1       ; initialize the stack pointer

            SEI                   ; disable interrupts
            
            
;--------LCD INIT---------------   


            MOVB #$10,MODRR
            MOVB #$38,DDRM
            MOVB #$52,SPI0CR1
            MOVB #$10,SPI0CR2
            MOVB #$00,SPI0BR
            
            LDY   #LCD_INIT_TABLE
LCDIN       LDAA  1,Y+
            JSR   SENDINST
            DEC   LCD_INIT_SIZE
            BNE   LCDIN
            

    
;--------PWM INIT---------------              
;NOT SURE IF I SHOULD INCLUDE THESE
            ;MOVB  #%00010000, PWME
            ;MOVB  #%00010000, PWMPOL
            ;MOVB  #%00000000, PWMCLK
            ;MOVB  #%00000011, PWMPRCLK
            ;MOVB  #$0C, PWMCTL
            ;CLR   PWMCNT4   
            MOVB  #%00000000, PWME    
          
          
;--------ATD INIT---------------           
            MOVB   #$C0, ATD0CTL2         
            MOVB   #$08, ATD0CTL3         
            MOVB   #$80, ATD0CTL4         
            MOVB   #$A5, ATD0CTL5         ;configure Potentiometer   
                     

;--------GPIO CONFIG------------
            ;init portA
            ;MOVB    #$10,PUCR     ; enable pull-up resistors on PORT A
            MOVB    #$00,DDRA         ; set upper bits of port A as inputs 
            
            ;init portT
            MOVB   #$E0, DDRT     ; PT7, PT6, PT5 = outputs
            MOVB   #$00, PTT        ; all LEDs OFF
            
            MOVB #$F0, DDRB
            MOVB #$F0, PORTB


;--------MCCNT INIT-------------
            MOVB  #$C7, MCCTL
            MOVW  #50000, MCCNT
                                            
            
;-------Say Hello---------------

            LDAA  #%10000001
            JSR   SENDINST
            LDY   #HELLOMESSAGE
            LDAA  #5         
            JSR   PRINTSTRING
            CLI
    
            LDAB  #4
            JSR   DELAYC
            JSR   PrintFloor ;Print the initial Floor           
            
            
;-------main LOOP---------------                     
mainLoop:

           
;test the POT value if it is over, beep the buzzer, blink the led
            JSR    TestPOT
            LDAA   OverwFlag      ; load flag
            BEQ    noverwcase  
 
            JSR    OverwMode
            BRA    mainLoop  
      
noverwcase:
            JSR     PWMOFF


            
            
            ;requested floor will be stored in requestedFloors variable
            
            LDAA  requestedFLoors
            BEQ   mainLoop
            
            LDAA  CurrentFLoor
            CMPA  requestedFLoors
            BEQ   ReqIsCur1
            
            
            ANDA  requestedFLoors
            BNE   ReqIsCur
            
            LDAA  CurrentFLoor
            CMPA  requestedFLoors
            BHI   GODOWN
            BRA   GOUP
            

ReqIsCur1:
            JSR   PrintFloor
            BSR   ReqIsCur           
            

;if the current level is the same as a requested one            
ReqIsCur:
            JSR   OpenDoorMode
            LDAA  CurrentFLoor
            COMA
            ANDA  requestedFLoors
            STAA  requestedFLoors
  
            BRA   mainLoop
                        
            
GOUP:       MOVB  #02, Direction
            JSR   GreenOn
            JSR   PrintDirection
            JSR   DELAYC0
            JSR   LedsOff
            JSR   DELAYC0
            
            LDAA  #3
GreenBlink: JSR   GreenOn
            JSR   DELAYC0
            JSR   LedsOff
            JSR   DELAYC0
            DECA
            BNE   GreenBlink
            
            LDAA  CurrentFLoor 
            CLC
            ROLA
            STAA  CurrentFLoor
            ANDA  requestedFLoors
            LBNE   ReqIsCur1
            JSR   PrintFloor
            JSR   DELAYC0
            LBRA  mainLoop 
                     

GODOWN:     MOVB  #01, Direction
            JSR   YellowOn
            JSR   PrintDirection
            JSR   DELAYC0
            JSR   LedsOff
            JSR   DELAYC0
            
            LDAA  #3
YellowBlink JSR   YellowOn
            JSR   DELAYC0
            JSR   LedsOff
            JSR   DELAYC0
            DECA
            BNE   YellowBlink

            LDAA  CurrentFLoor 
            CLC
            RORA
            STAA  CurrentFLoor
            ANDA  requestedFLoors
            LBNE   ReqIsCur1
            JSR   PrintFloor
            JSR   DELAYC0
            LBRA  mainLoop         







;--------LCD Subroutines---------------


PRINTSTRING  ;MAKE Y points to the table to print and size in A
            STAA  SIZE
            
NextChar    LDAA  0,Y               ; load character from TABLE1
            JSR   SENDDATA          ; send to LCD
            INY                     ; increment y to read next character
            DEC   SIZE  
            BNE   NextChar         ;when nextChar is done, GOING will be printed in row 1
            RTS
            
PrintDirection:
            LDAA  #%00000001         ; Clear Display
            JSR   SENDINST
            LDAA  #%10000010         ; start on row 1, column 3
            JSR   SENDINST

            LDAA  #5                ; 5 is the length of "GOING"
            LDY   #TABLE1           ; Y goes to start of TABLE1
            JSR   PRINTSTRING
            
            LDAA Direction    ;test whether the flag is 1 or 2
            CMPA #2
            BEQ DoUp          ; if flag is 0 we branch to PrintGoingUp
                        
            JSR PrintGoingDown  ;if flag is not 0 branch to PrintGoingDown
            BRA continue
            
DoUp        JSR PrintGoingUp   ; branch to PrintGoingUp            
            
continue            

Finish      RTS


PrintGoingUp 
            LDAA #%11000011
            JSR   SENDINST
            
            LDAA  #2                ; length of "UP"
            LDY   #TABLE2           ; Y goes to start of TABLE2
            JSR   PRINTSTRING

            RTS



PrintGoingDown
            LDAA  #%11000010         ; DDRAM address, line 2, column 5 
            JSR   SENDINST

            LDAA  #4                 ; length of "DOWN"
            LDY   #TABLE3            ; Y goes to start of TABLE3
            JSR   PRINTSTRING
            
            RTS   
            
PrintFloor:
            LDAA  #%00000001         ; Clear Display
            JSR   SENDINST
            LDAA  #%10000011
            JSR   SENDINST
            
            LDAA  CurrentFLoor
            CMPA  #%00000001
            BEQ   PGF
            CMPA  #%00000010
            BEQ   PF1
            LDY  #TABLEF2
            BRA   print
            
PGF         LDY  #TABLEGF
            BRA   print            

PF1         LDY  #TABLEF1
            
print:  
            LDAA  #2                 ; 5 is the length of "GOING"
            JSR   PRINTSTRING
            
            RTS

 

;--------MCCNT Subroutines-------------


myISR:      MOVB #$80, MCFLG
            MOVW #62500, MCCNT   ;  check every 500ms    
            
            LDAA    PORTA
            COMA
            LSRA
            LSRA
            TAB
            ANDA    #%00000111
            ANDB    #%00111000
            LSRB
            LSRB
            LSRB    
            STAB  TEMP  ; TEMP = B
            ORAA  TEMP
            
            ORAA  requestedFLoors
            STAA  requestedFLoors
            ;then The requested Floors are Put on the leds of portB for visualization:
            COMA
            LSLA
            LSLA
            LSLA
            LSLA
            STAA  PORTB
            

      
            
OUT:        RTI


            

;--------POTmeter Subroutines----------
TestPOT:


            BRCLR ATD0STAT0, #$80, *      
            LDAA  ATD0DR0L                

            CMPA  #150                    ; checks if weight is above half of allowed weight
            BLS   LOWER                   ; if under half weight allowance go to lower

UPPER:                   
            MOVB  #$FF, OverwFlag               ;make weightflag = 1
            BRA   OUT1

LOWER:     
            MOVB  #00, OverwFlag               ; make weightflag = 0

            
OUT1

            RTS



;--------Control Subroutines-----------

;=====================================================
; Turn ON ONLY the green LED (PT7)
;=====================================================
GreenOn:
            MOVB   #$80, PTT     ; 1000 0000  only green ON
            RTS


;=====================================================
; Turn ON ONLY the yellow LED (PT6)
;=====================================================
YellowOn:
            MOVB   #$40, PTT     ; 0100 0000  only yellow ON
            RTS


;=====================================================
; Turn ON ONLY the red LED (PT5)
;=====================================================
RedOn:
            MOVB   #$20, PTT     ; 0010 0000  only red ON
            RTS


;=====================================================
; Turn all LEDs OFF
;=====================================================
LedsOff:
            MOVB   #$00, PTT     ; all OFF
            RTS
            
    
OpenDoorMode:

            JSR LedsOff
            JSR RedOn
            JSR DoorMusic
            LDAB  #2
            JSR DELAYC
            JSR LedsOff
            RTS    
    
    
OverwMode:

            JSR   DoorOverWeightBuzzerOn
            BSR   RedOn
            JSR   DELAYC0
            BSR   LedsOff
            JSR   DELAYC0
            
            RTS

         


;--------Buzzer Subroutine-------------
DoorMusic:

            JSR   PWMINIT
            
            MOVB  #6,SIZE2
            LDX   #PERTABLE
            LDY   #DUTTABLE
loop2       LDAA  1,X+
            LDAB  1,Y+
            MOVW  #20000,SIZE3
   
loop:       
           
            STAA  PWMPER4
            STAB  PWMDTY4
            PSHD                   ; save D (because A/B must stay intact)

            LDD   SIZE3            ; load delay counter
            SUBD  #1               ; subtract 1
            STD   SIZE3            ; store updated count

              
            BNE   loop3
            PULD
            DEC   SIZE2
            BNE   loop2   
            
            BSR   PWMOFF
            RTS
    
loop3:
            PULD 
            BRA   loop            
    

DoorOverWeightBuzzerOn:


            JSR   PWMINIT
      
            MOVB  #250,PWMPER4
            MOVB  #125,PWMDTY4
  
            RTS   
           
        
                


;--------General helpers Subroutines---

PWMINIT:
            MOVB  #%00010000, PWME
            MOVB  #%00010000, PWMPOL
            MOVB  #%00000000, PWMCLK
            MOVB  #%00000011, PWMPRCLK
            MOVB  #$0C, PWMCTL
           

            CLR   PWMCNT4
            RTS  

PWMOFF:
            MOVW   #0, PWMDTY4      ; turn buzzer off
            MOVB   #$00, PWME       ; disable PWM4
            RTS

;Delay Subroutines
DELAY       LDX   #3000          ; load delay count into register x around  30ms
again       PSHB                ; push register b (time waste for delay)
            PULB                ; pull register b
            PSHB                ; repeat to increase delay
            PULB
            PSHB
            PULB
            DEX                ; decrement x
            BNE again          ; repeat until x = 0
            RTS                ; return from subroutine
            

DELAYC0     LDAB  #1              ;if you want to repeat the delay, LDAA the counter #, if not call DELAYC0
DELAYC      LDX   #30000          ; load delay count into register x around  300ms
again1      PSHB                ; push register b (time waste for delay)
            PULB                ; pull register b
            PSHB                ; repeat to increase delay
            PULB
            PSHB
            PULB
            DEX                ; decrement x
            BNE   again1          ; repeat until x = 0
            DECB
            BNE   DELAYC
            RTS                ; return from subroutine



;--------LCD Helper Subroutines--------

SENDINST    TAB
            RORA            
            RORA 
            RORA            
            RORA

            ORAA #%10000000 
            ANDA #%10001111
            JSR SENDSPI
            ANDA #%00001111

            JSR SENDSPI
            JSR DELAY
            TBA 
            ORAA #%10000000 
            ANDA #%10001111
            JSR SENDSPI
            ANDA #%00001111
            JSR SENDSPI

            JSR DELAY
            RTS

SENDDATA    TAB
            RORA            
            RORA 
            RORA            
            RORA

            ORAA #%11000000 
            ANDA #%11001111
            JSR SENDSPI
            ANDA #%01001111

            JSR SENDSPI
            JSR DELAY
            TBA 
            ORAA #%11000000 
            ANDA #%11001111
            JSR SENDSPI
            ANDA #%01001111
            JSR SENDSPI

            JSR DELAY
            RTS
            
            
            
SENDSPI     BRCLR SPI0SR,#$20,*
            STAA SPI0DR
            
            RTS
            


;**************************************************************
;*                 Interrupt Vectors                          *
;**************************************************************
            ;MCCNT Subroutine vector 
            ORG   $FFCA
            DC.W  myISR
            
            ORG   $FFFE
            DC.W  Entry           ; Reset Vector
            
            
            
            
