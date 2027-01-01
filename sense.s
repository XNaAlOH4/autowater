@ For the sensing mechanism, we use 2 sheets of conductive metal.
@ We charge this mini capacitor, measure the discharge time, 
@ Send a pulse signal on the other end, and measure the discharge time again,
@ the greater the coupling, the longer the time measured.
@ The measurement should start when the MOSFET is turned ON to start the discharge.
@ Then the measurement ends when the LOW signal is detected on the measurement side.

@ Lets use PA4 for the MOSFET trigger.
@ As for the signal line, I think PA5 is fine.
@ I don't think separate signal lines will be necessary,
@ and i think just to be safe, I should discharge all unused lines before pulsing, to avoid overvolting.

.syntax unified
.cpu cortex-m3
.thumb

@ PA4
.equ MOSFET_REG, GPIOA_BSRR 
.equ MOSFET_PIN, 0x10

@PA5
.equ SIGNAL_REG, GPIOA_BSRR
.equ SIGNAL_PIN, 0x20

.thumb_func

setup_sense:
	ldr r0, =RCC_APB1ENR
	ldr r1, [r0]
	orr r1, r1, #2 @ enable TIM3
	str r1, [r0]

	@ Enabled IOPA & B in water.s to reduce instructions
	@TIM3 PA6, 7 PB0, 1
	@ Set A6, 7 B0, 1 to be floating input 

	ldr r0, =GPIOA_CRL
	ldr r1, [r0]
	bic r1, r1, #(0xff << 24)
	orr r1, r1, #(0x44 << 24)
	str r1, [r0]

	ldr r0, =GPIOB_CRL
	ldr r1, [r0]
	bic r1, r1, #(0xff)
	@orr r1, r1, #(0x44)
	str r1, [r0]

	ldr r0, =TIM3_PSC
	mov r1, #0
	str r1, [r0]

	ldr r0, =TIM3_ARR
	mov r1, #0xffff
	str r1, [r0]

	ldr r0, =TIM3_CCMR1
	mov r1, #0x0101
	str r1, [r0]

	ldr r0, =TIM3_CCMR2
	mov r1, #0
	@mov r1, #0x0101
	str r1, [r0]

	@ Slave/Master mode is decided here
	@ SMS=111 to tick every edge of external input pin
	@ ECE=1 counts at each edge of external trigger input
	@ Capture and compare channels

	@ Input Capture mode
	@ I want to use this to capture the time it takes to discharge the capacitor
	@ TIMx_CCRx is used to latch the value of the counter
	@ When a capture occurs, CCxIF in TIMx_SR is set, if CCXIF was alr high
	@ CCxOF is set. CCxIF is cleared by writing 0 or reading TIMx_CCRx

	@ Select active input: TIMx_CCR1 link to TIx by writing 01 into CC1S in TIMx_CCMR1, then TIMx_CCR1 becomes read-only
	@ Program needed input filter duration, for unstable signal ICxF in TIMx_CCMRx
	@ Select edge transition CC1P=0(rising edge) in TIMx_CCER
	@ Program input prescaler, IC1PS=00(no prescaler) in TIMx_CCER
	@ Enable capture from counter into reg, CC1E=1 in TIMx_CCER
	@ If needed set bits in TIMx_DIER

	@ Slave mode: Trigger mode
	@ This was originally what I wanted to do to start the timer for sensing
	@ but then I realised if i use this, I would need to configure at least 2 timers wasting 1 channel, so I opted to just start CEN manually

	ldr r0, =TIM3_DIER
	ldr r1, [r0]
	orr r1, r1, #0x6
	str r1, [r0]

	@ set 4 to rising edge start count and 4 to falling edge get count
	ldr r0, =TIM3_CR1
	mov r1, #0
	@ldr r1, [r0]
	@orr r1, #0x42 @AutoReloadPreloadEnable and UpdateRequestSource
	str r1, [r0]

	bx lr

check1:
	push {lr}
	mov r1, #0
	ldr r0, =TIM3_SR
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	ldr r0, =TIM3_CCER
	mov r1, #0x3
	str r1, [r0]

	ldr r0, =GPIOA_ODR
	ldr r1, [r0]
	bic r1, r1, #(1 << 6)
	str r1, [r0]

	@ First set PA6 HIGH
	ldr r0, =GPIOA_CRL
	ldr r1, [r0]
	bic r1, r1, #(0xf << 24)
	orr r1, r1, #(0x2 << 24)
	str r1, [r0]

	ldr r0, =GPIOA_BSRR
	mov r1, #(0x40)
	str r1, [r0]

	bl delay_200ms

	@ Turn on the MOSFET and start measuring
	ldr r0, =TIM3_CR1
	mov r1, #1
	str r1, [r0]

	ldr r0, =GPIOA_CRL
	ldr r1, [r0]
	@ Set it back to floating input
	bic r1, r1, #(0xf << 24)
	orr r1, r1, #(0x4 << 24)
	str r1, [r0]

	pop {pc}
	bx lr

check2:
	push {lr}
	mov r1, #0
	ldr r0, =TIM3_SR
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	ldr r0, =TIM3_CCER
	mov r1, #0x30
	str r1, [r0]

	ldr r0, =GPIOA_ODR
	ldr r1, [r0]
	bic r1, r1, #(1 << 7)
	str r1, [r0]

	@ First set PA7 HIGH
	ldr r0, =GPIOA_CRL
	ldr r1, [r0]
	bic r1, r1, #(0xf << 28)
	orr r1, r1, #(0x2 << 28)
	str r1, [r0]

	ldr r0, =GPIOA_BSRR
	mov r1, #(0x80)
	str r1, [r0]

	bl delay_200ms

	@ Turn on the MOSFET and start measuring
	ldr r0, =TIM3_CR1
	mov r1, #1
	str r1, [r0]

	ldr r0, =GPIOA_CRL
	ldr r1, [r0]
	@ Set it back to floating input
	bic r1, r1, #(0xf << 28)
	orr r1, r1, #(0x4 << 28)
	str r1, [r0]

	pop {pc}
	bx lr

check3:
	push {lr}
	mov r1, #0
	ldr r0, =TIM3_SR
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	ldr r0, =TIM3_CCER
	mov r1, #0x300
	str r1, [r0]

	ldr r0, =GPIOB_ODR
	ldr r1, [r0]
	bic r1, r1, #2
	str r1, [r0]

	@ First set PB0 HIGH
	ldr r0, =GPIOB_CRL
	ldr r1, [r0]
	bic r1, r1, #(0xf << 4)
	orr r1, r1, #(0x2 << 4)
	str r1, [r0]

	ldr r2, =GPIOB_BSRR
	mov r1, #2
	str r1, [r2]

	bl delay_200ms

	@ Turn on the MOSFET and start measuring
	ldr r0, =TIM3_CR1
	mov r1, #1
	str r1, [r0]

	ldr r0, =GPIOB_CRL
	ldr r1, [r0]
	@ Set it back to floating input
	bic r1, r1, #(0xf << 4)
	orr r1, r1, #(0x4 << 4)
	str r1, [r0]

	pop {pc}
	bx lr

check4:
	push {lr}
	mov r1, #0
	ldr r0, =TIM3_SR
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	ldr r0, =TIM3_CCER
	mov r1, #0x3000
	str r1, [r0]

	ldr r0, =GPIOB_ODR
	ldr r1, [r0]
	bic r1, r1, #1
	str r1, [r0]

	@ First set PB0 HIGH
	ldr r0, =GPIOB_CRL
	ldr r1, [r0]
	bic r1, r1, #0xf
	orr r1, r1, #0x2
	str r1, [r0]

	ldr r2, =GPIOB_BSRR
	mov r1, #1
	str r1, [r2]

	bl delay_200ms

	@ Turn on the MOSFET and start measuring
	ldr r0, =TIM3_CR1
	mov r1, #1
	str r1, [r0]

	ldr r0, =GPIOB_CRL
	ldr r1, [r0]
	@ Set it back to floating input
	bic r1, r1, #0xf
	orr r1, r1, #0x4
	str r1, [r0]

	pop {pc}
	bx lr

@ Timer3 global interrupt
TIM3:	
	push {lr}
	@ Disable counter and save the value

	ldr r0, =TIM3_SR
	ldr r1, [r0]

	tst r1, #0x02
	bne TIM3_CH1
	tst r1, #0x04
	bne TIM3_CH2
	tst r1, #0x08
	bne TIM3_CH3
	tst r1, #0x10
	bne TIM3_CH4

	cmp r1, #0
	bne TIM3_UNKNOWN
	b TIM3_EXIT

	@mov r2, #10
	@bl blinkn

