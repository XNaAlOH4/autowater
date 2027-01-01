.syntax unified
.cpu cortex-m3
.thumb

.thumb_func
setup_servo:
	ldr r0, =RCC_APB1ENR
	ldr r1, [r0]
	orr r1, r1, #1 @ enable TIM2
	str r1, [r0]

	@TIM2 PA0, 1, 2, 3
	@ I want to enable PWM mode on these 4 channels

	@ Enabled IOPA in water.s to reduce instructions

	ldr r0, =GPIOA_CRL
	ldr r1, [r0]
	bic r1, r1, #(0xff)
	bic r1, r1, #(0xff00)
	orr r1, r1, #(0xaa)
	orr r1, r1, #(0xaa00)
	str r1, [r0]

	@ PWM mode
	@ Frequency determined by TIMx_ARR and duty cycle by TIMx_CCRx
	@ Can be selected independently on each channel (one per OCx output)
	@ by writing 110 (PWM mode 1) or 111 (PWM mode 2) in OCxM in TIMx_CCMRx
	@ I must enable preload register by setting OCxPE in TIMx_CCMRx.
	@ Also enable ARPE in TIMx_CR1
	@ Id understand this part, I need to init all registers by setting UG in TIMx_EGR
	@ OCx polarity using CCxP in TIMx_CCER, active HIGH or LOW OCx output is enabled by CCxE in TIMx_CCER
	@ CMS in TIMx_CR1 to set edge align or center align mode

	ldr r0, =TIM2_PSC
	mov r1, #71
	str r1, [r0]

	ldr r0, =TIM2_ARR
	mov r1, #19999
	str r1, [r0]

	ldr r0, =TIM2_EGR
	ldr r1, [r0]
	orr r1, r1, #1
	str r1, [r0]

	@ preload enable, PWM mode 1
	ldr r0, =TIM2_CCMR1
	mov r1, #0x6868
	str r1, [r0]

	ldr r0, =TIM2_CCMR2
	str r1, [r0]

	ldr r0, =TIM2_CR1
	ldr r1, [r0]
	orr r1, r1, #(1 << 7)
	orr r1, r1, #1
	str r1, [r0]

	bx lr

@ takes in which channel to attach in r2
@ Attach and detach are only off by 1 instruction
@ So use r3 to tell whether it is attaching or detaching r3=1 attach, r3=0 detach

attach:
	mov r3, #1
	b att_detach
detach:
	mov r3, #0
att_detach:
	mov r1, #1
	sub r4, r2, #1
	lsl r4, r4, #2
	lsl r4, r1, r4
	@ if r2 == 1, r2 = 0x1 *  1 or 1 << 0
	@ if r2 == 2, r2 = 0x1 * 16 or 1 << 4
	@ if r2 == 3, r2 = 0x1 * 32 or 1 << 8
	@ if r2 == 4, r2 = 0x1 * 64 or 1 << 12

	ldr r0, =TIM2_CCER
	ldr r1, [r0]
	tst r3, #1
	ite ne
	orrne r1, r1, r4
	biceq r1, r1, r4
	str r1, [r0]

	bx lr

@ take in channel from r2
@ take in angle in r3
write:
	@ each servo is controlled using TIMx_CCRx
	mov r5, #180
	mov r6, #1000

	mov r1, #2
	lsl r1, r2, r1
	ldr r0, =TIM2_CCR1-4
	add r0, r0, r1

	@ convert r3 degrees into TIM duty cycle
	mul r3, r3, r6
	udiv r3, r3, r5
	add r1, r3, r6
	str r1, [r0]

	bx lr
