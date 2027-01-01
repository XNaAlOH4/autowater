.include "address.s"
.include "servo.s"
.include "delay.s"
.include "err.s"
.include "sense.s"

.syntax unified
.cpu cortex-m3
.thumb

.global reset

.equ _estack, 0x20005000

.section .isr_vector,"a",%progbits
.word _estack
.word reset + 1
.word NMI + 1
.word HardFault + 1
.word MemManage + 1
.word BusFault + 1
.word UsageFault + 1
.rept 32
.word err2 + 1
.endr
.word EXTI9_5IRQHandler + 1
.rept 5
.word err2 + 1
.endr
.word TIM3 + 1
.rept 5
.word err2 + 1
.endr

.section .text
.thumb_func

EXTI9_5IRQHandler:
	push {lr}

	ldr r0, =EXTI_PR
	mov r1, #(1<<9)
	str r1,[r0] @Clear Pending

	bl check1

	pop {pc}
	bx lr
reset:
	@ Initialise stack pointer already done by hardware on reset
	@ enable clock for GPIOC

	@ Reset and Clock Controller(RCC) Advanced Peripheral Bus(APB)2 (Peripheral Clock Enable Register)ENR
	ldr r0, =RCC_APB2ENR
	ldr r1, [r0]
	orr r1, r1, #(7<<2) @ enable IOPC EN (bit 4) & IOPB EN (bit 3) & IOPA EN (bit 2)
	orr r1, r1, 1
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
        @mov r1, #(1 << 23)      @ EXTI9_5 IRQ
	@orr r1, r1, #(1 << 28)
	orr r1, r1, #(1 << 29)
        str r1, [r0]

	ldr r0, =GPIOC_ODR
	ldr r1, [r0]
	orr r1, r1, #(1<<13)
	str r1, [r0]

	@ Enable sleep on exit bit
	@ldr r0, =SYS_CTRL
	@ldr r1, [r0]
	@orr r1, 0x2
	@str r1, [r0]

	@ Enable HSE
	ldr r0, =RCC_CR
	ldr r1, [r0]
	orr r1, r1, #(1<<16) @ enable HSE
	str r1, [r0]

waitHSE:
	ldr r1, [r0]
	tst r1, #(1<<17)
	beq waitHSE

	@ Set all clock config
	ldr r0, =RCC_CFGR
	ldr r1, [r0]
	bic r1, r1, #(0xf<<18) @ clear PLLMUL
	orr r1, r1, #(7<<18) @ PLLMUL x9, so SYSCLK is now 72MHz
	orr r1, r1, #(1<<16) @ PLLSRC set to HSE
	bic r1, r1, #(1<<17) @ PLLXTPRE don't divide HSE by 2
	bic r1, r1, #(7<<8)  @ Clear APB1
	orr r1, r1, #(4<<8 ) @ APB1 /2 to limit PCLK1 to 36MHz
	bic r1, r1, #(1<<7 ) @ AHB /1
	bic r1, r1, #(1<<13) @ APB2 /1
	bic r1, r1, #(3<<14) @ Clear ADCPre
	orr r1, r1, #(2<<14) @ ADC /6 = 12MHz
	bic r1, r1, #(1<<22) @ USBPRE is divided
	str r1, [r0]

	ldr r0, =FLASH_ACR
	ldr r1, [r0]
	bic r1, r1, #(7<<0)
	orr r1, r1, #(2<<0)
	orr r1, r1, #(1<<4)
	str r1, [r0]

	@ Enable PLL
	ldr r0, =RCC_CR
	ldr r1, [r0]
	orr r1, r1, #(1<<24) @ enable PLL
	str r1, [r0]

waitPLL:
	ldr r1, [r0]
	tst r1, #(1<<25)
	beq waitPLL

	@ Set all clock config
	ldr r0, =RCC_CFGR
	ldr r1, [r0]
	bic r1, r1, #(3<<0 ) @ clear SW
	orr r1, r1, #(2<<0 ) @ SW set to use PLL
	str r1, [r0]
waitSW:
	ldr r1, [r0]
	and r2, r1, #(3<<2)
	cmp r2, #(2<<2)
	bne waitSW

	bl setup_sense
	bl setup_servo

	ldr r0, =0x20000000
	mov r1, #0
	str r1, [r0, #0x0]
	str r1, [r0, #0x4]
	str r1, [r0, #0x8]
	str r1, [r0, #0xc]
	str r1, [r0, #0x10]

	mov r4, #5

	@bl check1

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