TIM3_UNKNOWN:
	ldr r0, =GPIOC_ODR
	ldr r1, [r0]
	bic r1, r1, #(1<<13)
	str r1, [r0]
	b TIM3_UNKNOWN

	bx lr

TIM3_CH1:
	ldr r2, =TIM3_CCR1
	ldr r3, [r2]

	ldr r0, =0x20000000
	ldr r1, [r0]
	add r1, r1, r3
	str r1, [r0]

	mov r1, #0
	ldr r0, =TIM3_CR1
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	subs r4, r4, #1
	beq TIM3_CH1_END

	bl check1

	b TIM3_EXIT

TIM3_CH1_END:
	ldr r0, =0x20000000
	ldr r1, [r0]

	udiv r1, r1, r2
	ldr r3, =0xD15
	cmp r1, r3
	bgt TIM3_CH1_NO_WATER

	mov r2, #1
	mov r3, #160
	bl write

	bl attach

	bl delay_1s
	bl delay_1s

	bl detach

	mov r3, #90
	bl write

	bl attach

	bl delay_200ms

	bl detach


TIM3_CH1_NO_WATER:
	mov r4, #5
	bl check2

TIM3_EXIT:
	pop {pc}
	bx lr

TIM3_CH2:
	ldr r2, =TIM3_CCR2
	ldr r3, [r2]

	ldr r0, =0x20000004
	ldr r1, [r0]
	add r1, r1, r3
	str r1, [r0]

	mov r1, #0
	ldr r0, =TIM3_CR1
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	subs r4, r4, #1
	beq TIM3_CH2_END

	bl check2

	b TIM3_EXIT

TIM3_CH2_END:

	ldr r0, =0x20000004
	ldr r1, [r0]

	udiv r1, r1, r2
	ldr r3, =0xBF0
	cmp r1, r3
	bgt TIM3_CH2_NO_WATER

	mov r2, #2
	mov r3, #160
	bl write

	bl attach

	bl delay_1s

	bl detach

	mov r3, #90
	bl write

	bl attach

	bl delay_400ms

	bl detach


TIM3_CH2_NO_WATER:

	mov r4, #5
	bl check3

	b TIM3_EXIT

TIM3_CH3:
	ldr r2, =TIM3_CCR3
	ldr r3, [r2]

	ldr r0, =0x20000008
	ldr r1, [r0]

	add r1, r1, r3
	str r1, [r0]

	mov r1, #0
	ldr r0, =TIM3_CR1
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	subs r4, r4, #1
	beq TIM3_CH3_END

	bl check3

	b TIM3_EXIT

TIM3_CH3_END:
	ldr r0, =0x20000008
	ldr r1, [r0]

	udiv r1, r1, r2
	ldr r3, =0xD25
	cmp r1, r3
	bgt TIM3_CH3_NO_WATER

	mov r2, #3
	mov r3, #180
	bl write

	bl attach

	bl delay_1s
	bl delay_1s

	bl detach

	mov r3, #90
	bl write

	bl attach

	bl delay_200ms

	bl detach


TIM3_CH3_NO_WATER:

	mov r4, #5
	bl check4

	b TIM3_EXIT

TIM3_CH4:
	ldr r2, =TIM3_CCR4
	ldr r3, [r2]

	ldr r0, =0x2000000c
	ldr r1, [r0]
	add r1, r1, r3
	str r1, [r0]

	mov r1, #0
	ldr r0, =TIM3_CR1
	str r1, [r0]
	ldr r0, =TIM3_CNT
	str r1, [r0]

	subs r4, r4, #1
	beq TIM3_CH4_END

	bl check4

	b TIM3_EXIT

TIM3_CH4_END:
	ldr r0, =0x2000000c
	ldr r1, [r0]

	udiv r1, r1, r2
	ldr r3, =0xD15
	cmp r1, r3
	bgt TIM3_CH4_NO_WATER

	mov r2, #4
	mov r3, #180
	bl write

	bl attach

	bl delay_400ms

	bl detach

	mov r3, #90
	bl write

	bl attach

	bl delay_200ms

	bl detach


TIM3_CH4_NO_WATER:
	@ For debugging
	@ldr r0, =0x20000000
	@mov r1, #1
	@str r1, [r0, #0x10]

	b TIM3_EXIT
