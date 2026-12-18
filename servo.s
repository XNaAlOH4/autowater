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
	bic r1, r1, #(0xffff)
	orr r1, r1, #(0xaaaa)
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

	@ preload enable, PWM mode 1
	ldr r0, =TIM2_CCMR1
	mov r1, #0x6868
	str r1, [r0]

	ldr r0, =TIM2_EGR
	ldr r1, [r0]
	orr r1, r1, #1
	str r1, [r0]

	ldr r0, =TIM2_CR1
	ldr r1, [r0]
	orr r1, r1, #(1 << 7)
	orr r1, r1, #2
	str r1, [r0]

attach:
	ldr r0, =TIM2_CR1
	ldr r1, [r0]
	orr r1, r1, #1
	str r1, [r0]

detach:
	ldr r0, =TIM2_CR1
	ldr r1, [r0]
	orr r1, r1, #1
	str r1, [r0]

write:

read:
