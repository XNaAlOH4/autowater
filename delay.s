delay_1us:
	ldr r1, =9-1@ since systick counts 0 inclusive

delay_setup:
	@writing to CVR just clears it
	ldr r0, =SYST_RVR
	str r1, [r0]

	ldr r0, =SYST_CVR
	mov r1, #0
	str r1, [r0]

	ldr r0, =SYST_CSR
	ldr r1, [r0]
	bic r1, r1, #(1<<16)
	orr r1, r1, #(1)
	str r1, [r0]

wait_delay:
	ldr r1, [r0]
	tst r1, #(1<<16)
	beq wait_delay
	bic r1, r1, #(1)
	str r1, [r0]

	bx lr

delay_200us:
	ldr r1, =1800-1

	b delay_setup

delay_400ms:
	ldr r1, =3600000-1

	b delay_setup

delay_200ms:
	ldr r1, =1800000-1

	b delay_setup

delay_100ms:
	ldr r1, =900000-1

	b delay_setup

delay_10ms:
	ldr r1, =90000-1

	b delay_setup

delay_1s:
	ldr r1, =9000000-1

	b delay_setup
