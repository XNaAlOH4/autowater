.include "address.s"

.syntax unified
.cpu cortex-m3
.thumb

.global reset

.equ _estack, 0x20005000

.section .isr_vector,"a",%progbits
.word _estack
.word reset + 1
.rept 37
.word err + 1
.endr
.word EXTI9_5IRQHandler + 1

.section .text
.thumb_func
err:
	ldr r0, =GPIOC_ODR
	ldr r1, [r0]
	bic r1, r1, #(1<<13)
	str r1, [r0]
	bx lr

EXTI9_5IRQHandler:
	ldr r0, =EXTI_PR
	mov r1, #(1<<9)
	str r1,[r0] @Clear Pending

	ldr r0, =GPIOC_ODR
	ldr r1, [r0]
	eor r1, r1, #(1<<13)
	str r1, [r0]

	bx lr
reset:
	@ Initialise stack pointer already done by hardware on reset
	@ enable clock for GPIOC

	@ Reset and Clock Controller(RCC) Advanced Peripheral Bus(APB)2 (Peripheral Clock Enable Register)ENR
	ldr r0, =RCC_APB2ENR
	ldr r1, [r0]
	orr r1, r1, #(3<<3) @ enable IOPC EN (bit 4) & IOPB EN (bit 3)
	orr r1, r1, 1 @AFIOEN
	str r1,[r0]

	ldr r0, =AFIO_EXTICR3
	ldr r1, [r0]
	bic r1, r1, #(0xf<<4)@Clear EXTI9 
	orr r1, r1, #(0x1<<4)@Port B
	str r1, [r0]

	ldr r0, =EXTI_IMR
	ldr r1, [r0]
	orr r1, r1, #(1<<9)
	str r1, [r0]

	@Falling edge
	ldr r0, =EXTI_FTSR
	ldr r1, [r0]
	bic r1, r1, #(1<<9)
	str r1, [r0]

	@Rising edge
	ldr r0, =EXTI_RTSR
	ldr r1, [r0]
	orr r1, r1, #(1<<9)
	str r1, [r0]

	@ Configure PC13 as output push-pull, 2MHz
	ldr r0, =GPIOC_CRH
	@ set mode > 0 and cnf = 0 to set general purpose push-pull
	@ mode; 00 input, 01 output 10MHz, 10 2MHz, 11 50MHz
	movs r1,#(0x1 << 20)
	str r1,[r0]

	@ Configure PB9 as input with pull-down
	ldr r0, =GPIOB_CRH
	ldr r1, [r0]
	bic r1, #(0xF << 4)
	orr r1, #(0x8 << 4)
	str r1, [r0]

	ldr r0, =GPIOB_ODR
	ldr r1, [r0]
	bic r1, r1, #(0x1 << 9)
	str r1, [r0]

	@ Disable SYS TICK 
	ldr r0, =SYST_CSR
	ldr r1, [r0]
	bic r1, r1, #(0x11)
	str r1, [r0]

	ldr r0, =EXTI_PR
	mov r1, #(1<<9)
	str r1, [r0]

	ldr r0, =NVIC_ISER0
        mov r1, #(1 << 23)      @ EXTI9_5 IRQ
        str r1, [r0]

	ldr r0, =GPIOC_ODR
	ldr r1, [r0]
	orr r1, r1, #(1<<13)
	str r1, [r0]

	@ Enable sleep on exit bit
	ldr r0, =SYS_CTRL
	ldr r1, [r0]
	orr r1, 0x2
	str r1, [r0]


	@ Start the sleep mode
	wfi
	cpsie i
loop:
	b loop
